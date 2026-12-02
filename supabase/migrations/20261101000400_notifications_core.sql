-- forsale · 0400 · Notification core and event outbox
-- In-app inbox, per-type preferences, device push tokens and a server-side
-- outbox that later migrations write domain events to. Push delivery itself
-- is performed by a trusted Edge Function (see EDGE_FUNCTIONS_AND_JOBS.md).

create type public.notification_type as enum (
  'listing_published',
  'listing_expiring',
  'listing_expired',
  'listing_renewed',
  'listing_moderated',
  'chat_message',
  'favorite_price_drop',
  'saved_search_match',
  'followed_seller_listing',
  'review_received',
  'job_application_received',
  'job_application_status',
  'company_status',
  'company_invitation',
  'company_transfer',
  'license_expiring',
  'report_update',
  'appeal_update',
  'support_reply',
  'account_status',
  'campaign',
  'system'
);

create type public.push_platform as enum ('ios', 'android', 'web');
create type public.push_status as enum ('pending', 'sent', 'failed', 'skipped');

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  type public.notification_type not null,
  title_en text not null check (char_length(title_en) <= 200),
  title_ar text not null check (char_length(title_ar) <= 200),
  body_en text check (char_length(body_en) <= 1000),
  body_ar text check (char_length(body_ar) <= 1000),
  data jsonb not null default '{}'::jsonb check (jsonb_typeof(data) = 'object'),
  entity_type text,
  entity_id uuid,
  campaign_id uuid,
  dedupe_key text,
  push_status public.push_status not null default 'pending',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create unique index notifications_dedupe_key on public.notifications (user_id, dedupe_key)
  where dedupe_key is not null;
create index notifications_inbox_idx on public.notifications (user_id, created_at desc, id desc);
create index notifications_unread_idx on public.notifications (user_id) where read_at is null;
create index notifications_push_pending_idx on public.notifications (created_at)
  where push_status = 'pending';

create table public.notification_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  notification_type public.notification_type not null,
  in_app_enabled boolean not null default true,
  push_enabled boolean not null default true,
  email_enabled boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (user_id, notification_type)
);

create table public.push_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null unique check (char_length(token) between 10 and 4096),
  platform public.push_platform not null,
  app_version text check (char_length(app_version) <= 40),
  locale text check (locale in ('ar', 'en')),
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  revoked_at timestamptz
);

create index push_tokens_user_idx on public.push_tokens (user_id) where revoked_at is null;

-- Server-only outbox for fan-out work (price drops, followers, alerts).
create table private.event_outbox (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,
  aggregate_type text not null,
  aggregate_id uuid not null,
  payload jsonb not null default '{}'::jsonb,
  attempts integer not null default 0,
  last_error text,
  created_at timestamptz not null default now(),
  processed_at timestamptz
);
revoke all on private.event_outbox from public, anon, authenticated;

create index event_outbox_pending_idx on private.event_outbox (created_at) where processed_at is null;

create function private.enqueue_event(
  p_event_type text,
  p_aggregate_type text,
  p_aggregate_id uuid,
  p_payload jsonb default '{}'::jsonb
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.event_outbox (event_type, aggregate_type, aggregate_id, payload)
  values (p_event_type, p_aggregate_type, p_aggregate_id, coalesce(p_payload, '{}'::jsonb));
$$;

-- Creates an inbox notification respecting the recipient's preferences.
-- Returns the new id, or NULL when suppressed or deduplicated.
create function private.notify(
  p_user_id uuid,
  p_type public.notification_type,
  p_title_en text,
  p_title_ar text,
  p_body_en text default null,
  p_body_ar text default null,
  p_data jsonb default '{}'::jsonb,
  p_entity_type text default null,
  p_entity_id uuid default null,
  p_dedupe_key text default null,
  p_campaign_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_in_app boolean := true;
  v_push boolean := true;
  v_id uuid;
begin
  if p_user_id is null then
    return null;
  end if;
  select np.in_app_enabled, np.push_enabled into v_in_app, v_push
  from public.notification_preferences np
  where np.user_id = p_user_id and np.notification_type = p_type;
  v_in_app := coalesce(v_in_app, true);
  v_push := coalesce(v_push, true);
  if not v_in_app and not v_push then
    return null;
  end if;

  insert into public.notifications (
    user_id, type, title_en, title_ar, body_en, body_ar, data,
    entity_type, entity_id, campaign_id, dedupe_key, push_status
  ) values (
    p_user_id, p_type, left(p_title_en, 200), left(p_title_ar, 200),
    left(p_body_en, 1000), left(p_body_ar, 1000), coalesce(p_data, '{}'::jsonb),
    p_entity_type, p_entity_id, p_campaign_id, p_dedupe_key,
    case when v_push then 'pending' else 'skipped' end::public.push_status
  )
  on conflict (user_id, dedupe_key) where dedupe_key is not null do nothing
  returning id into v_id;
  return v_id;
end
$$;

-- Registers (or re-assigns) a device token to the caller. A token moves to
-- the latest signed-in user, so a shared device never notifies a previous
-- account.
create function public.register_push_token(
  p_token text,
  p_platform public.push_platform,
  p_app_version text default null,
  p_locale text default null
)
returns public.push_tokens
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_row public.push_tokens;
begin
  perform private.enforce_rate_limit('register_push_token', 30, interval '1 hour');
  insert into public.push_tokens (user_id, token, platform, app_version, locale)
  values (v_uid, p_token, p_platform, left(p_app_version, 40),
          case when p_locale in ('ar', 'en') then p_locale end)
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        app_version = excluded.app_version,
        locale = excluded.locale,
        last_seen_at = now(),
        revoked_at = null
  returning * into v_row;
  return v_row;
end
$$;

create function public.mark_all_notifications_read()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_count integer;
begin
  update public.notifications set read_at = now()
  where user_id = v_uid and read_at is null;
  get diagnostics v_count = row_count;
  return v_count;
end
$$;

-- ---------------------------------------------------------------------------
-- Triggers, RLS and grants
-- ---------------------------------------------------------------------------

create trigger notification_preferences_updated_at before update on public.notification_preferences
  for each row execute function private.set_updated_at();

create function private.notification_preferences_set_owner()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.user_id := auth.uid();
  end if;
  return new;
end
$$;

create trigger notification_preferences_set_owner before insert on public.notification_preferences
  for each row execute function private.notification_preferences_set_owner();

alter table public.notifications enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.push_tokens enable row level security;

revoke all on public.notifications, public.notification_preferences, public.push_tokens
  from anon, authenticated;
grant select, delete on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;
grant select, delete on public.notification_preferences to authenticated;
grant insert (notification_type, in_app_enabled, push_enabled, email_enabled)
  on public.notification_preferences to authenticated;
grant update (in_app_enabled, push_enabled, email_enabled)
  on public.notification_preferences to authenticated;
grant select, delete on public.push_tokens to authenticated;

create policy "owner reads notifications" on public.notifications for select
  to authenticated using (user_id = (select auth.uid()));
create policy "owner marks notifications read" on public.notifications for update
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "owner deletes notifications" on public.notifications for delete
  to authenticated using (user_id = (select auth.uid()));

create policy "owner manages notification preferences" on public.notification_preferences for all
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "owner reads push tokens" on public.push_tokens for select
  to authenticated using (user_id = (select auth.uid()));
create policy "owner deletes push tokens" on public.push_tokens for delete
  to authenticated using (user_id = (select auth.uid()));
