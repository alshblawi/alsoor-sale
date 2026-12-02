-- Reporting and blocking for the Flutter app.
--
-- Reports already live in public.reports. A client insert sets the reporter
-- from the session, keeps the row private to that reporter and administrators,
-- and opens or updates a moderation case. This migration does not loosen that.
-- Moderators review rows in public.reports and public.moderation_cases, and
-- in the app under Admin → Reports.
--
-- Blocking already rejects conversation creation and message inserts in both
-- directions. These functions make a repeated block a no-op, reject blocking
-- yourself, and tell the app whether messaging is closed without revealing
-- who created the other person's block.

create or replace function public.block_user(p_blocked_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_blocked_id is null or p_blocked_id = v_uid then
    raise exception 'cannot_block_self' using errcode = '23514';
  end if;
  if not exists (select 1 from public.profiles p where p.id = p_blocked_id) then
    raise exception 'user_not_available' using errcode = '23514';
  end if;
  insert into public.user_blocks (blocker_id, blocked_id)
  values (v_uid, p_blocked_id)
  on conflict (blocker_id, blocked_id) do nothing;
end
$$;

create or replace function public.conversation_block_state(p_user_id uuid)
returns table (blocked_by_me boolean, messaging_closed boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_user_id is null or p_user_id = v_uid then
    blocked_by_me := false;
    messaging_closed := false;
    return next;
    return;
  end if;
  blocked_by_me := exists (
    select 1 from public.user_blocks b
    where b.blocker_id = v_uid and b.blocked_id = p_user_id
  );
  messaging_closed := private.is_blocked_between(v_uid, p_user_id);
  return next;
end
$$;

create or replace function public.list_blocked_users()
returns table (user_id uuid, display_name text, blocked_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select b.blocked_id, p.display_name, b.created_at
  from public.user_blocks b
  join public.profiles p on p.id = b.blocked_id
  where b.blocker_id = auth.uid()
  order by b.created_at desc, b.blocked_id
$$;

-- Existing conversations stay readable. A block from either person, including
-- a company owner, rejects a new message from every participant.
create or replace function private.messages_reject_when_blocked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
  v_owner uuid;
begin
  if new.sender_id is null then
    return new;
  end if;
  select * into v_conversation from public.conversations where id = new.conversation_id;
  if v_conversation.id is null then
    return new;
  end if;
  if v_conversation.company_id is not null then
    select c.owner_id into v_owner from public.companies c where c.id = v_conversation.company_id;
  end if;
  if private.is_blocked_between(new.sender_id, v_conversation.buyer_id)
     or private.is_blocked_between(new.sender_id, v_conversation.seller_id)
     or private.is_blocked_between(v_conversation.buyer_id, v_conversation.seller_id)
     or (v_owner is not null and (
       private.is_blocked_between(new.sender_id, v_owner)
       or private.is_blocked_between(v_conversation.buyer_id, v_owner)
     )) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;
  return new;
end
$$;

drop trigger if exists messages_reject_when_blocked on public.messages;
create trigger messages_reject_when_blocked
  before insert on public.messages
  for each row execute function private.messages_reject_when_blocked();

revoke all on function public.block_user(uuid) from public, anon, authenticated;
revoke all on function public.conversation_block_state(uuid) from public, anon, authenticated;
revoke all on function public.list_blocked_users() from public, anon, authenticated;
revoke all on function private.messages_reject_when_blocked() from public, anon, authenticated, service_role;

grant execute on function public.block_user(uuid) to authenticated, service_role;
grant execute on function public.conversation_block_state(uuid) to authenticated, service_role;
grant execute on function public.list_blocked_users() to authenticated, service_role;
