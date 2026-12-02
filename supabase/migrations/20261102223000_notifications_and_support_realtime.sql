-- forsale · one notification per chat or support message, notify the
-- administrator when a user writes to support, and publish the tables the
-- app listens to. Apply this file in the Supabase SQL editor. Do not deploy
-- it from the app.

create or replace function private.messages_after_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
  v_recipient uuid;
  v_preview text;
begin
  update public.conversations
  set last_message_id = new.id, last_message_at = new.created_at, updated_at = now()
  where id = new.conversation_id
  returning * into v_conversation;

  if new.sender_id is null or new.kind = 'system' then
    return null;
  end if;

  perform private.ensure_participant(new.conversation_id, new.sender_id);
  update public.conversation_participants
  set last_read_at = new.created_at, last_delivered_at = new.created_at
  where conversation_id = new.conversation_id and user_id = new.sender_id;

  v_preview := case new.kind
    when 'text' then left(new.body, 100)
    when 'image' then 'Photo'
    when 'video' then 'Video'
    when 'voice' then 'Voice'
    else 'Attachment'
  end;

  -- One row per person. A direct chat notifies the other person. A company
  -- chat notifies the buyer when staff reply, and, when the buyer writes,
  -- the active owner plus members who hold view_chats. The owner role is the
  -- current owner; seller_id is only who owned the company when the chat
  -- opened, so a company chat does not use it. Removed, banned, muted, and
  -- the sender are skipped. The owner is ordered first so the fan-out cap
  -- cannot drop them. private.notify applies preferences and the per-message
  -- dedupe key.
  for v_recipient in
    select r.user_id
    from (
      select v_conversation.buyer_id as user_id, 2 as sort_key
      where v_conversation.buyer_id is not null
        and v_conversation.buyer_id <> new.sender_id
      union
      select v_conversation.seller_id, 2
      where v_conversation.company_id is null
        and v_conversation.seller_id is not null
        and v_conversation.seller_id <> new.sender_id
      union
      select m.user_id, case when m.role = 'owner' or m.user_id = c.owner_id then 0 else 1 end
      from public.company_members m
      join public.companies c on c.id = m.company_id
      join public.profiles p on p.id = m.user_id and p.status <> 'banned'
      where v_conversation.company_id is not null
        and new.sender_id = v_conversation.buyer_id
        and m.company_id = v_conversation.company_id
        and m.status = 'active'
        and m.user_id <> new.sender_id
        and (m.role = 'owner' or 'view_chats' = any (m.permissions))
    ) r
    where r.user_id is not null
      and r.user_id <> new.sender_id
      and not exists (
        select 1 from public.conversation_participants p
        where p.conversation_id = new.conversation_id and p.user_id = r.user_id
          and p.muted_until is not null and p.muted_until > now()
      )
    group by r.user_id
    order by min(r.sort_key), r.user_id
    limit 25
  loop
    perform private.notify(v_recipient, 'chat_message',
      'New message', 'رسالة جديدة', v_preview, v_preview,
      jsonb_build_object('conversation_id', new.conversation_id, 'message_id', new.id),
      'conversation', new.conversation_id,
      'chat:' || new.id::text);
  end loop;
  return null;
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
  v_admin uuid;
begin
  update public.support_tickets
  set status = case when new.is_staff then 'pending_user' else 'open' end::public.ticket_status,
      last_reply_at = new.created_at
  where id = new.ticket_id
  returning user_id into v_owner;

  if new.is_staff then
    if v_owner is not null and v_owner is distinct from new.author_id then
      perform private.notify(
        v_owner,
        'support_reply',
        'Support replied to your ticket',
        'رد الدعم على تذكرتك',
        left(new.body, 140),
        left(new.body, 140),
        jsonb_build_object('ticket_id', new.ticket_id),
        'support_ticket',
        new.ticket_id,
        'support:' || new.id::text
      );
    end if;
    return null;
  end if;

  select a.user_id into v_admin from private.admin_users a limit 1;
  if v_admin is not null and v_admin is distinct from new.author_id then
    perform private.notify(
      v_admin,
      'support_reply',
      'New support message',
      'رسالة دعم جديدة',
      left(new.body, 140),
      left(new.body, 140),
      jsonb_build_object('ticket_id', new.ticket_id),
      'support_ticket',
      new.ticket_id,
      'support:' || new.id::text
    );
  end if;
  return null;
end
$$;

do $$
declare
  v_table text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping Realtime setup.';
    return;
  end if;
  foreach v_table in array array['follows', 'support_messages', 'support_tickets'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = v_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end
$$;
