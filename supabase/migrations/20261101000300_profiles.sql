-- forsale · 0300 · Profiles and accounts
-- Public profiles, private contact/privacy settings, presence, account
-- deletion requests and user sanctions (suspension / ban).
--
-- Email/password sign-up itself is handled by Supabase Auth (see
-- supabase/config.toml and docs/database/DEPLOYMENT.md). A trigger on
-- auth.users creates the application rows for each new account.

create type public.account_type as enum ('personal', 'company');
create type public.user_status as enum ('active', 'suspended', 'banned');
create type public.sanction_type as enum ('warning', 'suspension', 'ban');
create type public.deletion_request_status as enum ('pending', 'cancelled', 'processing', 'completed', 'rejected');

-- ---------------------------------------------------------------------------
-- Public profile
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (char_length(btrim(display_name)) between 1 and 80),
  username text check (username ~ '^[a-z0-9_.]{3,30}$'),
  bio text check (char_length(bio) <= 500),
  -- Object path inside the `avatars` bucket; must live in the user's folder.
  avatar_path text check (avatar_path is null or avatar_path like (id::text || '/%')),
  account_type public.account_type not null default 'personal',
  country_id uuid references public.countries (id) on delete set null,
  city_id uuid references public.cities (id) on delete set null,
  preferred_language text not null default 'ar' check (preferred_language in ('ar', 'en')),
  -- Privileged (server-maintained) columns
  status public.user_status not null default 'active',
  suspended_until timestamptz,
  is_verified boolean not null default false,
  rating_avg numeric(3, 2) not null default 0 check (rating_avg between 0 and 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  follower_count integer not null default 0 check (follower_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index profiles_username_key on public.profiles (lower(username)) where username is not null;
create index profiles_country_idx on public.profiles (country_id);
create index profiles_status_idx on public.profiles (status) where status <> 'active';

-- Private contact details and preferences (owner-only).
create table public.user_contact_settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  phone text check (phone ~ '^\+[1-9][0-9]{6,14}$'),
  whatsapp_number text check (whatsapp_number ~ '^\+[1-9][0-9]{6,14}$'),
  show_phone boolean not null default false,
  allow_chat boolean not null default true,
  allow_calls boolean not null default false,
  allow_whatsapp boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_privacy_settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  show_online_status boolean not null default true,
  show_last_seen boolean not null default true,
  send_read_receipts boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Last-seen tracking. Live "online" state should use Realtime Presence; this
-- table stores the persisted value and is only exposed through
-- public.get_user_presence(), which applies the privacy settings.
create table public.user_presence (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  is_online boolean not null default false,
  last_seen_at timestamptz,
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Account deletion requests and sanctions
-- ---------------------------------------------------------------------------

-- Kept after the account is deleted (no FK) as a compliance record.
create table public.account_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  reason text check (char_length(reason) <= 1000),
  status public.deletion_request_status not null default 'pending',
  requested_at timestamptz not null default now(),
  scheduled_for timestamptz not null default (now() + interval '14 days'),
  cancelled_at timestamptz,
  processed_at timestamptz,
  review_note text check (char_length(review_note) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index account_deletion_requests_open_key
  on public.account_deletion_requests (user_id) where status in ('pending', 'processing');
create index account_deletion_requests_due_idx
  on public.account_deletion_requests (scheduled_for) where status = 'pending';

-- User-visible record of sanctions. Internal moderator notes live in the
-- admin-only moderation tables.
create table public.user_sanctions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  sanction_type public.sanction_type not null,
  reason text not null check (char_length(reason) between 1 and 1000),
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  revoked_at timestamptz,
  created_by uuid,
  created_at timestamptz not null default now(),
  check (ends_at is null or ends_at > starts_at)
);

create index user_sanctions_user_idx on public.user_sanctions (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

-- Active = not banned and not inside a suspension window.
create function private.is_active_user(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = p_user_id
      and (p.status = 'active'
           or (p.status = 'suspended' and p.suspended_until is not null and p.suspended_until <= now()))
  )
$$;

create function private.assert_active_user(p_user_id uuid default null)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := coalesce(p_user_id, auth.uid());
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if not private.is_active_user(v_uid) then
    raise exception 'account_restricted' using errcode = '42501',
      detail = 'Suspended or banned accounts cannot perform this action.';
  end if;
end
$$;

-- Creates the application rows for a new Supabase Auth user. Only the display
-- name and language are read from user metadata; nothing privileged is.
create function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := left(btrim(coalesce(
    new.raw_user_meta_data ->> 'display_name',
    new.raw_user_meta_data ->> 'full_name',
    split_part(coalesce(new.email, ''), '@', 1)
  )), 80);
  v_language text := new.raw_user_meta_data ->> 'preferred_language';
begin
  if v_name is null or v_name = '' then
    v_name := 'User';
  end if;
  insert into public.profiles (id, display_name, preferred_language)
  values (new.id, v_name, case when v_language in ('ar', 'en') then v_language else 'ar' end);
  insert into public.user_contact_settings (user_id) values (new.id);
  insert into public.user_privacy_settings (user_id) values (new.id);
  insert into public.user_presence (user_id) values (new.id);
  return new;
end
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_auth_user();

-- ---------------------------------------------------------------------------
-- RPCs
-- ---------------------------------------------------------------------------

create function public.update_presence(p_is_online boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
begin
  update public.user_presence
  set is_online = coalesce(p_is_online, false),
      last_seen_at = now(),
      updated_at = now()
  where user_id = v_uid;
end
$$;

create function public.request_account_deletion(p_reason text default null)
returns public.account_deletion_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_request public.account_deletion_requests;
begin
  perform private.enforce_rate_limit('account_deletion_request', 5, interval '1 day');
  insert into public.account_deletion_requests (user_id, reason)
  values (v_uid, left(p_reason, 1000))
  returning * into v_request;
  return v_request;
exception when unique_violation then
  raise exception 'deletion_already_requested' using errcode = '23514';
end
$$;

create function public.cancel_account_deletion()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
begin
  update public.account_deletion_requests
  set status = 'cancelled', cancelled_at = now(), updated_at = now()
  where user_id = v_uid and status = 'pending';
  if not found then
    raise exception 'no_pending_deletion_request' using errcode = 'PT404';
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Triggers, RLS and grants
-- ---------------------------------------------------------------------------

create trigger profiles_updated_at before update on public.profiles
  for each row execute function private.set_updated_at();
create trigger profiles_protect_columns before update on public.profiles
  for each row execute function private.protect_columns(
    'id', 'status', 'suspended_until', 'is_verified', 'rating_avg', 'rating_count',
    'follower_count', 'created_at');
create trigger user_contact_settings_updated_at before update on public.user_contact_settings
  for each row execute function private.set_updated_at();
create trigger user_privacy_settings_updated_at before update on public.user_privacy_settings
  for each row execute function private.set_updated_at();
create trigger account_deletion_requests_updated_at before update on public.account_deletion_requests
  for each row execute function private.set_updated_at();

alter table public.profiles enable row level security;
alter table public.user_contact_settings enable row level security;
alter table public.user_privacy_settings enable row level security;
alter table public.user_presence enable row level security;
alter table public.account_deletion_requests enable row level security;
alter table public.user_sanctions enable row level security;

revoke all on public.profiles, public.user_contact_settings, public.user_privacy_settings,
  public.user_presence, public.account_deletion_requests, public.user_sanctions
  from anon, authenticated;

grant select on public.profiles to anon, authenticated;
grant update (display_name, username, bio, avatar_path, account_type, country_id, city_id, preferred_language)
  on public.profiles to authenticated;
grant select on public.user_contact_settings to authenticated;
grant update (phone, whatsapp_number, show_phone, allow_chat, allow_calls, allow_whatsapp)
  on public.user_contact_settings to authenticated;
grant select on public.user_privacy_settings to authenticated;
grant update (show_online_status, show_last_seen, send_read_receipts)
  on public.user_privacy_settings to authenticated;
grant select on public.user_presence to authenticated;
grant select on public.account_deletion_requests to authenticated;
grant select on public.user_sanctions to authenticated;

create policy "profiles are public unless banned" on public.profiles for select
  to anon, authenticated
  using (status <> 'banned' or id = (select auth.uid()) or (select private.is_admin()));
create policy "users update own profile" on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy "owner reads contact settings" on public.user_contact_settings for select
  to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "owner updates contact settings" on public.user_contact_settings for update
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "owner reads privacy settings" on public.user_privacy_settings for select
  to authenticated using (user_id = (select auth.uid()));
create policy "owner updates privacy settings" on public.user_privacy_settings for update
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "owner reads presence" on public.user_presence for select
  to authenticated using (user_id = (select auth.uid()));

create policy "owner or admin reads deletion requests" on public.account_deletion_requests for select
  to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));

create policy "owner or admin reads sanctions" on public.user_sanctions for select
  to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
