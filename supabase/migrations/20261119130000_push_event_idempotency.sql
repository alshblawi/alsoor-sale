-- One moderation event must reach each device once.
--
-- A saved production snapshot showed one inbox row, "نشاط يحتاج إلى مراجعة",
-- accepted by FCM for several still-active iOS tokens of the same administrator
-- in the same second. Token refresh inserted a new push_tokens row and left
-- the previous tokens active, and the dispatcher sent to every active row.
-- creation_burst also opened a new flag, and therefore a new identical alert,
-- for every later listing in the same hour.
--
-- This migration does not delete listings, accounts, or notification history.
-- It revokes older duplicate device rows and keeps the newest legacy token
-- per user and platform. A later registration with an installation id keeps
-- one active token per device.
--
-- Apply the migration before deploying supabase/functions/push-dispatcher.
-- The installed app keeps working: a registration without an installation id
-- still collapses that user's legacy tokens for the same platform.

alter table public.push_tokens
  add column if not exists installation_id text,
  add column if not exists apns_token text;

alter table public.push_tokens
  drop constraint if exists push_tokens_installation_id_check;
alter table public.push_tokens
  add constraint push_tokens_installation_id_check
  check (
    installation_id is null
    or installation_id ~ '^[A-Za-z0-9_-]{16,80}$'
  );

alter table public.push_tokens
  drop constraint if exists push_tokens_apns_token_check;
alter table public.push_tokens
  add constraint push_tokens_apns_token_check
  check (
    apns_token is null
    or apns_token ~ '^[A-Fa-f0-9]{16,200}$'
  );

with ranked as (
  select id,
         row_number() over (
           partition by user_id, platform
           order by last_seen_at desc, created_at desc, id desc
         ) as n
  from public.push_tokens
  where revoked_at is null
    and installation_id is null
    and apns_token is null
)
update public.push_tokens as token
set revoked_at = now()
from ranked
where token.id = ranked.id
  and ranked.n > 1
  and token.revoked_at is null;

create unique index if not exists push_tokens_active_installation_key
  on public.push_tokens (installation_id)
  where revoked_at is null and installation_id is not null;

create unique index if not exists push_tokens_active_apns_key
  on public.push_tokens (apns_token)
  where revoked_at is null and apns_token is not null;

drop function if exists public.register_push_token(text, public.push_platform, text, text);

create function public.register_push_token(
  p_token text,
  p_platform public.push_platform,
  p_app_version text default null,
  p_locale text default null,
  p_installation_id text default null,
  p_apns_token text default null
)
returns public.push_tokens
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_row public.push_tokens;
  v_installation text := nullif(btrim(p_installation_id), '');
  v_apns text := nullif(btrim(p_apns_token), '');
begin
  perform private.enforce_rate_limit('register_push_token', 30, interval '1 hour');
  if v_installation is not null and v_installation !~ '^[A-Za-z0-9_-]{16,80}$' then
    raise exception 'invalid_push_device' using errcode = '23514';
  end if;
  if v_apns is not null and v_apns !~ '^[A-Fa-f0-9]{16,200}$' then
    raise exception 'invalid_push_device' using errcode = '23514';
  end if;

  -- Remove the previous registration for this device before the unique
  -- indexes see the new row. Legacy rows have no device key, so a new
  -- registration keeps only one of those per user and platform.
  update public.push_tokens
  set revoked_at = now()
  where revoked_at is null
    and token is distinct from p_token
    and (
      (v_installation is not null and installation_id = v_installation)
      or (v_apns is not null and apns_token = v_apns)
      or (
        user_id = v_uid
        and platform = p_platform
        and installation_id is null
        and apns_token is null
      )
    );

  insert into public.push_tokens (
    user_id, token, platform, app_version, locale, installation_id, apns_token
  ) values (
    v_uid,
    p_token,
    p_platform,
    left(p_app_version, 40),
    case when p_locale in ('ar', 'en') then p_locale end,
    v_installation,
    v_apns
  )
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        app_version = excluded.app_version,
        locale = excluded.locale,
        installation_id = coalesce(excluded.installation_id, public.push_tokens.installation_id),
        apns_token = coalesce(excluded.apns_token, public.push_tokens.apns_token),
        last_seen_at = now(),
        revoked_at = null
  returning * into v_row;
  return v_row;
end
$$;

revoke all on function public.register_push_token(text, public.push_platform, text, text, text, text)
  from public, anon, authenticated;
grant execute on function public.register_push_token(text, public.push_platform, text, text, text, text)
  to authenticated;

create table private.push_delivery_slots (
  notification_id uuid not null references public.notifications (id) on delete cascade,
  push_token_id uuid not null references public.push_tokens (id) on delete cascade,
  state text not null check (state in ('sending', 'sent', 'failed', 'dropped')),
  claim_token uuid not null,
  updated_at timestamptz not null default now(),
  primary key (notification_id, push_token_id)
);

revoke all on table private.push_delivery_slots from public, anon, authenticated, service_role;

create function public.list_push_targets(p_user_id uuid)
returns table (
  id uuid,
  token text,
  locale text,
  platform public.push_platform
)
language sql
stable
security definer
set search_path = ''
as $$
  select distinct on (device.device_key)
    device.id,
    device.token,
    device.locale,
    device.platform
  from (
    select
      push.id,
      push.token,
      push.locale,
      push.platform,
      push.last_seen_at,
      push.created_at,
      case
        when push.installation_id is not null then 'install:' || push.installation_id
        when push.apns_token is not null then 'apns:' || push.apns_token
        else 'legacy:' || push.platform::text
      end as device_key
    from public.push_tokens push
    where push.user_id = p_user_id
      and push.revoked_at is null
      and coalesce(auth.role(), '') = 'service_role'
  ) device
  order by device.device_key, device.last_seen_at desc, device.created_at desc, device.id desc
$$;

revoke all on function public.list_push_targets(uuid) from public, anon, authenticated;
grant execute on function public.list_push_targets(uuid) to service_role;

-- Returns send:<claim>, sent, busy, or dropped. A sent or dropped slot is
-- never claimed again. A failed slot, or a sending slot abandoned for two
-- minutes, can be claimed by one caller.
create function public.reserve_push_delivery(
  p_notification_id uuid,
  p_push_token_id uuid
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_claim uuid := gen_random_uuid();
  v_result text;
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  insert into private.push_delivery_slots as slot (
    notification_id, push_token_id, state, claim_token, updated_at
  ) values (
    p_notification_id, p_push_token_id, 'sending', v_claim, now()
  )
  on conflict (notification_id, push_token_id) do update
    set state = 'sending',
        claim_token = excluded.claim_token,
        updated_at = now()
    where slot.state = 'failed'
       or (slot.state = 'sending' and slot.updated_at <= now() - interval '2 minutes')
  returning 'send:' || slot.claim_token::text into v_result;

  if v_result is not null then
    return v_result;
  end if;

  select case slot.state
    when 'sent' then 'sent'
    when 'dropped' then 'dropped'
    else 'busy'
  end into v_result
  from private.push_delivery_slots slot
  where slot.notification_id = p_notification_id
    and slot.push_token_id = p_push_token_id;
  return coalesce(v_result, 'busy');
end
$$;

revoke all on function public.reserve_push_delivery(uuid, uuid) from public, anon, authenticated;
grant execute on function public.reserve_push_delivery(uuid, uuid) to service_role;

create function public.finish_push_delivery(
  p_notification_id uuid,
  p_push_token_id uuid,
  p_claim_token uuid,
  p_result text
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_result is null or p_result not in ('sent', 'failed', 'dropped') then
    raise exception 'invalid_push_result' using errcode = '23514';
  end if;

  update private.push_delivery_slots
  set state = p_result,
      updated_at = now()
  where notification_id = p_notification_id
    and push_token_id = p_push_token_id
    and claim_token = p_claim_token
    and state = 'sending';
  get diagnostics v_count = row_count;
  if v_count = 1 then
    return p_result;
  end if;
  return 'lost';
end
$$;

revoke all on function public.finish_push_delivery(uuid, uuid, uuid, text)
  from public, anon, authenticated;
grant execute on function public.finish_push_delivery(uuid, uuid, uuid, text) to service_role;

create or replace function private.run_listing_fraud_checks(
  p_listing public.listings,
  p_is_insert boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if p_listing.listing_origin = 'simulated' then
    return;
  end if;

  if (p_listing.title || ' ' || p_listing.description) ~* '(https?://|www\.)' then
    perform private.flag_listing(p_listing.id, 'system', 'external_link', 20);
  end if;

  if exists (
    select 1 from public.listings other
    where other.content_fingerprint = p_listing.content_fingerprint
      and other.owner_id <> p_listing.owner_id
      and other.id <> p_listing.id
      and (p_listing.company_id is null or other.company_id is distinct from p_listing.company_id)
      and other.status in ('active', 'reserved', 'draft')
      and other.created_at > now() - interval '30 days'
      and other.listing_origin is distinct from 'simulated'
  ) then
    perform private.flag_listing(p_listing.id, 'system', 'cross_account_duplicate', 40);
  end if;

  -- One inserted listing counts once. Updates do not. The eleventh distinct
  -- member listing in an hour opens one burst flag; later listings in that
  -- hour do not open another flag or another administrator alert.
  if not p_is_insert then
    return;
  end if;

  select count(distinct other.id) into v_count
  from public.listings other
  where other.owner_id = p_listing.owner_id
    and other.created_at > now() - interval '1 hour'
    and other.listing_origin is distinct from 'simulated';
  if v_count <= 10 then
    return;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('creation_burst:' || p_listing.owner_id::text, 0)
  );

  if exists (
    select 1
    from public.listing_fraud_flags flag
    join public.listings listing on listing.id = flag.listing_id
    where listing.owner_id = p_listing.owner_id
      and flag.reason_code = 'creation_burst'
      and flag.created_at > now() - interval '1 hour'
  ) then
    return;
  end if;

  perform private.flag_listing(
    p_listing.id,
    'system',
    'creation_burst',
    30,
    jsonb_build_object('listing_count', v_count)
  );
end
$$;

revoke all on function private.run_listing_fraud_checks(public.listings, boolean)
  from public, anon, authenticated;

create or replace function private.fraud_flags_notify_admins()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_dedupe text;
begin
  if new.status is distinct from 'open' then
    return null;
  end if;

  v_dedupe := 'fraud_flag:' || new.id::text;
  if new.reason_code = 'creation_burst' then
    select listing.owner_id into v_owner
    from public.listings listing
    where listing.id = new.listing_id;
    if v_owner is not null then
      v_dedupe := 'creation_burst:' || v_owner::text || ':'
        || to_char(now() at time zone 'utc', 'YYYYMMDDHH24');
    end if;
  end if;

  perform private.notify_admins(
    'system',
    'Suspicious activity needs review',
    'نشاط يحتاج إلى مراجعة',
    new.reason_code,
    new.reason_code,
    jsonb_build_object('listing_id', new.listing_id, 'flag_id', new.id),
    'listing',
    new.listing_id,
    v_dedupe
  );
  return null;
end
$$;

revoke all on function private.fraud_flags_notify_admins()
  from public, anon, authenticated, service_role;

-- Extra copies of the dispatcher trigger or the minute job would call the
-- Edge Function again. Claim and delivery slots already stop a second send;
-- these copies are removed so one insert wakes the dispatcher once.
do $dedupe$
declare
  v_name text;
  v_keep bigint;
begin
  for v_name in
    select t.tgname
    from pg_trigger t
    where t.tgrelid = 'public.notifications'::regclass
      and not t.tgisinternal
      and t.tgname is distinct from 'notifications_queue_push'
      and (
        pg_get_triggerdef(t.oid) ilike '%notifications_queue_push%'
        or pg_get_triggerdef(t.oid) ilike '%push-dispatcher%'
      )
  loop
    execute format('drop trigger %I on public.notifications', v_name);
  end loop;

  for v_name in
    select t.tgname
    from pg_trigger t
    join pg_proc p on p.oid = t.tgfoid
    where t.tgrelid = 'public.listing_fraud_flags'::regclass
      and not t.tgisinternal
      and p.proname = 'fraud_flags_notify_admins'
      and t.tgname is distinct from 'fraud_flags_notify_admins'
  loop
    execute format('drop trigger %I on public.listing_fraud_flags', v_name);
  end loop;

  if to_regclass('cron.job') is null then
    return;
  end if;
  select job.jobid into v_keep
  from cron.job job
  where job.command = 'select private.dispatch_pending_pushes()'
  order by case when job.jobname = 'alsoor-push-dispatch' then 0 else 1 end, job.jobid
  limit 1;
  if v_keep is null then
    return;
  end if;
  perform cron.unschedule(job.jobid)
  from cron.job job
  where job.command = 'select private.dispatch_pending_pushes()'
    and job.jobid is distinct from v_keep;
end
$dedupe$;
