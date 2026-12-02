-- forsale · 1500 · Scheduled jobs
-- Batched maintenance functions and their pg_cron schedules. Every function
-- is idempotent and safe to run concurrently (FOR UPDATE SKIP LOCKED /
-- notification dedupe keys). If pg_cron is not available the schedules are
-- skipped and the functions must be invoked by another scheduler (see
-- docs/database/EDGE_FUNCTIONS_AND_JOBS.md).

-- Moves live listings past expires_at to `expired` and notifies the seller.
create function private.expire_listings(p_batch integer default 1000)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row record;
  v_count integer := 0;
begin
  for v_row in
    with due as (
      select l.id from public.listings l
      where l.status in ('active', 'reserved') and l.expires_at <= now()
      order by l.expires_at
      limit p_batch
      for update skip locked
    )
    update public.listings l set status = 'expired'
    from due where l.id = due.id
    returning l.id, l.owner_id, l.title, l.expires_at
  loop
    v_count := v_count + 1;
    perform private.notify(v_row.owner_id, 'listing_expired',
      'Your listing expired', 'انتهت مدة إعلانك',
      'Renew it for free to keep it visible for another 7 days.',
      'جدده مجانًا ليبقى ظاهرًا لمدة 7 أيام أخرى.',
      jsonb_build_object('listing_id', v_row.id, 'title', v_row.title), 'listing', v_row.id,
      'listing_expired:' || v_row.id::text || ':' || extract(epoch from v_row.expires_at)::bigint::text);
  end loop;
  return v_count;
end
$$;

-- Reminds sellers 24 hours before expiry (once per expiry date).
create function private.notify_expiring_listings(p_within interval default interval '24 hours', p_batch integer default 2000)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row record;
  v_count integer := 0;
begin
  for v_row in
    select l.id, l.owner_id, l.title, l.expires_at from public.listings l
    where l.status in ('active', 'reserved')
      and l.expires_at > now() and l.expires_at <= now() + p_within
    order by l.expires_at
    limit p_batch
  loop
    if private.notify(v_row.owner_id, 'listing_expiring',
         'Your listing expires soon', 'إعلانك سينتهي قريبًا',
         'Renew it for free for another 7 days.', 'جدده مجانًا لمدة 7 أيام أخرى.',
         jsonb_build_object('listing_id', v_row.id, 'title', v_row.title, 'expires_at', v_row.expires_at),
         'listing', v_row.id,
         'listing_expiring:' || v_row.id::text || ':' || extract(epoch from v_row.expires_at)::bigint::text) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end
$$;

-- Warns company owners 30 days before and after license expiry. Publishing
-- is blocked automatically by private.company_can_publish().
create function private.notify_company_license_expiry()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row record;
  v_count integer := 0;
begin
  for v_row in
    select c.id, c.owner_id, c.license_expires_at from public.companies c
    where c.status = 'approved'
      and c.license_expires_at is not null
      and c.license_expires_at <= now() + interval '30 days'
      and c.license_expires_at > now() - interval '30 days'
  loop
    if private.notify(v_row.owner_id, 'license_expiring',
         case when v_row.license_expires_at <= now() then 'Your company license has expired'
              else 'Your company license expires soon' end,
         case when v_row.license_expires_at <= now() then 'انتهت صلاحية ترخيص شركتك'
              else 'ترخيص شركتك سينتهي قريبًا' end,
         p_data => jsonb_build_object('company_id', v_row.id, 'license_expires_at', v_row.license_expires_at),
         p_entity_type => 'company', p_entity_id => v_row.id,
         p_dedupe_key => 'license:' || v_row.id::text || ':' || extract(epoch from v_row.license_expires_at)::bigint::text
                         || case when v_row.license_expires_at <= now() then ':expired' else ':soon' end) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end
$$;

create function private.expire_ownership_transfers()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  update public.company_ownership_transfers
  set status = 'expired'
  where status = 'pending_recipient' and expires_at <= now();
  get diagnostics v_count = row_count;
  return v_count;
end
$$;

-- Removes short-lived operational rows (never user content).
create function private.housekeeping()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rate integer;
  v_dedupe integer;
  v_outbox integer;
  v_cleanup integer;
begin
  delete from private.rate_limit_counters where window_start < now() - interval '2 days';
  get diagnostics v_rate = row_count;
  delete from private.listing_view_dedupe where day < current_date - 3;
  get diagnostics v_dedupe = row_count;
  delete from private.event_outbox where processed_at < now() - interval '30 days';
  get diagnostics v_outbox = row_count;
  delete from private.storage_cleanup_queue where processed_at < now() - interval '30 days';
  get diagnostics v_cleanup = row_count;
  return jsonb_build_object('rate_limits', v_rate, 'view_dedupe', v_dedupe,
                            'outbox', v_outbox, 'storage_cleanup', v_cleanup);
end
$$;

-- ---------------------------------------------------------------------------
-- Service-role RPCs for Edge Functions (the private schema is not exposed)
-- ---------------------------------------------------------------------------

create function private.assert_service_role()
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  if not private.is_service_role() then
    raise exception 'service_role_required' using errcode = '42501';
  end if;
end
$$;

-- Claims storage objects to delete via the Storage API.
create function public.service_claim_storage_cleanup(p_limit integer default 100)
returns table (id uuid, bucket_id text, object_name text)
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_service_role();
  return query
    select q.id, q.bucket_id, q.object_name
    from private.storage_cleanup_queue q
    where q.processed_at is null
    order by q.created_at
    limit least(greatest(coalesce(p_limit, 100), 1), 1000);
end
$$;

create function public.service_complete_storage_cleanup(p_ids uuid[])
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  perform private.assert_service_role();
  update private.storage_cleanup_queue set processed_at = now()
  where id = any (p_ids) and processed_at is null;
  get diagnostics v_count = row_count;
  return v_count;
end
$$;

-- ---------------------------------------------------------------------------
-- pg_cron schedules (only when the extension is available)
-- ---------------------------------------------------------------------------

do $$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule the maintenance functions externally.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  execute $cron$
    select cron.schedule('foursale-expire-listings', '*/5 * * * *', 'select private.expire_listings(1000)');
    select cron.schedule('foursale-expiring-reminders', '17 * * * *', 'select private.notify_expiring_listings()');
    select cron.schedule('foursale-event-outbox', '* * * * *', 'select private.process_event_outbox(200)');
    select cron.schedule('foursale-campaigns', '* * * * *', 'select private.dispatch_due_campaigns(5000)');
    select cron.schedule('foursale-company-licenses', '0 5 * * *', 'select private.notify_company_license_expiry()');
    select cron.schedule('foursale-ownership-transfers', '23 * * * *', 'select private.expire_ownership_transfers()');
    select cron.schedule('foursale-housekeeping', '0 3 * * *', 'select private.housekeeping()');
    select cron.schedule('foursale-daily-stats', '15 0 * * *', 'select private.rollup_platform_daily_stats()');
  $cron$;
end
$$;
