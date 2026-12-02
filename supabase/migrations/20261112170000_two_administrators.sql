-- Two existing Auth accounts can be administrators. Not deployed.
-- Does not create users, change passwords, profiles, listings, conversations,
-- or verification status, and does not replace the current administrator row.
-- Official support notifications go to alsoor@info.com when that membership
-- is present. alshblawi92@gmail.com remains an administrator.

alter table private.admin_users
  drop constraint if exists admin_users_singleton_key;

alter table private.admin_users
  add column if not exists support_recipient boolean not null default false;

create unique index if not exists admin_users_one_support_recipient
  on private.admin_users (support_recipient)
  where support_recipient;

create or replace function private.notify_official_support(
  p_title_en text,
  p_title_ar text,
  p_body_en text,
  p_body_ar text,
  p_data jsonb,
  p_entity_type text,
  p_entity_id uuid,
  p_dedupe_key text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_recipient uuid;
begin
  select a.user_id into v_recipient
  from private.admin_users a
  join auth.users u on u.id = a.user_id
  where a.support_recipient
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
  limit 1;
  if v_recipient is not null then
    perform private.notify(
      v_recipient, 'support_reply', p_title_en, p_title_ar, p_body_en, p_body_ar,
      p_data, p_entity_type, p_entity_id, p_dedupe_key
    );
    return;
  end if;
  perform private.notify_admins(
    'support_reply', p_title_en, p_title_ar, p_body_en, p_body_ar,
    p_data, p_entity_type, p_entity_id, p_dedupe_key
  );
end
$$;

revoke all on function private.notify_official_support(text, text, text, text, jsonb, text, uuid, text)
  from public, anon, authenticated;

create or replace function private.support_messages_after_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_category text;
begin
  update public.support_tickets
  set status = case when new.is_staff then 'pending_user' else 'open' end::public.ticket_status,
      last_reply_at = new.created_at
  where id = new.ticket_id
  returning user_id, category::text into v_owner, v_category;

  if v_category = 'advertising' then
    if new.is_staff then
      if v_owner is not null and v_owner is distinct from new.author_id then
        perform private.notify(
          v_owner, 'support_reply',
          'Administration replied to your advertising inquiry',
          'ردت الإدارة على استفسارك الإعلاني',
          left(new.body, 140), left(new.body, 140),
          jsonb_build_object('ticket_id', new.ticket_id),
          'advertising_inquiry', new.ticket_id, 'support:' || new.id::text
        );
      end if;
      return null;
    end if;

    perform private.notify_official_support(
      'New advertising inquiry', 'استفسار إعلاني جديد',
      left(new.body, 140), left(new.body, 140),
      jsonb_build_object('ticket_id', new.ticket_id),
      'advertising_inquiry', new.ticket_id, 'support:' || new.id::text
    );
    return null;
  end if;

  if new.is_staff then
    if v_owner is not null and v_owner is distinct from new.author_id then
      perform private.notify(
        v_owner, 'support_reply',
        'Support replied to your ticket', 'رد الدعم على تذكرتك',
        left(new.body, 140), left(new.body, 140),
        jsonb_build_object('ticket_id', new.ticket_id),
        'support_ticket', new.ticket_id, 'support:' || new.id::text
      );
    end if;
    return null;
  end if;

  perform private.notify_official_support(
    'New support message', 'رسالة دعم جديدة',
    left(new.body, 140), left(new.body, 140),
    jsonb_build_object('ticket_id', new.ticket_id),
    'support_ticket', new.ticket_id, 'support:' || new.id::text
  );
  return null;
end
$$;

do $$
declare
  v_existing uuid;
  v_support uuid;
  v_existing_count integer;
  v_support_count integer;
begin
  select count(*) into v_existing_count
  from auth.users
  where email = 'alshblawi92@gmail.com'
    and deleted_at is null;
  select count(*) into v_support_count
  from auth.users
  where email = 'alsoor@info.com'
    and deleted_at is null;

  if v_existing_count <> 1 or v_support_count <> 1 then
    raise notice 'both administrator accounts were not found; membership was not changed and no account was created';
    return;
  end if;

  select id into v_existing
  from auth.users
  where email = 'alshblawi92@gmail.com'
    and deleted_at is null;
  select id into v_support
  from auth.users
  where email = 'alsoor@info.com'
    and deleted_at is null;

  insert into private.admin_users (user_id, note)
  values (v_existing, 'Existing Auth account alshblawi92@gmail.com')
  on conflict (user_id) do nothing;

  insert into private.admin_users (user_id, note)
  values (v_support, 'Existing Auth account alsoor@info.com')
  on conflict (user_id) do nothing;

  update private.admin_users
  set support_recipient = (user_id = v_support);
end
$$;
