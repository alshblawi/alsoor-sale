-- forsale · 0100 · Foundation
-- Extensions, the non-exposed `private` schema, shared helpers, rate limiting,
-- the single-administrator model and the append-only admin audit log.
--
-- Conventions used by every migration:
--   * `public` holds client-facing tables (exposed through the Data API) and
--     the RPC functions clients may call. Every table has RLS enabled and
--     explicit, minimal GRANTs; nothing relies on Supabase default grants.
--   * `private` holds helpers, server-only tables and SECURITY DEFINER
--     functions. It must never be added to the API's exposed schemas.
--   * SECURITY DEFINER functions always use `set search_path = ''` and
--     schema-qualify every object.
--   * Business-rule errors use SQLSTATE 23514 (check_violation), permission
--     errors 42501, missing rows PT404 and rate limits PT429 (PostgREST maps
--     PTxxx codes to HTTP status xxx). The message is a stable snake_case code.

create extension if not exists pg_trgm with schema extensions;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Generic helpers
-- ---------------------------------------------------------------------------

create function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end
$$;

-- Normalizes Arabic and Latin text for search and duplicate detection:
-- lower-cases, strips Arabic diacritics/tatweel, unifies alef/yaa/taa-marbuta
-- variants, converts Arabic-Indic digits and collapses punctuation/whitespace.
create function private.normalize_search_text(p_input text)
returns text
language sql
immutable
parallel safe
set search_path = ''
as $$
  select btrim(regexp_replace(
    translate(
      regexp_replace(lower(coalesce(p_input, '')), '[\u064B-\u065F\u0670\u0640]', '', 'g'),
      'أإآٱةىؤئ٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹',
      'ااااهيوي01234567890123456789'
    ),
    '[[:space:][:punct:]،؛؟«»]+', ' ', 'g'
  ))
$$;

create function private.try_uuid(p_value text)
returns uuid
language plpgsql
immutable
set search_path = ''
as $$
begin
  return p_value::uuid;
exception when invalid_text_representation then
  return null;
end
$$;

-- Rejects direct client changes (roles anon/authenticated) to the columns
-- named in the trigger arguments. Trusted code paths (SECURITY DEFINER RPCs,
-- service_role, migrations) run as other roles and are not affected.
-- This complements column-level GRANTs as defense in depth.
create function private.protect_columns()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_column text;
begin
  if current_user not in ('anon', 'authenticated') then
    return new;
  end if;
  foreach v_column in array tg_argv loop
    if (to_jsonb(new) -> v_column) is distinct from (to_jsonb(old) -> v_column) then
      raise exception 'column_not_writable'
        using errcode = '42501',
              detail = format('%I.%I cannot be modified directly.', tg_table_name, v_column);
    end if;
  end loop;
  return new;
end
$$;

-- Blocks UPDATE and DELETE on append-only tables, for every role.
create function private.prevent_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'append_only_table'
    using errcode = '42501',
          detail = format('%I is append-only.', tg_table_name);
end
$$;

-- Returns the authenticated caller or raises.
create function private.require_user()
returns uuid
language plpgsql
stable
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  return v_uid;
end
$$;

-- True for calls made with the service_role key (trusted backends).
create function private.is_service_role()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(auth.jwt() ->> 'role', '') = 'service_role'
$$;

-- ---------------------------------------------------------------------------
-- Rate limiting (fixed windows, per authenticated user and action)
-- ---------------------------------------------------------------------------

create table private.rate_limit_counters (
  key text not null,
  window_start timestamptz not null,
  hits integer not null default 0,
  primary key (key, window_start)
);
revoke all on private.rate_limit_counters from public, anon, authenticated;

create index rate_limit_counters_window_idx on private.rate_limit_counters (window_start);

-- Counts one hit for (caller, action) in the current window and raises PT429
-- once p_max is exceeded. A rejected call rolls back its own hit, so the
-- counter reflects accepted operations. Skipped for service_role and when no
-- user is authenticated (anonymous traffic must be limited at the edge).
create function private.enforce_rate_limit(p_action text, p_max integer, p_window interval)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_seconds double precision := extract(epoch from p_window);
  v_window timestamptz;
  v_hits integer;
begin
  if v_uid is null or private.is_service_role() then
    return;
  end if;
  v_window := to_timestamp(floor(extract(epoch from now()) / v_seconds) * v_seconds);
  insert into private.rate_limit_counters as c (key, window_start, hits)
  values (p_action || ':' || v_uid::text, v_window, 1)
  on conflict (key, window_start) do update set hits = c.hits + 1
  returning c.hits into v_hits;
  if v_hits > p_max then
    raise exception 'rate_limit_exceeded'
      using errcode = 'PT429',
            detail = format('Action %s is limited to %s per %s.', p_action, p_max, p_window);
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Single administrator
-- ---------------------------------------------------------------------------
-- The administrator is a normal Supabase Auth user (email + password sign-in)
-- whose id is stored here. There is deliberately no API, RPC or policy that
-- writes this table: the row can only be inserted by the database owner (SQL
-- editor / migration run by the project owner). The `singleton` column limits
-- the table to one row; exactly one row is created at deployment.

create table private.admin_users (
  user_id uuid primary key references auth.users (id) on delete cascade,
  singleton boolean not null default true unique check (singleton),
  note text,
  created_at timestamptz not null default now()
);
revoke all on private.admin_users from public, anon, authenticated;

-- True when the caller is the administrator. Verified server-side on every
-- call: the JWT subject (signature-checked by Supabase) must match the
-- admin row, and that Auth account must still be confirmed, non-anonymous,
-- not banned and not deleted. JWT custom claims, app_metadata and
-- user_metadata are never trusted for admin checks.
create function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from private.admin_users a
    join auth.users u on u.id = a.user_id
    where a.user_id = auth.uid()
      and u.email_confirmed_at is not null
      and not coalesce(u.is_anonymous, false)
      and (u.banned_until is null or u.banned_until <= now())
      and u.deleted_at is null
  )
$$;

create function private.assert_admin()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  return auth.uid();
end
$$;

-- ---------------------------------------------------------------------------
-- Admin audit log (append-only, admin-readable)
-- ---------------------------------------------------------------------------

create table public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid,
  action text not null check (char_length(action) between 1 and 100),
  entity_type text not null check (char_length(entity_type) between 1 and 60),
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index admin_audit_logs_created_idx on public.admin_audit_logs (created_at desc);
create index admin_audit_logs_entity_idx on public.admin_audit_logs (entity_type, entity_id);

create trigger admin_audit_logs_append_only
  before update or delete on public.admin_audit_logs
  for each row execute function private.prevent_mutation();

alter table public.admin_audit_logs enable row level security;
revoke all on public.admin_audit_logs from anon, authenticated;
grant select on public.admin_audit_logs to authenticated;

create policy "admin reads audit log"
  on public.admin_audit_logs for select to authenticated
  using ((select private.is_admin()));

create function private.log_admin_action(
  p_action text,
  p_entity_type text,
  p_entity_id uuid,
  p_details jsonb default '{}'::jsonb
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.admin_audit_logs (admin_id, action, entity_type, entity_id, details)
  values (auth.uid(), p_action, p_entity_type, p_entity_id, coalesce(p_details, '{}'::jsonb));
$$;
