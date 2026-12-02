-- Wake the push worker for every pending category, including admin
-- broadcasts and official stories.
--
-- Production had two broken wake-ups. private.dispatch_pending_pushes
-- returns before calling the Edge Function when the vault secrets
-- push_dispatcher_url and push_dispatcher_bearer are absent, and the
-- per-row notifications-push webhook timed out at five seconds. A burst
-- of distinct fraud flags on 2026-11-17 left thousands of pending inbox
-- rows for two administrators. Those rows stay in the inbox. Only the
-- newest pending fraud-flag push per affected user remains deliverable.
--
-- The published app keeps calling register_push_token without an
-- installation id. Registration no longer revokes other tokens. A token
-- is revoked only after FCM reports that device as unregistered.
-- list_push_targets still chooses one legacy token per platform, so a
-- token refresh does not send the same alert twice.
--
-- This file does not store secrets and does not delete notifications.

create table if not exists private.push_dispatch_runs (
  id bigint generated always as identity primary key,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  claimed integer not null default 0,
  sent integer not null default 0,
  failed integer not null default 0,
  skipped integer not null default 0,
  deferred integer not null default 0,
  note text,
  check (char_length(note) <= 500)
);

revoke all on table private.push_dispatch_runs from public, anon, authenticated, service_role;

create or replace function private.skip_excess_pending_pushes(
  p_prefix text,
  p_keep integer,
  p_threshold integer
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  with crowded as (
    select n.user_id
    from public.notifications n
    where n.push_status = 'pending'
      and n.dedupe_key like p_prefix || '%'
    group by n.user_id
    having count(*) > p_threshold
  ),
  ranked as (
    select n.id,
           row_number() over (
             partition by n.user_id
             order by n.created_at desc, n.id desc
           ) as n
    from public.notifications n
    join crowded c on c.user_id = n.user_id
    where n.push_status = 'pending'
      and n.dedupe_key like p_prefix || '%'
  )
  update public.notifications as notice
  set push_status = 'skipped',
      push_lease_until = null,
      push_claim_token = null
  from ranked
  where notice.id = ranked.id
    and ranked.n > greatest(p_keep, 1)
    and notice.push_status = 'pending';
  get diagnostics v_count = row_count;
  return v_count;
end
$$;

revoke all on function private.skip_excess_pending_pushes(text, integer, integer)
  from public, anon, authenticated, service_role;

select private.skip_excess_pending_pushes('fraud_flag:', 1, 20);

create or replace function public.register_push_token(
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

  -- Same device only. The published app omits both keys, so this update
  -- matches nothing and leaves every other token active.
  update public.push_tokens
  set revoked_at = now()
  where revoked_at is null
    and token is distinct from p_token
    and (
      (v_installation is not null and installation_id = v_installation)
      or (v_apns is not null and apns_token = v_apns)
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

drop function if exists public.claim_push_notifications(integer);

create function public.claim_push_notifications(p_limit integer default 40)
returns table (
  id uuid,
  user_id uuid,
  type public.notification_type,
  title_en text,
  title_ar text,
  body_en text,
  body_ar text,
  entity_type text,
  entity_id uuid,
  data jsonb,
  claim_token uuid,
  attempt_count integer
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit integer := least(greatest(coalesce(p_limit, 40), 1), 40);
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  return query
  with locked as (
    select n.id
    from public.notifications n
    where n.push_status = 'pending'
      and n.push_attempt_count < 5
      and (n.push_lease_until is null or n.push_lease_until <= now())
    order by n.created_at, n.id
    limit v_limit
    for update skip locked
  ),
  updated as (
    update public.notifications n
    set push_lease_until = now() + interval '3 minutes',
        push_attempt_count = n.push_attempt_count + 1,
        push_claim_token = gen_random_uuid()
    from locked
    where n.id = locked.id
    returning n.id, n.user_id, n.type, n.title_en, n.title_ar, n.body_en, n.body_ar,
      n.entity_type, n.entity_id, n.data, n.push_claim_token, n.push_attempt_count
  )
  select
    updated.id,
    updated.user_id,
    updated.type,
    updated.title_en,
    updated.title_ar,
    updated.body_en,
    updated.body_ar,
    updated.entity_type,
    updated.entity_id,
    updated.data,
    updated.push_claim_token,
    updated.push_attempt_count
  from updated;
end
$$;

revoke all on function public.claim_push_notifications(integer)
  from public, anon, authenticated;
grant execute on function public.claim_push_notifications(integer) to service_role;

create function public.record_push_dispatch_run(
  p_claimed integer,
  p_sent integer,
  p_failed integer,
  p_skipped integer,
  p_deferred integer,
  p_note text default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.push_dispatch_runs (
    finished_at, claimed, sent, failed, skipped, deferred, note
  ) values (
    now(),
    greatest(coalesce(p_claimed, 0), 0),
    greatest(coalesce(p_sent, 0), 0),
    greatest(coalesce(p_failed, 0), 0),
    greatest(coalesce(p_skipped, 0), 0),
    greatest(coalesce(p_deferred, 0), 0),
    left(p_note, 500)
  );
$$;

revoke all on function public.record_push_dispatch_run(integer, integer, integer, integer, integer, text)
  from public, anon, authenticated;
grant execute on function public.record_push_dispatch_run(integer, integer, integer, integer, integer, text)
  to service_role;

create or replace function private.dispatch_pending_pushes()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_bearer text;
begin
  if not exists (select 1 from pg_extension where extname = 'pg_net') then
    raise notice 'pg_net is not available; pending pushes stay queued.';
    return;
  end if;
  if to_regclass('vault.decrypted_secrets') is null then
    raise notice 'vault.decrypted_secrets is not available; pending pushes stay queued.';
    return;
  end if;
  if not exists (
    select 1
    from public.notifications
    where push_status = 'pending'
      and push_attempt_count < 5
      and (push_lease_until is null or push_lease_until <= now())
  ) then
    return;
  end if;

  select decrypted_secret into v_url
  from vault.decrypted_secrets
  where name = 'push_dispatcher_url'
  order by created_at desc
  limit 1;
  select decrypted_secret into v_bearer
  from vault.decrypted_secrets
  where name = 'push_dispatcher_bearer'
  order by created_at desc
  limit 1;
  if v_url is null or v_url !~ '^https://' or v_bearer is null or length(v_bearer) < 20 then
    raise notice 'push dispatcher secrets are missing; pending pushes stay queued.';
    return;
  end if;

  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_bearer
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 20000
  );
end
$$;

revoke all on function private.dispatch_pending_pushes() from public, anon, authenticated;
