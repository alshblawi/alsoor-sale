-- ALSOOR: registration consent, support categories, and the 60-second
-- listing-video limit.
--
-- Do not rewrite applied migrations. This file replaces functions in place.
-- Existing profiles, conversations, support tickets, and listing videos are
-- left as they are. Videos already stored may be longer than 60 seconds.

-- ---------------------------------------------------------------------------
-- Legal consent. Recorded only for new ALSOOR app registrations.
-- ---------------------------------------------------------------------------

create table public.user_legal_consents (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  terms_version text not null check (terms_version = '2026-11-07'),
  privacy_version text not null check (privacy_version = '2026-11-07'),
  accepted_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

alter table public.user_legal_consents enable row level security;

create policy "owner and admin read legal consent"
  on public.user_legal_consents
  for select
  to authenticated
  using (user_id = (select auth.uid()) or private.is_admin());

revoke all on table public.user_legal_consents from public, anon, authenticated;
grant select on table public.user_legal_consents to authenticated;

-- Dashboard and database tests create auth users without
-- registration_source. Those accounts still succeed and do not get a
-- consent row. The app always sends registration_source = alsoor_app, and
-- that path is refused unless the current document versions were accepted.
-- accepted_at is the database clock, not a timestamp from the client.
create or replace function private.handle_new_auth_user()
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
  v_account text := new.raw_user_meta_data ->> 'account_type';
  v_app boolean := new.raw_user_meta_data ->> 'registration_source' = 'alsoor_app';
begin
  if v_app and (
    (new.raw_user_meta_data -> 'legal_consent') is distinct from 'true'::jsonb
    or new.raw_user_meta_data ->> 'legal_terms_version' is distinct from '2026-11-07'
    or new.raw_user_meta_data ->> 'legal_privacy_version' is distinct from '2026-11-07'
  ) then
    raise exception 'legal_consent_required' using errcode = '23514';
  end if;

  if v_name is null or v_name = '' then
    v_name := 'User';
  end if;
  insert into public.profiles (id, display_name, preferred_language, account_type)
  values (
    new.id,
    v_name,
    case when v_language in ('ar', 'en') then v_language else 'ar' end,
    case when v_account = 'company' then 'company'::public.account_type else 'personal'::public.account_type end
  );
  insert into public.user_contact_settings (user_id) values (new.id);
  insert into public.user_privacy_settings (user_id) values (new.id);
  insert into public.user_presence (user_id) values (new.id);
  if v_app then
    insert into public.user_legal_consents (user_id, terms_version, privacy_version, accepted_at)
    values (new.id, '2026-11-07', '2026-11-07', now());
  end if;
  return new;
end
$$;

-- ---------------------------------------------------------------------------
-- Support. Category changes stay inside the admin RPC. Authenticated users
-- still have no UPDATE grant on support_tickets.
--
-- A user message already notifies administrators once. private.notify uses
-- the dedupe key support:<message id>, so the same message does not create
-- a second push. This migration does not add another notification for the
-- ticket row, because opening a ticket inserts that first message.
-- ---------------------------------------------------------------------------

drop function public.admin_update_support_ticket(uuid, public.ticket_status, public.ticket_priority);

create function public.admin_update_support_ticket(
  p_ticket_id uuid,
  p_status public.ticket_status default null,
  p_priority public.ticket_priority default null,
  p_category public.ticket_category default null
)
returns public.support_tickets
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ticket public.support_tickets;
begin
  perform private.assert_admin();
  if p_status is null and p_priority is null and p_category is null then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;
  update public.support_tickets
  set status = coalesce(p_status, status),
      priority = coalesce(p_priority, priority),
      category = coalesce(p_category, category),
      closed_at = case
        when p_status is null then closed_at
        when p_status = 'closed' then coalesce(closed_at, now())
      end
  where id = p_ticket_id
  returning * into v_ticket;
  if not found then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action(
    'support_ticket_updated', 'support_ticket', p_ticket_id,
    jsonb_build_object('status', p_status, 'priority', p_priority, 'category', p_category)
  );
  return v_ticket;
end
$$;

revoke all on function public.admin_update_support_ticket(
  uuid, public.ticket_status, public.ticket_priority, public.ticket_category
) from public, anon;
grant execute on function public.admin_update_support_ticket(
  uuid, public.ticket_status, public.ticket_priority, public.ticket_category
) to authenticated;

-- ---------------------------------------------------------------------------
-- Listing video. New or changed durations must be from 0 to 60 seconds,
-- including exactly 60. The table check stays at 180 seconds so a video
-- that was already stored is not rejected and is not deleted. Keeping an
-- existing video does not change duration_seconds, so this trigger allows
-- that update. Images are ignored. Chat attachments are a different table.
-- ---------------------------------------------------------------------------

create function private.enforce_listing_video_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.media_type <> 'video' then
    return new;
  end if;
  if tg_op = 'UPDATE' and new.duration_seconds is not distinct from old.duration_seconds then
    return new;
  end if;
  if new.duration_seconds is null
     or new.duration_seconds <= 0
     or new.duration_seconds > 60 then
    raise exception 'video_too_long' using errcode = '23514';
  end if;
  return new;
end
$$;

create trigger listing_media_video_limit
  before insert or update on public.listing_media
  for each row execute function private.enforce_listing_video_limit();

revoke all on function private.enforce_listing_video_limit()
  from public, anon, authenticated, service_role;
