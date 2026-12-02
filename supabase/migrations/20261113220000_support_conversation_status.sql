-- Live support stays one direct conversation until the designated support
-- account closes it. Not executed. Do not run against production until reviewed.
-- Reuses public.conversations and public.messages. Does not delete history.

alter table public.conversations
  add column if not exists support_status text,
  add column if not exists support_closed_at timestamptz,
  add column if not exists support_closed_by uuid;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'conversations_support_status_check'
      and conrelid = 'public.conversations'::regclass
  ) then
    alter table public.conversations
      add constraint conversations_support_status_check
      check (support_status is null or support_status in ('open', 'resolved'));
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'conversations_support_closed_by_fkey'
      and conrelid = 'public.conversations'::regclass
  ) then
    alter table public.conversations
      add constraint conversations_support_closed_by_fkey
      foreign key (support_closed_by) references public.profiles (id) on delete set null;
  end if;
end
$$;

comment on column public.conversations.support_status is
  'open or resolved for the official support thread. Null on ordinary chats.';
comment on column public.conversations.support_closed_at is
  'When the designated support account closed the thread.';
comment on column public.conversations.support_closed_by is
  'The support account that closed the thread.';

-- Existing support threads stay the same row and become open. History is kept.
update public.conversations c
set support_status = 'open'
where c.support_status is null
  and c.listing_id is null
  and c.company_id is null
  and c.merged_into is null
  and (
    c.buyer_id in (select a.user_id from private.admin_users a where a.support_recipient)
    or c.seller_id in (select a.user_id from private.admin_users a where a.support_recipient)
  );

create or replace function private.messages_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
begin
  select * into v_conversation from public.conversations where id = new.conversation_id;
  if v_conversation.support_status = 'resolved'
     and not (new.kind = 'system' and new.sender_id is null) then
    raise exception 'support_conversation_resolved' using errcode = '42501';
  end if;
  if new.sender_id is not null then
    perform private.assert_active_user(new.sender_id);
    perform private.enforce_rate_limit('message_send_minute', 30, interval '1 minute');
    perform private.enforce_rate_limit('message_send_day', 2000, interval '1 day');
    if new.sender_id = v_conversation.buyer_id then
      if private.is_blocked_between(new.sender_id, v_conversation.seller_id)
         or (v_conversation.company_id is not null and private.is_blocked_between(new.sender_id,
               (select c.owner_id from public.companies c where c.id = v_conversation.company_id))) then
        raise exception 'user_blocked' using errcode = '42501';
      end if;
    elsif private.is_blocked_between(new.sender_id, v_conversation.buyer_id) then
      raise exception 'user_blocked' using errcode = '42501';
    end if;
    if v_conversation.buyer_id is null or (v_conversation.company_id is null and v_conversation.seller_id is null) then
      raise exception 'conversation_closed' using errcode = '23514',
        detail = 'The other participant deleted their account.';
    end if;
  end if;
  if new.reply_to_id is not null and not exists (
    select 1 from public.messages m where m.id = new.reply_to_id and m.conversation_id = new.conversation_id
  ) then
    raise exception 'reply_not_in_conversation' using errcode = '23514';
  end if;
  return new;
end
$$;

-- Parties still read their own threads. An administrator may also read an
-- official support thread. A reported private chat stays readable by an admin.
-- Ordinary chats stay private.
create or replace function private.can_read_conversation(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.conversations c
    where c.id = p_conversation_id
      and (
        c.buyer_id = auth.uid()
        or (c.company_id is null and c.seller_id = auth.uid())
        or (c.company_id is not null and private.has_company_permission(c.company_id, 'view_chats'))
        or (private.is_admin() and exists (
              select 1 from public.reports r where r.conversation_id = c.id))
        or (
          private.is_admin()
          and c.listing_id is null
          and c.company_id is null
          and (
            c.buyer_id in (select a.user_id from private.admin_users a where a.support_recipient)
            or c.seller_id in (select a.user_id from private.admin_users a where a.support_recipient)
          )
        )
      )
  )
$$;

create or replace function public.start_support_conversation()
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_support uuid;
  v_conversation public.conversations;
begin
  select a.user_id into v_support
  from private.admin_users a
  join auth.users u on u.id = a.user_id
  where a.support_recipient
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
  limit 1;

  if v_support is null then
    raise exception 'support_not_configured' using errcode = 'PT404';
  end if;
  v_conversation := private.open_direct_user_conversation(v_support, true);
  if v_conversation.support_status is null then
    update public.conversations
    set support_status = 'open'
    where id = v_conversation.id
      and support_status is null
    returning * into v_conversation;
  end if;
  return v_conversation;
end
$$;

revoke all on function public.start_support_conversation() from public;
grant execute on function public.start_support_conversation() to authenticated;

create or replace function public.close_support_conversation(p_conversation_id uuid)
returns public.messages
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_support uuid;
  v_conversation public.conversations;
  v_user uuid;
  v_message public.messages;
  v_notice text := 'تم حل المشكلة. أغلق فريق الدعم هذه المحادثة، والسجل يبقى محفوظاً.';
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  select a.user_id into v_support
  from private.admin_users a
  join auth.users u on u.id = a.user_id
  where a.support_recipient
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
  limit 1;
  if v_support is null or v_uid is distinct from v_support then
    raise exception 'support_close_forbidden' using errcode = '42501';
  end if;

  select * into v_conversation
  from public.conversations
  where id = p_conversation_id
  for update;
  if not found
     or v_conversation.listing_id is not null
     or v_conversation.company_id is not null
     or v_conversation.merged_into is not null
     or (
       v_support is distinct from v_conversation.buyer_id
       and v_support is distinct from v_conversation.seller_id
     ) then
    raise exception 'conversation_not_found' using errcode = 'PT404';
  end if;
  if v_conversation.support_status = 'resolved' then
    raise exception 'support_conversation_resolved' using errcode = '42501';
  end if;

  v_user := case
    when v_conversation.buyer_id = v_support then v_conversation.seller_id
    else v_conversation.buyer_id
  end;

  update public.conversations
  set support_status = 'resolved',
      support_closed_at = now(),
      support_closed_by = v_uid,
      updated_at = now()
  where id = p_conversation_id;

  insert into public.messages (conversation_id, sender_id, kind, body)
  values (p_conversation_id, null, 'system', v_notice)
  returning * into v_message;

  if v_user is not null then
    perform private.notify(
      v_user,
      'support_reply',
      'Your issue was resolved',
      'تم حل المشكلة',
      'Support closed this conversation. The history is kept.',
      v_notice,
      jsonb_build_object('conversation_id', p_conversation_id, 'message_id', v_message.id),
      'conversation',
      p_conversation_id,
      'support-resolved:' || p_conversation_id::text
    );
  end if;
  return v_message;
end
$$;

revoke all on function public.close_support_conversation(uuid) from public, anon;
grant execute on function public.close_support_conversation(uuid) to authenticated;
