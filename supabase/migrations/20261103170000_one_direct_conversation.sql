-- One direct conversation per pair of users, and one direct conversation
-- per buyer and company. Listing chats fold into that conversation.
-- Messages, attachments, and storage files stay where they are.
-- Apply this file in the Supabase SQL editor. Do not deploy it from the app.

alter table public.conversations
  add column if not exists merged_into uuid references public.conversations (id) on delete set null;

create index if not exists conversations_merged_into_idx
  on public.conversations (merged_into)
  where merged_into is not null;

-- Drop the pair indexes before folding. They are recreated afterwards so a
-- folded row can remain outside the unique key.
drop index if exists public.conversations_direct_pair_key;
drop index if exists public.conversations_direct_company_key;

create or replace function private.fold_conversation(p_dup uuid, p_keep uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_dup is null or p_keep is null or p_dup = p_keep then
    return;
  end if;

  insert into public.conversation_participants (
    conversation_id, user_id, role, last_delivered_at, last_read_at, muted_until, cleared_at
  )
  select p_keep, p.user_id, p.role, p.last_delivered_at, p.last_read_at, p.muted_until, p.cleared_at
  from public.conversation_participants p
  where p.conversation_id = p_dup
  on conflict (conversation_id, user_id) do update set
    last_delivered_at = case
      when public.conversation_participants.last_delivered_at is null then excluded.last_delivered_at
      when excluded.last_delivered_at is null then public.conversation_participants.last_delivered_at
      else greatest(public.conversation_participants.last_delivered_at, excluded.last_delivered_at)
    end,
    last_read_at = case
      when public.conversation_participants.last_read_at is null then excluded.last_read_at
      when excluded.last_read_at is null then public.conversation_participants.last_read_at
      else greatest(public.conversation_participants.last_read_at, excluded.last_read_at)
    end,
    muted_until = case
      when public.conversation_participants.muted_until is null then excluded.muted_until
      when excluded.muted_until is null then public.conversation_participants.muted_until
      else greatest(public.conversation_participants.muted_until, excluded.muted_until)
    end;

  update public.messages
  set conversation_id = p_keep
  where conversation_id = p_dup;

  update public.notifications
  set entity_id = p_keep,
      data = case
        when data ? 'conversation_id' then jsonb_set(data, '{conversation_id}', to_jsonb(p_keep))
        else data
      end
  where entity_type = 'conversation' and entity_id = p_dup;

  update public.reports set conversation_id = p_keep where conversation_id = p_dup;
  update public.reviews set conversation_id = p_keep where conversation_id = p_dup;

  update public.conversations
  set merged_into = p_keep, last_message_id = null, last_message_at = null
  where id = p_dup;
end
$$;

create or replace function private.refresh_conversation_head(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_message_id uuid;
  v_at timestamptz;
begin
  select m.id, m.created_at into v_message_id, v_at
  from public.messages m
  where m.conversation_id = p_id
  order by m.created_at desc, m.id desc
  limit 1;
  update public.conversations
  set last_message_id = v_message_id, last_message_at = v_at
  where id = p_id;
end
$$;

create or replace function private.merge_duplicate_direct_conversations()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pair record;
  v_keep uuid;
  v_dup uuid;
begin
  for v_pair in
    select least(c.buyer_id, c.seller_id) as lo, greatest(c.buyer_id, c.seller_id) as hi
    from public.conversations c
    where c.company_id is null
      and c.buyer_id is not null
      and c.seller_id is not null
      and c.merged_into is null
    group by 1, 2
    having count(*) > 1 or bool_or(c.listing_id is not null)
  loop
    select c.id into v_keep
    from public.conversations c
    where c.company_id is null
      and c.merged_into is null
      and least(c.buyer_id, c.seller_id) = v_pair.lo
      and greatest(c.buyer_id, c.seller_id) = v_pair.hi
    order by (c.listing_id is null) desc, c.created_at, c.id
    limit 1;

    update public.conversations
    set listing_id = null
    where id = v_keep and listing_id is not null;

    for v_dup in
      select c.id
      from public.conversations c
      where c.id <> v_keep
        and c.merged_into is null
        and c.company_id is null
        and least(c.buyer_id, c.seller_id) = v_pair.lo
        and greatest(c.buyer_id, c.seller_id) = v_pair.hi
    loop
      perform private.fold_conversation(v_dup, v_keep);
    end loop;
    perform private.refresh_conversation_head(v_keep);
  end loop;

  for v_pair in
    select c.buyer_id, c.company_id
    from public.conversations c
    where c.company_id is not null
      and c.buyer_id is not null
      and c.merged_into is null
    group by c.buyer_id, c.company_id
    having count(*) > 1 or bool_or(c.listing_id is not null)
  loop
    select c.id into v_keep
    from public.conversations c
    where c.buyer_id = v_pair.buyer_id
      and c.company_id = v_pair.company_id
      and c.merged_into is null
    order by (c.listing_id is null) desc, c.created_at, c.id
    limit 1;

    update public.conversations
    set listing_id = null
    where id = v_keep and listing_id is not null;

    for v_dup in
      select c.id
      from public.conversations c
      where c.id <> v_keep
        and c.merged_into is null
        and c.buyer_id = v_pair.buyer_id
        and c.company_id = v_pair.company_id
    loop
      perform private.fold_conversation(v_dup, v_keep);
    end loop;
    perform private.refresh_conversation_head(v_keep);
  end loop;
end
$$;

revoke all on function private.fold_conversation(uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function private.refresh_conversation_head(uuid) from public, anon, authenticated, service_role;
revoke all on function private.merge_duplicate_direct_conversations() from public, anon, authenticated, service_role;

select private.merge_duplicate_direct_conversations();

create unique index conversations_direct_pair_key
  on public.conversations (least(buyer_id, seller_id), greatest(buyer_id, seller_id))
  where listing_id is null
    and company_id is null
    and buyer_id is not null
    and seller_id is not null
    and merged_into is null;

create unique index conversations_direct_company_key
  on public.conversations (buyer_id, company_id)
  where listing_id is null
    and company_id is not null
    and buyer_id is not null
    and merged_into is null;

create or replace function public.list_my_conversations(
  p_before timestamptz default null,
  p_limit integer default 30
)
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
  where c.merged_into is null
    and c.last_message_at is not null
    and (p.cleared_at is null or c.last_message_at > p.cleared_at)
    and (p_before is null or c.last_message_at < p_before)
  order by c.last_message_at desc
  limit least(greatest(coalesce(p_limit, 30), 1), 100)
$$;

create or replace function public.start_direct_conversation(
  p_user_id uuid default null,
  p_company_id uuid default null
)
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_owner uuid;
  v_conversation public.conversations;
begin
  perform private.assert_active_user(v_uid);
  if num_nonnulls(p_user_id, p_company_id) <> 1 then
    raise exception 'chat_target_required' using errcode = '23514';
  end if;

  if p_user_id is not null then
    if p_user_id = v_uid then
      raise exception 'cannot_message_self' using errcode = '23514';
    end if;
    if not private.is_active_user(p_user_id) then
      raise exception 'user_not_available' using errcode = '23514';
    end if;
    if private.is_blocked_between(v_uid, p_user_id) then
      raise exception 'user_blocked' using errcode = '42501';
    end if;
    if not coalesce((
      select s.allow_chat from public.user_contact_settings s where s.user_id = p_user_id
    ), true) then
      raise exception 'seller_chat_disabled' using errcode = '23514';
    end if;

    -- Serializes the two people opening the same pair at the same time.
    perform pg_advisory_xact_lock(
      hashtext('foursale-direct-user'),
      hashtext(least(v_uid::text, p_user_id::text) || greatest(v_uid::text, p_user_id::text))
    );

    select * into v_conversation from public.conversations c
    where c.listing_id is null
      and c.company_id is null
      and c.merged_into is null
      and ((c.buyer_id = v_uid and c.seller_id = p_user_id)
        or (c.buyer_id = p_user_id and c.seller_id = v_uid))
    order by c.created_at, c.id
    limit 1;
    if not found then
      perform private.enforce_rate_limit('conversation_start', 30, interval '1 hour');
      begin
        insert into public.conversations (buyer_id, seller_id)
        values (v_uid, p_user_id)
        returning * into v_conversation;
      exception when unique_violation then
        select * into v_conversation from public.conversations c
        where c.listing_id is null
          and c.company_id is null
          and c.merged_into is null
          and ((c.buyer_id = v_uid and c.seller_id = p_user_id)
            or (c.buyer_id = p_user_id and c.seller_id = v_uid))
        order by c.created_at, c.id
        limit 1;
        if not found then
          raise;
        end if;
      end;
    end if;

    perform private.ensure_participant(v_conversation.id, v_uid);
    perform private.ensure_participant(v_conversation.id, p_user_id);
    return v_conversation;
  end if;

  select c.owner_id into v_owner
  from public.companies c
  where c.id = p_company_id and c.status = 'approved';
  if v_owner is null then
    raise exception 'company_not_available' using errcode = '23514';
  end if;
  if v_owner = v_uid or private.is_company_member(p_company_id) then
    raise exception 'cannot_message_self' using errcode = '23514';
  end if;
  if private.is_blocked_between(v_uid, v_owner) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(
    hashtext('foursale-direct-company'),
    hashtext(v_uid::text || p_company_id::text)
  );

  select * into v_conversation from public.conversations c
  where c.listing_id is null
    and c.company_id = p_company_id
    and c.buyer_id = v_uid
    and c.merged_into is null
  order by c.created_at, c.id
  limit 1;
  if not found then
    perform private.enforce_rate_limit('conversation_start', 30, interval '1 hour');
    begin
      insert into public.conversations (buyer_id, seller_id, company_id)
      values (v_uid, v_owner, p_company_id)
      returning * into v_conversation;
    exception when unique_violation then
      select * into v_conversation from public.conversations c
      where c.listing_id is null
        and c.company_id = p_company_id
        and c.buyer_id = v_uid
        and c.merged_into is null
      order by c.created_at, c.id
      limit 1;
      if not found then
        raise;
      end if;
    end;
  end if;

  -- Only the buyer is recorded up front. Owner and staff are not copied in.
  -- Read is view_chats and send is reply_chats, checked live. A member gets
  -- a participant row only when that member opens or replies.
  perform private.ensure_participant(v_conversation.id, v_uid);
  return v_conversation;
end
$$;

create or replace function public.start_conversation(p_listing_id uuid)
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_listing public.listings;
begin
  perform private.assert_active_user(v_uid);
  select * into v_listing from public.listings l
  where l.id = p_listing_id
    and l.status in ('active', 'reserved')
    and l.expires_at > now();
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if v_listing.owner_id = v_uid
     or (v_listing.company_id is not null and private.is_company_member(v_listing.company_id)) then
    raise exception 'cannot_message_own_listing' using errcode = '23514';
  end if;

  if v_listing.company_id is null then
    return public.start_direct_conversation(v_listing.owner_id, null);
  end if;
  return public.start_direct_conversation(null, v_listing.company_id);
end
$$;
