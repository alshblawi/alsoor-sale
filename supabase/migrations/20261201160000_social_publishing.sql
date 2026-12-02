-- Social publishing queue for the official @alsoorsale accounts.
--
-- This file is not applied by the app. Apply it only after an administrator
-- approves the migration. It does not publish anything: platform switches and
-- live publishing stay off, and no access token is inserted.
--
-- Every active listing is queued. There is no separate per-listing approval.
-- The publisher includes only contact details the seller already made public.
--
-- Rollback: unschedule alsoor-social-publish, drop the triggers and functions
-- named below, then drop the social_* tables. Do not drop listings or profiles.

create table public.social_settings (
  id integer primary key default 1 check (id = 1),
  instagram_enabled boolean not null default false,
  tiktok_enabled boolean not null default false,
  live_publishing boolean not null default false,
  instagram_daily_cap integer not null default 25 check (instagram_daily_cap between 1 and 50),
  tiktok_daily_cap integer not null default 15 check (tiktok_daily_cap between 1 and 25),
  last_sync_at timestamptz,
  last_sync_result text,
  updated_at timestamptz not null default now()
);

insert into public.social_settings (id) values (1) on conflict (id) do nothing;

create table public.social_accounts (
  platform text primary key check (platform in ('instagram', 'tiktok')),
  username text,
  status text not null default 'disconnected'
    check (status in ('disconnected', 'connected', 'expired', 'mismatch')),
  connected_at timestamptz,
  expires_at timestamptz,
  last_error text,
  updated_at timestamptz not null default now()
);

insert into public.social_accounts (platform)
values ('instagram'), ('tiktok')
on conflict (platform) do nothing;

create table public.social_credentials (
  platform text primary key check (platform in ('instagram', 'tiktok')),
  access_token text not null,
  refresh_token text,
  expires_at timestamptz,
  external_user_id text,
  page_id text,
  ig_user_id text,
  updated_at timestamptz not null default now()
);

create table public.social_oauth_states (
  state text primary key check (char_length(state) between 32 and 80),
  platform text not null check (platform in ('instagram', 'tiktok')),
  admin_id uuid not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);

create table public.social_publish_jobs (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  platform text not null check (platform in ('instagram', 'tiktok')),
  status text not null default 'pending'
    check (status in ('pending', 'processing', 'published', 'skipped', 'failed', 'cancelled')),
  priority smallint not null default 10,
  attempts integer not null default 0 check (attempts >= 0),
  next_attempt_at timestamptz not null default now(),
  locked_at timestamptz,
  published_at timestamptz,
  external_post_id text,
  external_url text check (external_url is null or external_url ~ '^https://'),
  skip_reason text,
  last_error text,
  error_log jsonb not null default '[]'::jsonb check (jsonb_typeof(error_log) = 'array'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (listing_id, platform)
);

create index social_publish_jobs_queue_idx
  on public.social_publish_jobs (priority, created_at)
  where status = 'pending';

alter table public.social_settings enable row level security;
alter table public.social_accounts enable row level security;
alter table public.social_credentials enable row level security;
alter table public.social_oauth_states enable row level security;
alter table public.social_publish_jobs enable row level security;

revoke all on public.social_credentials from public, anon, authenticated;
revoke all on public.social_oauth_states from public, anon, authenticated;
grant select, insert, update, delete on public.social_credentials to service_role;
grant select, insert, update, delete on public.social_oauth_states to service_role;

grant select on public.social_settings to authenticated;
grant select on public.social_accounts to authenticated;
grant select on public.social_publish_jobs to authenticated;
grant select, insert, update, delete on public.social_settings to service_role;
grant select, insert, update, delete on public.social_accounts to service_role;
grant select, insert, update, delete on public.social_publish_jobs to service_role;

create policy social_settings_admin_read on public.social_settings
  for select to authenticated
  using ((select private.is_admin()));

create policy social_accounts_admin_read on public.social_accounts
  for select to authenticated
  using ((select private.is_admin()));

create policy social_jobs_admin_read on public.social_publish_jobs
  for select to authenticated
  using ((select private.is_admin()));

create or replace function private.dispatch_social_publish()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_bearer text;
begin
  update public.social_publish_jobs
  set status = 'pending', locked_at = null, updated_at = now()
  where status = 'processing'
    and locked_at < now() - interval '10 minutes';

  if not exists (select 1 from pg_extension where extname = 'pg_net') then
    raise notice 'pg_net is not available; social jobs stay queued.';
    return;
  end if;
  if to_regclass('vault.decrypted_secrets') is null then
    raise notice 'vault is not available; social jobs stay queued.';
    return;
  end if;
  select decrypted_secret into v_url
  from vault.decrypted_secrets
  where name = 'social_publish_url';
  select decrypted_secret into v_bearer
  from vault.decrypted_secrets
  where name = 'social_publish_bearer';
  if v_url is null or v_url !~ '^https://' or v_bearer is null or length(v_bearer) < 20 then
    raise notice 'social publisher secrets are missing; jobs stay queued.';
    return;
  end if;
  if not exists (
    select 1 from public.social_publish_jobs
    where status = 'pending' and next_attempt_at <= now()
  ) then
    return;
  end if;
  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_bearer
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 8000
  );
end
$$;

revoke all on function private.dispatch_social_publish() from public, anon, authenticated;

create or replace function private.enqueue_social_publish(p_listing_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.listing_status;
  v_origin text;
  v_ready boolean := false;
begin
  select status, listing_origin
    into v_status, v_origin
  from public.listings
  where id = p_listing_id;
  if not found then
    return false;
  end if;

  if v_status is distinct from 'active' or v_origin = 'simulated' then
    update public.social_publish_jobs
    set status = 'cancelled',
        skip_reason = case when v_origin = 'simulated' then 'simulated' else 'listing_inactive' end,
        updated_at = now()
    where listing_id = p_listing_id
      and status = 'pending';
    return false;
  end if;

  insert into public.social_publish_jobs (listing_id, platform, status, priority, skip_reason)
  select p_listing_id, platform.platform, 'pending', 0, null
  from (values ('instagram'), ('tiktok')) as platform(platform)
  on conflict (listing_id, platform) do update
    set status = 'pending',
        priority = 0,
        skip_reason = null,
        next_attempt_at = now(),
        locked_at = null,
        updated_at = now()
    where public.social_publish_jobs.status <> 'published'
      and public.social_publish_jobs.external_post_id is null
      and public.social_publish_jobs.skip_reason is distinct from 'admin_cancel'
      and public.social_publish_jobs.status <> 'failed'
      and public.social_publish_jobs.status in ('skipped', 'cancelled');

  select exists (
    select 1 from public.social_publish_jobs
    where listing_id = p_listing_id
      and status = 'pending'
      and priority = 0
      and next_attempt_at <= now()
  ) into v_ready;
  if v_ready then
    perform private.dispatch_social_publish();
  end if;
  return v_ready;
end
$$;

revoke all on function private.enqueue_social_publish(uuid) from public, anon, authenticated;

create or replace function private.listings_social_publish()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE'
    and new.status is not distinct from old.status
    and new.listing_origin is not distinct from old.listing_origin
  then
    return new;
  end if;
  if new.status = 'active' or (tg_op = 'UPDATE' and old.status = 'active') then
    perform private.enqueue_social_publish(new.id);
  end if;
  return new;
end
$$;

revoke all on function private.listings_social_publish() from public, anon, authenticated;

create or replace function private.listing_media_social_publish()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.enqueue_social_publish(new.listing_id);
  return new;
end
$$;

revoke all on function private.listing_media_social_publish() from public, anon, authenticated;

drop trigger if exists listings_social_publish on public.listings;
create trigger listings_social_publish
  after insert or update of status, listing_origin
  on public.listings
  for each row
  execute function private.listings_social_publish();

drop trigger if exists listing_media_social_publish on public.listing_media;
create trigger listing_media_social_publish
  after insert on public.listing_media
  for each row
  execute function private.listing_media_social_publish();

insert into public.social_publish_jobs (listing_id, platform, status, priority, skip_reason)
select listing.id, platform.platform,
  case when listing.listing_origin = 'simulated' then 'skipped' else 'pending' end,
  10,
  case when listing.listing_origin = 'simulated' then 'simulated' else null end
from public.listings as listing
cross join (values ('instagram'), ('tiktok')) as platform(platform)
where listing.status = 'active'
on conflict (listing_id, platform) do nothing;

create or replace function public.social_publishing_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_settings public.social_settings;
  v_next timestamptz;
begin
  perform private.assert_admin();
  select * into v_settings from public.social_settings where id = 1;
  v_next := date_bin('5 minutes', now(), timestamptz '2000-01-01+00') + interval '5 minutes';
  return jsonb_build_object(
    'live', v_settings.live_publishing,
    'instagram_enabled', v_settings.instagram_enabled,
    'tiktok_enabled', v_settings.tiktok_enabled,
    'last_sync_at', v_settings.last_sync_at,
    'last_sync_result', v_settings.last_sync_result,
    'next_sync_at', v_next,
    'accounts', coalesce((
      select jsonb_agg(jsonb_build_object(
        'platform', account.platform,
        'username', account.username,
        'status', account.status,
        'expires_at', account.expires_at,
        'last_error', account.last_error,
        'connected_at', account.connected_at
      ) order by account.platform)
      from public.social_accounts account
    ), '[]'::jsonb),
    'counts', (
      select jsonb_build_object(
        'pending', count(*) filter (where status = 'pending'),
        'processing', count(*) filter (where status = 'processing'),
        'published', count(*) filter (where status = 'published'),
        'skipped', count(*) filter (where status = 'skipped'),
        'failed', count(*) filter (where status = 'failed'),
        'cancelled', count(*) filter (where status = 'cancelled')
      )
      from public.social_publish_jobs
    ),
    'stats', (
      select jsonb_object_agg(platform.platform, jsonb_build_object(
        'daily', (
          select count(*) from public.social_publish_jobs job
          where job.platform = platform.platform
            and job.status = 'published'
            and (job.published_at at time zone 'Asia/Kuwait')::date
              = (now() at time zone 'Asia/Kuwait')::date
        ),
        'monthly', (
          select count(*) from public.social_publish_jobs job
          where job.platform = platform.platform
            and job.status = 'published'
            and date_trunc('month', job.published_at at time zone 'Asia/Kuwait')
              = date_trunc('month', now() at time zone 'Asia/Kuwait')
        ),
        'lifetime', (
          select count(*) from public.social_publish_jobs job
          where job.platform = platform.platform and job.status = 'published'
        )
      ))
      from (values ('instagram'), ('tiktok')) as platform(platform)
    ),
    'jobs', coalesce((
      select jsonb_agg(row_to_json(recent)::jsonb)
      from (
        select job.id, job.listing_id, listing.title, job.platform, job.status,
               job.skip_reason, job.last_error, job.error_log, job.external_url,
               job.attempts, job.updated_at, job.published_at
        from public.social_publish_jobs job
        join public.listings listing on listing.id = job.listing_id
        order by job.updated_at desc
        limit 40
      ) recent
    ), '[]'::jsonb)
  );
end
$$;

revoke all on function public.social_publishing_dashboard() from public, anon;
grant execute on function public.social_publishing_dashboard() to authenticated;

create or replace function public.social_set_platform_enabled(
  p_platform text,
  p_enabled boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if p_platform not in ('instagram', 'tiktok') then
    raise exception 'platform_required' using errcode = '23514';
  end if;
  if p_platform = 'instagram' then
    update public.social_settings
    set instagram_enabled = p_enabled, updated_at = now()
    where id = 1;
  else
    update public.social_settings
    set tiktok_enabled = p_enabled, updated_at = now()
    where id = 1;
  end if;
end
$$;

revoke all on function public.social_set_platform_enabled(text, boolean) from public, anon;
grant execute on function public.social_set_platform_enabled(text, boolean) to authenticated;

create or replace function public.social_cancel_job(p_job_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  update public.social_publish_jobs
  set status = 'cancelled',
      skip_reason = 'admin_cancel',
      locked_at = null,
      updated_at = now()
  where id = p_job_id
    and status = 'pending';
  if not found then
    raise exception 'job_not_pending' using errcode = '23514';
  end if;
end
$$;

revoke all on function public.social_cancel_job(uuid) from public, anon;
grant execute on function public.social_cancel_job(uuid) to authenticated;

create or replace function public.social_retry_job(p_job_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing uuid;
  v_platform text;
begin
  perform private.assert_admin();
  select listing_id, platform into v_listing, v_platform
  from public.social_publish_jobs
  where id = p_job_id and status = 'failed' and external_post_id is null
  for update;
  if not found then
    raise exception 'job_not_failed' using errcode = '23514';
  end if;
  if exists (
    select 1 from public.social_publish_jobs
    where listing_id = v_listing
      and platform = v_platform
      and status = 'published'
      and id <> p_job_id
  ) then
    raise exception 'already_published' using errcode = '23505';
  end if;
  update public.social_publish_jobs
  set status = 'pending',
      next_attempt_at = now(),
      locked_at = null,
      skip_reason = null,
      updated_at = now()
  where id = p_job_id;
  perform private.dispatch_social_publish();
end
$$;

revoke all on function public.social_retry_job(uuid) from public, anon;
grant execute on function public.social_retry_job(uuid) to authenticated;

create or replace function public.service_claim_social_jobs(p_limit integer)
returns setof public.social_publish_jobs
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return query
  with picked as (
    select job.id
    from public.social_publish_jobs job
    where job.status = 'pending'
      and job.next_attempt_at <= now()
    order by job.priority, job.created_at
    limit greatest(1, least(coalesce(p_limit, 1), 5))
    for update skip locked
  )
  update public.social_publish_jobs job
  set status = 'processing', locked_at = now(), updated_at = now()
  from picked
  where job.id = picked.id
  returning job.*;
end
$$;

revoke all on function public.service_claim_social_jobs(integer) from public, anon, authenticated;
grant execute on function public.service_claim_social_jobs(integer) to service_role;

create or replace function public.service_notify_social_authorization(p_platform text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_platform not in ('instagram', 'tiktok') then
    return;
  end if;
  insert into public.notifications (
    user_id, type, title_en, title_ar, body_en, body_ar, dedupe_key, entity_type
  )
  select admin.user_id,
         'system',
         'Social publishing authorization expired',
         'انتهت صلاحية ربط النشر التلقائي',
         'Reconnect @alsoorsale for ' || p_platform || '.',
         'أعد ربط حساب @alsoorsale على ' || p_platform || '.',
         'social-auth-' || p_platform || '-' || to_char(now() at time zone 'Asia/Kuwait', 'YYYY-MM-DD'),
         'social_account'
  from private.admin_users admin
  on conflict (user_id, dedupe_key) where dedupe_key is not null do nothing;
end
$$;

revoke all on function public.service_notify_social_authorization(text) from public, anon, authenticated;
grant execute on function public.service_notify_social_authorization(text) to service_role;

do $$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_net') then
    raise notice 'pg_net is not available; social jobs stay queued until it is installed.';
  else
    execute 'create extension if not exists pg_net';
  end if;
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule private.dispatch_social_publish() every five minutes.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  if not exists (select 1 from cron.job where jobname = 'alsoor-social-publish') then
    perform cron.schedule(
      'alsoor-social-publish',
      '*/5 * * * *',
      'select private.dispatch_social_publish()'
    );
  end if;
end
$$;
