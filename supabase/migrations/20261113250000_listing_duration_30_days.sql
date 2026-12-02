-- Local migration. Not applied to production in this change.
-- A published advertisement expires 30 days after its original publication.
-- Renewal keeps that publication timestamp and sets a new 30-day expiry
-- from the renewal time. Editing does not move either timestamp.

update public.app_settings
set value = 30, updated_at = now()
where key = 'listing_duration_days';

create or replace function private.listing_duration()
returns interval
language sql
stable
security definer
set search_path = ''
as $$
  select make_interval(days => coalesce(
    (select value from public.app_settings where key = 'listing_duration_days'),
    30
  ))
$$;

revoke all on function private.listing_duration() from public, anon, authenticated, service_role;

create or replace function private.expire_listings(p_batch integer default 1000)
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
      'Renew it for free to keep it visible for another 30 days.',
      'جدده مجانًا ليبقى ظاهرًا لمدة 30 يومًا أخرى.',
      jsonb_build_object('listing_id', v_row.id, 'title', v_row.title), 'listing', v_row.id,
      'listing_expired:' || v_row.id::text || ':' || extract(epoch from v_row.expires_at)::bigint::text);
  end loop;
  return v_count;
end
$$;

create or replace function private.notify_expiring_listings(p_within interval default interval '24 hours', p_batch integer default 2000)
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
         'Renew it for free for another 30 days.', 'جدده مجانًا لمدة 30 يومًا أخرى.',
         jsonb_build_object('listing_id', v_row.id, 'title', v_row.title, 'expires_at', v_row.expires_at),
         'listing', v_row.id,
         'listing_expiring:' || v_row.id::text || ':' || extract(epoch from v_row.expires_at)::bigint::text) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end
$$;

-- Move only the old 7-day grant forward. Publication time, ownership, and
-- the listing row stay as they are. A renewal uses its own timestamp.
update public.listings
set expires_at = published_at + interval '30 days'
where published_at is not null
  and renewal_count = 0
  and last_renewed_at is null
  and status in ('active', 'reserved', 'expired')
  and expires_at >= published_at + interval '6 days'
  and expires_at <= published_at + interval '8 days';

update public.listings
set expires_at = last_renewed_at + interval '30 days'
where last_renewed_at is not null
  and renewal_count > 0
  and status in ('active', 'reserved', 'expired')
  and expires_at >= last_renewed_at + interval '6 days'
  and expires_at <= last_renewed_at + interval '8 days';

update public.listings
set status = 'active'
where status = 'expired'
  and sold_at is null
  and removed_at is null
  and expires_at > now();
