-- forsale · 0700 · Chat
-- Private buyer/seller conversations linked to listings, messages with
-- attachments, delivery/read watermarks, per-user deletion and muting,
-- user blocking, presence privacy and message search.
--
-- Access model
--   * Individual listing: the buyer and the seller.
--   * Company listing: the buyer, and company members holding view_chats
--     (read) / reply_chats (send). Access follows the permission, not the
--     original poster, so departed employees lose access immediately.
--   * The administrator can read a conversation only after it (or one of its
--     messages) has been reported (added in the moderation migration).
--
-- Receipts use per-participant watermarks (last_delivered_at / last_read_at)
-- instead of one row per message, which keeps writes O(1) per read event.

create type public.message_kind as enum ('text', 'image', 'video', 'document', 'voice', 'system');
create type public.attachment_kind as enum ('image', 'video', 'document', 'voice');
create type public.participant_role as enum ('buyer', 'seller');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.user_blocks (
  id uuid primary key default gen_random_uuid(),
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create index user_blocks_blocked_idx on public.user_blocks (blocked_id);

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid references public.listings (id) on delete set null,
  buyer_id uuid references public.profiles (id) on delete set null,
  seller_id uuid references public.profiles (id) on delete set null,
  company_id uuid references public.companies (id) on delete set null,
  last_message_id uuid,
  last_message_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (buyer_id is distinct from seller_id or buyer_id is null)
);

create unique index conversations_listing_buyer_key on public.conversations (listing_id, buyer_id)
  where listing_id is not null and buyer_id is not null;
create index conversations_buyer_idx on public.conversations (buyer_id, last_message_at desc nulls last);
create index conversations_seller_idx on public.conversations (seller_id, last_message_at desc nulls last);
create index conversations_company_idx on public.conversations (company_id, last_message_at desc nulls last)
  where company_id is not null;

-- Per-user conversation state (created on demand for company staff).
create table public.conversation_participants (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.participant_role not null,
  last_delivered_at timestamptz,
  last_read_at timestamptz,
  muted_until timestamptz,
  cleared_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (conversation_id, user_id)
);

create index conversation_participants_user_idx on public.conversation_participants (user_id);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id uuid references public.profiles (id) on delete set null,
  kind public.message_kind not null default 'text',
  body text check (char_length(body) <= 4000),
  reply_to_id uuid references public.messages (id) on delete set null,
  -- Client-generated id for idempotent retries.
  client_message_id uuid,
  created_at timestamptz not null default now(),
  deleted_at timestamptz,
  search_vector tsvector generated always as (
    to_tsvector('simple'::regconfig, private.normalize_search_text(body))
  ) stored,
  check (deleted_at is not null or kind <> 'text' or char_length(btrim(coalesce(body, ''))) > 0)
);

create index messages_conversation_idx on public.messages (conversation_id, created_at desc, id desc);
create index messages_search_idx on public.messages using gin (search_vector);
create unique index messages_client_id_key on public.messages (sender_id, client_message_id)
  where client_message_id is not null;

create table public.message_attachments (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.messages (id) on delete cascade,
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  uploader_id uuid references public.profiles (id) on delete set null,
  kind public.attachment_kind not null,
  -- Path in the private `chat-attachments` bucket:
  -- <conversation_id>/<uploader_id>/<file>
  storage_path text not null unique
    check (storage_path like (conversation_id::text || '/' || uploader_id::text || '/%')),
  file_name text check (char_length(file_name) <= 200),
  mime_type text not null check (char_length(mime_type) <= 100),
  size_bytes bigint check (size_bytes between 1 and 26214400),
  duration_seconds numeric(7, 2) check (duration_seconds > 0 and duration_seconds <= 900),
  width integer,
  height integer,
  created_at timestamptz not null default now()
);

create index message_attachments_message_idx on public.message_attachments (message_id);
create index message_attachments_media_idx on public.message_attachments (conversation_id, kind, created_at desc);

-- ---------------------------------------------------------------------------
-- Access helpers
-- ---------------------------------------------------------------------------

create function private.is_blocked_between(p_a uuid, p_b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_a is not null and p_b is not null and exists (
    select 1 from public.user_blocks b
    where (b.blocker_id = p_a and b.blocked_id = p_b)
       or (b.blocker_id = p_b and b.blocked_id = p_a)
  )
$$;

-- Replaced in the moderation migration to add reported-conversation access
-- for the administrator.
create function private.can_read_conversation(p_conversation_id uuid)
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
      )
  )
$$;

create function private.can_send_in_conversation(p_conversation_id uuid)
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
        or (c.company_id is not null and private.has_company_permission(c.company_id, 'reply_chats'))
      )
  )
$$;

-- Message visibility: conversation access and not before the caller's own
-- "delete conversation for me" point.
create function private.message_visible(p_conversation_id uuid, p_created_at timestamptz)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_read_conversation(p_conversation_id)
     and p_created_at > coalesce((
       select p.cleared_at from public.conversation_participants p
       where p.conversation_id = p_conversation_id and p.user_id = auth.uid()
     ), '-infinity'::timestamptz)
$$;

create function private.ensure_participant(p_conversation_id uuid, p_user_id uuid)
returns public.conversation_participants
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.conversation_participants;
  v_role public.participant_role;
begin
  select case when c.buyer_id = p_user_id then 'buyer' else 'seller' end::public.participant_role
  into v_role from public.conversations c where c.id = p_conversation_id;
  insert into public.conversation_participants (conversation_id, user_id, role)
  values (p_conversation_id, p_user_id, v_role)
  on conflict (conversation_id, user_id) do update set updated_at = now()
  returning * into v_row;
  return v_row;
end
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create function private.user_blocks_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.blocker_id := auth.uid();
  end if;
  return new;
end
$$;

create trigger user_blocks_guard before insert on public.user_blocks
  for each row execute function private.user_blocks_guard();

create function private.messages_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.sender_id := auth.uid();
    new.created_at := now();
    new.deleted_at := null;
    if new.kind = 'system' then
      raise exception 'system_messages_are_server_only' using errcode = '42501';
    end if;
  end if;
  return new;
end
$$;

create function private.messages_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
begin
  select * into v_conversation from public.conversations where id = new.conversation_id;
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

create function private.messages_after_insert()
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
    when 'image' then '📷'
    when 'video' then '🎬'
    when 'voice' then '🎤'
    else '📎'
  end;

  for v_recipient in
    select r.user_id from (
      select v_conversation.buyer_id as user_id where new.sender_id <> v_conversation.buyer_id
      union
      select v_conversation.seller_id
        where v_conversation.company_id is null and new.sender_id = v_conversation.buyer_id
      union
      select m.user_id from public.company_members m
        where v_conversation.company_id is not null
          and new.sender_id = v_conversation.buyer_id
          and m.company_id = v_conversation.company_id
          and m.status = 'active'
          and (m.role = 'owner' or 'view_chats' = any (m.permissions))
    ) r
    where r.user_id is not null
      and not exists (
        select 1 from public.conversation_participants p
        where p.conversation_id = new.conversation_id and p.user_id = r.user_id
          and p.muted_until is not null and p.muted_until > now()
      )
    limit 25
  loop
    perform private.notify(v_recipient, 'chat_message',
      'New message', 'رسالة جديدة', v_preview, v_preview,
      jsonb_build_object('conversation_id', new.conversation_id, 'message_id', new.id),
      'conversation', new.conversation_id,
      'chat:' || new.conversation_id::text || ':' || to_char(new.created_at, 'YYYYMMDDHH24MI'));
  end loop;
  return null;
end
$$;

create trigger messages_10_client_guard before insert on public.messages
  for each row execute function private.messages_client_guard();
create trigger messages_20_validate before insert on public.messages
  for each row execute function private.messages_validate();
create trigger messages_after_insert after insert on public.messages
  for each row execute function private.messages_after_insert();

create function private.message_attachments_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.uploader_id := auth.uid();
  end if;
  return new;
end
$$;

-- Note: inside SECURITY DEFINER functions current_user is the owner, so
-- caller-specific defaults are applied by the invoker guard above and this
-- trigger validates unconditionally.
create function private.message_attachments_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_message public.messages;
begin
  select * into v_message from public.messages where id = new.message_id;
  if not found or v_message.deleted_at is not null then
    raise exception 'message_not_found' using errcode = 'PT404';
  end if;
  new.conversation_id := v_message.conversation_id;
  if v_message.sender_id is distinct from new.uploader_id
     or v_message.created_at < now() - interval '10 minutes' then
    raise exception 'attachment_not_allowed' using errcode = '42501',
      detail = 'Only the sender can attach files, within 10 minutes of sending.';
  end if;
  -- Serialize the per-message attachment count.
  perform 1 from public.messages where id = new.message_id for update;
  if (select count(*) from public.message_attachments a where a.message_id = new.message_id) >= 10 then
    raise exception 'attachment_limit_reached' using errcode = '23514';
  end if;
  if not private.storage_object_exists('chat-attachments', new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  return new;
end
$$;

create trigger message_attachments_10_guard before insert on public.message_attachments
  for each row execute function private.message_attachments_guard();
create trigger message_attachments_20_validate before insert on public.message_attachments
  for each row execute function private.message_attachments_validate();

create trigger conversations_updated_at before update on public.conversations
  for each row execute function private.set_updated_at();
create trigger conversation_participants_updated_at before update on public.conversation_participants
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------------
-- RPCs
-- ---------------------------------------------------------------------------

-- Opens (or returns the existing) conversation between the caller and the
-- seller of a live listing.
create function public.start_conversation(p_listing_id uuid)
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_listing public.listings;
  v_conversation public.conversations;
begin
  perform private.assert_active_user(v_uid);
  select * into v_listing from public.listings l
  where l.id = p_listing_id and l.status in ('active', 'reserved') and l.expires_at > now();
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if v_listing.owner_id = v_uid
     or (v_listing.company_id is not null and private.is_company_member(v_listing.company_id)) then
    raise exception 'cannot_message_own_listing' using errcode = '23514';
  end if;
  if private.is_blocked_between(v_uid, v_listing.owner_id) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;
  if v_listing.company_id is null and not coalesce((
       select s.allow_chat from public.user_contact_settings s where s.user_id = v_listing.owner_id), true) then
    raise exception 'seller_chat_disabled' using errcode = '23514';
  end if;

  select * into v_conversation from public.conversations c
  where c.listing_id = p_listing_id and c.buyer_id = v_uid;
  if found then
    return v_conversation;
  end if;

  perform private.enforce_rate_limit('conversation_start', 30, interval '1 hour');
  insert into public.conversations (listing_id, buyer_id, seller_id, company_id)
  values (p_listing_id, v_uid, v_listing.owner_id, v_listing.company_id)
  on conflict (listing_id, buyer_id) where listing_id is not null and buyer_id is not null
  do update set updated_at = now()
  returning * into v_conversation;

  insert into public.conversation_participants (conversation_id, user_id, role)
  values (v_conversation.id, v_uid, 'buyer')
  on conflict (conversation_id, user_id) do nothing;
  if v_listing.company_id is null then
    insert into public.conversation_participants (conversation_id, user_id, role)
    values (v_conversation.id, v_listing.owner_id, 'seller')
    on conflict (conversation_id, user_id) do nothing;
  end if;
  return v_conversation;
end
$$;

create function private.assert_conversation_access(p_conversation_id uuid)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
begin
  if not exists (
    select 1 from public.conversations c
    where c.id = p_conversation_id
      and (c.buyer_id = v_uid
           or (c.company_id is null and c.seller_id = v_uid)
           or (c.company_id is not null and private.has_company_permission(c.company_id, 'view_chats')))
  ) then
    raise exception 'conversation_not_found' using errcode = 'PT404';
  end if;
  return v_uid;
end
$$;

create function public.mark_conversation_read(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
begin
  perform private.ensure_participant(p_conversation_id, v_uid);
  update public.conversation_participants
  set last_read_at = now(), last_delivered_at = now()
  where conversation_id = p_conversation_id and user_id = v_uid;
end
$$;

create function public.mark_conversation_delivered(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
begin
  perform private.ensure_participant(p_conversation_id, v_uid);
  update public.conversation_participants
  set last_delivered_at = now()
  where conversation_id = p_conversation_id and user_id = v_uid;
end
$$;

-- Other side's receipt watermarks. Read receipts are reciprocal: they are
-- only shown when both the caller and the other user have them enabled.
create function public.get_conversation_receipts(p_conversation_id uuid)
returns table (user_id uuid, last_delivered_at timestamptz, last_read_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
  v_mine boolean;
begin
  select coalesce(s.send_read_receipts, true) into v_mine
  from public.user_privacy_settings s where s.user_id = v_uid;
  return query
    select p.user_id,
           p.last_delivered_at,
           case when coalesce(v_mine, true) and coalesce(s.send_read_receipts, true) then p.last_read_at end
    from public.conversation_participants p
    left join public.user_privacy_settings s on s.user_id = p.user_id
    where p.conversation_id = p_conversation_id and p.user_id <> v_uid;
end
$$;

-- Deletes a message for both parties, within 24 hours of sending.
create function public.delete_message_for_everyone(p_message_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_message public.messages;
  v_attachment record;
begin
  select * into v_message from public.messages
  where id = p_message_id and sender_id = v_uid
  for update;
  if not found then
    raise exception 'message_not_found' using errcode = 'PT404';
  end if;
  if v_message.deleted_at is not null then
    return;
  end if;
  if v_message.created_at < now() - interval '24 hours' then
    raise exception 'delete_window_expired' using errcode = '23514',
      detail = 'Messages can only be deleted for everyone within 24 hours.';
  end if;
  for v_attachment in
    delete from public.message_attachments where message_id = p_message_id returning storage_path
  loop
    perform private.enqueue_storage_cleanup('chat-attachments', v_attachment.storage_path, 'message_deleted');
  end loop;
  update public.messages set deleted_at = now(), body = null where id = p_message_id;
end
$$;

-- Hides the conversation history for the caller only.
create function public.delete_conversation_for_me(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
begin
  perform private.ensure_participant(p_conversation_id, v_uid);
  update public.conversation_participants
  set cleared_at = now()
  where conversation_id = p_conversation_id and user_id = v_uid;
end
$$;

-- p_muted_until: NULL to unmute, 'infinity' to mute indefinitely.
create function public.set_conversation_mute(p_conversation_id uuid, p_muted_until timestamptz)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
begin
  perform private.ensure_participant(p_conversation_id, v_uid);
  update public.conversation_participants
  set muted_until = p_muted_until
  where conversation_id = p_conversation_id and user_id = v_uid;
end
$$;

-- Caller's inbox with unread counts (capped at 99). SECURITY INVOKER.
create function public.list_my_conversations(p_before timestamptz default null, p_limit integer default 30)
returns table (
  conversation_id uuid,
  listing_id uuid,
  buyer_id uuid,
  seller_id uuid,
  company_id uuid,
  last_message_at timestamptz,
  unread_count integer,
  muted_until timestamptz
)
language sql
stable
set search_path = ''
as $$
  select c.id, c.listing_id, c.buyer_id, c.seller_id, c.company_id, c.last_message_at,
         (select count(*)::integer from (
            select 1 from public.messages m
            where m.conversation_id = c.id
              and m.created_at > coalesce(p.last_read_at, '-infinity'::timestamptz)
              and m.sender_id is distinct from auth.uid()
              and m.deleted_at is null
            limit 99) u),
         p.muted_until
  from public.conversations c
  left join public.conversation_participants p
    on p.conversation_id = c.id and p.user_id = auth.uid()
  where c.last_message_at is not null
    and (p.cleared_at is null or c.last_message_at > p.cleared_at)
    and (p_before is null or c.last_message_at < p_before)
  order by c.last_message_at desc
  limit least(greatest(coalesce(p_limit, 30), 1), 100)
$$;

-- Full-text search across the caller's visible messages. SECURITY INVOKER.
create function public.search_messages(
  p_query text,
  p_conversation_id uuid default null,
  p_limit integer default 30
)
returns setof public.messages
language sql
stable
set search_path = ''
as $$
  select m.*
  from public.messages m
  where m.deleted_at is null
    and (p_conversation_id is null or m.conversation_id = p_conversation_id)
    and coalesce(private.normalize_search_text(p_query), '') <> ''
    and m.search_vector @@ to_tsquery('simple'::regconfig, array_to_string(array(
          select quote_literal(w) || ':*'
          from regexp_split_to_table(private.normalize_search_text(p_query), ' ') w
          where w <> '' limit 8), ' & '))
  order by m.created_at desc
  limit least(greatest(coalesce(p_limit, 30), 1), 100)
$$;

-- Presence for users the caller shares a conversation with, honouring
-- privacy settings. Last-seen is reciprocal (hidden if the caller hides
-- their own).
create function public.get_user_presence(p_user_ids uuid[])
returns table (user_id uuid, is_online boolean, last_seen_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_me public.user_privacy_settings;
begin
  if cardinality(p_user_ids) > 100 then
    raise exception 'too_many_users' using errcode = '22023';
  end if;
  select * into v_me from public.user_privacy_settings where user_privacy_settings.user_id = v_uid;
  return query
    select pr.user_id,
           case when s.show_online_status and coalesce(v_me.show_online_status, true) then pr.is_online end,
           case when s.show_last_seen and coalesce(v_me.show_last_seen, true) then pr.last_seen_at end
    from public.user_presence pr
    join public.user_privacy_settings s on s.user_id = pr.user_id
    where pr.user_id = any (p_user_ids)
      and pr.user_id <> v_uid
      and exists (
        select 1 from public.conversations c
        where (c.buyer_id = v_uid and c.seller_id = pr.user_id)
           or (c.seller_id = v_uid and c.buyer_id = pr.user_id)
      );
end
$$;

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.user_blocks enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_participants enable row level security;
alter table public.messages enable row level security;
alter table public.message_attachments enable row level security;

revoke all on public.user_blocks, public.conversations, public.conversation_participants,
  public.messages, public.message_attachments from anon, authenticated;

grant select, delete on public.user_blocks to authenticated;
grant insert (blocked_id) on public.user_blocks to authenticated;
grant select on public.conversations to authenticated;
grant select on public.conversation_participants to authenticated;
grant select on public.messages to authenticated;
grant insert (conversation_id, kind, body, reply_to_id, client_message_id) on public.messages to authenticated;
grant select on public.message_attachments to authenticated;
grant insert (message_id, kind, storage_path, file_name, mime_type, size_bytes, duration_seconds, width, height)
  on public.message_attachments to authenticated;

create policy "users manage own blocks" on public.user_blocks for select
  to authenticated using (blocker_id = (select auth.uid()));
create policy "users block others" on public.user_blocks for insert
  to authenticated with check (blocker_id = (select auth.uid()));
create policy "users unblock" on public.user_blocks for delete
  to authenticated using (blocker_id = (select auth.uid()));

create policy "parties read conversations" on public.conversations for select
  to authenticated using (private.can_read_conversation(id));

create policy "users read own participant state" on public.conversation_participants for select
  to authenticated using (user_id = (select auth.uid()));

create policy "parties read messages" on public.messages for select
  to authenticated using (private.message_visible(conversation_id, created_at));
create policy "parties send messages" on public.messages for insert
  to authenticated
  with check (sender_id = (select auth.uid()) and private.can_send_in_conversation(conversation_id));

create policy "parties read attachments" on public.message_attachments for select
  to authenticated
  using (exists (select 1 from public.messages m where m.id = message_attachments.message_id and m.deleted_at is null));
create policy "senders attach files" on public.message_attachments for insert
  to authenticated with check (private.can_send_in_conversation(conversation_id));
