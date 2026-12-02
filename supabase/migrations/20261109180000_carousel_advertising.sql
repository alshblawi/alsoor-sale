-- Carousel advertising inquiries reuse support tickets.
--
-- Category `advertising` is listed only in the advertising inbox. Technical
-- support keeps every other category. Existing row policies stay in force:
-- "ticket owner and admin read tickets" and "ticket parties read replies"
-- still allow only the requester and an authorized administrator.
--
-- client_key makes a retry of the same send return the saved row. The insert
-- trigger, and therefore the admin or requester notification, runs only when
-- a new message is stored. Authenticated clients cannot write client_key
-- themselves; the column is not in their INSERT grant.
--
-- Apply before the next iOS build. Until this file is applied, the app cannot
-- save an advertising inquiry idempotently. Push delivery still requires the
-- deployed push-dispatcher function and the FIREBASE_SERVICE_ACCOUNT secret.
-- This file only stores the notification the dispatcher already sends.

alter type public.ticket_category add value if not exists 'advertising';

alter table public.support_tickets
  add column if not exists client_key uuid;

alter table public.support_messages
  add column if not exists client_key uuid;

create unique index if not exists support_tickets_client_key_key
  on public.support_tickets (user_id, client_key)
  where client_key is not null;

create unique index if not exists support_messages_client_key_key
  on public.support_messages (author_id, client_key)
  where client_key is not null;

drop function if exists public.open_support_ticket(text, text);

create function public.open_support_ticket(
  p_subject text,
  p_body text,
  p_category text default 'technical',
  p_client_key uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_subject text := btrim(coalesce(p_subject, ''));
  v_body text := btrim(coalesce(p_body, ''));
  v_category public.ticket_category := 'technical';
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if char_length(v_subject) < 3 or char_length(v_subject) > 150
     or char_length(v_body) < 1 or char_length(v_body) > 5000 then
    raise exception 'invalid_support_ticket' using errcode = '22023';
  end if;
  if btrim(coalesce(p_category, '')) = 'advertising' then
    v_category := 'advertising';
  end if;

  if p_client_key is not null then
    select t.id into v_id
    from public.support_tickets t
    where t.user_id = v_uid and t.client_key = p_client_key;
    if found then
      return v_id;
    end if;
  end if;

  insert into public.support_tickets (user_id, subject, category, client_key)
  values (v_uid, v_subject, v_category, p_client_key)
  on conflict do nothing
  returning id into v_id;

  if v_id is null then
    select t.id into v_id
    from public.support_tickets t
    where t.user_id = v_uid and t.client_key = p_client_key;
    return v_id;
  end if;

  insert into public.support_messages (ticket_id, author_id, body, is_staff, client_key)
  values (v_id, v_uid, v_body, false, p_client_key);

  return v_id;
end
$$;

drop function if exists public.list_support_tickets(text, text);

create function public.list_support_tickets(
  p_query text default '',
  p_status text default null,
  p_category text default null
)
returns table (
  id uuid,
  subject text,
  status text,
  category text,
  updated_at timestamptz,
  created_at timestamptz,
  requester_name text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_admin boolean := private.is_admin();
  v_query text := replace(replace(btrim(coalesce(p_query, '')), '%', ''), '_', '');
  v_status text := nullif(btrim(coalesce(p_status, '')), '');
  v_category text := nullif(btrim(coalesce(p_category, '')), '');
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  return query
  select
    t.id,
    t.subject,
    t.status::text,
    t.category::text,
    t.updated_at,
    t.created_at,
    p.display_name
  from public.support_tickets t
  left join public.profiles p on p.id = t.user_id
  where (t.user_id = v_uid or v_admin)
    and (v_status is null or t.status::text = v_status)
    and (v_query = '' or t.subject ilike '%' || v_query || '%')
    and (
      (v_category is null and t.category::text <> 'advertising')
      or (v_category is not null and t.category::text = v_category)
    )
  order by t.updated_at desc
  limit 40;
end
$$;

create or replace function public.send_support_message(
  p_ticket_id uuid,
  p_body text,
  p_client_key uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_body text := btrim(coalesce(p_body, ''));
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_ticket_id is null or char_length(v_body) < 1 or char_length(v_body) > 5000 then
    raise exception 'invalid_support_ticket' using errcode = '22023';
  end if;

  if p_client_key is not null then
    select m.id into v_id
    from public.support_messages m
    where m.author_id = v_uid and m.client_key = p_client_key;
    if found then
      return v_id;
    end if;
  end if;

  insert into public.support_messages (ticket_id, author_id, body, is_staff, client_key)
  values (p_ticket_id, v_uid, v_body, false, p_client_key)
  on conflict do nothing
  returning id into v_id;

  if v_id is null then
    select m.id into v_id
    from public.support_messages m
    where m.author_id = v_uid and m.client_key = p_client_key;
  end if;
  return v_id;
end
$$;

create or replace function public.reopen_support_ticket(p_ticket_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_ticket public.support_tickets;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  select * into v_ticket
  from public.support_tickets t
  where t.id = p_ticket_id;

  if not found or (v_ticket.user_id is distinct from v_uid and not private.is_admin()) then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;

  if v_ticket.status = 'closed' then
    update public.support_tickets
    set status = 'open',
        closed_at = null
    where id = p_ticket_id;
  end if;
end
$$;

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

    perform private.notify_admins(
      'support_reply',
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

  perform private.notify_admins(
    'support_reply',
    'New support message', 'رسالة دعم جديدة',
    left(new.body, 140), left(new.body, 140),
    jsonb_build_object('ticket_id', new.ticket_id),
    'support_ticket', new.ticket_id, 'support:' || new.id::text
  );
  return null;
end
$$;

revoke all on function public.open_support_ticket(text, text, text, uuid) from public, anon, authenticated;
revoke all on function public.list_support_tickets(text, text, text) from public, anon, authenticated;
revoke all on function public.send_support_message(uuid, text, uuid) from public, anon, authenticated;
revoke all on function public.reopen_support_ticket(uuid) from public, anon, authenticated;

grant execute on function public.open_support_ticket(text, text, text, uuid) to authenticated, service_role;
grant execute on function public.list_support_tickets(text, text, text) to authenticated, service_role;
grant execute on function public.send_support_message(uuid, text, uuid) to authenticated, service_role;
grant execute on function public.reopen_support_ticket(uuid) to authenticated, service_role;
