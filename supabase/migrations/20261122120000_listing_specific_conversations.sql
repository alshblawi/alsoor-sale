-- A chat opened from a listing stays attached to that listing.
-- The same buyer and seller get a separate thread for each listing.
-- Opening the same listing again returns the existing thread.
-- Direct chats that are not tied to a listing stay as they are.
-- Existing messages are not moved or deleted.
-- Folded duplicate rows stay folded. They no longer block a new listing thread.

drop index if exists public.conversations_listing_buyer_key;
create unique index conversations_listing_buyer_key
  on public.conversations (listing_id, buyer_id)
  where listing_id is not null
    and buyer_id is not null
    and merged_into is null;

create or replace function public.start_conversation(p_listing_id uuid)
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

  select * into v_conversation
  from public.conversations c
  where c.listing_id = p_listing_id
    and c.buyer_id = v_uid
    and c.merged_into is null
  order by c.created_at, c.id
  limit 1;

  if found then
    perform private.ensure_participant(v_conversation.id, v_uid);
    if v_conversation.company_id is null and v_conversation.seller_id is not null then
      perform private.ensure_participant(v_conversation.id, v_conversation.seller_id);
    end if;
    return v_conversation;
  end if;

  select * into v_listing
  from public.listings l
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
  if private.is_blocked_between(v_uid, v_listing.owner_id) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;
  if v_listing.company_id is null and not coalesce((
       select s.allow_chat from public.user_contact_settings s where s.user_id = v_listing.owner_id
     ), true) then
    raise exception 'seller_chat_disabled' using errcode = '23514';
  end if;

  perform pg_advisory_xact_lock(
    hashtext('foursale-listing-chat'),
    hashtext(v_uid::text || p_listing_id::text)
  );

  select * into v_conversation
  from public.conversations c
  where c.listing_id = p_listing_id
    and c.buyer_id = v_uid
    and c.merged_into is null
  order by c.created_at, c.id
  limit 1;
  if found then
    perform private.ensure_participant(v_conversation.id, v_uid);
    if v_conversation.company_id is null and v_conversation.seller_id is not null then
      perform private.ensure_participant(v_conversation.id, v_conversation.seller_id);
    end if;
    return v_conversation;
  end if;

  perform private.enforce_rate_limit('conversation_start', 30, interval '1 hour');
  begin
    insert into public.conversations (listing_id, buyer_id, seller_id, company_id)
    values (p_listing_id, v_uid, v_listing.owner_id, v_listing.company_id)
    returning * into v_conversation;
  exception when unique_violation then
    select * into v_conversation
    from public.conversations c
    where c.listing_id = p_listing_id
      and c.buyer_id = v_uid
      and c.merged_into is null
    order by c.created_at, c.id
    limit 1;
    if not found then
      raise;
    end if;
  end;

  perform private.ensure_participant(v_conversation.id, v_uid);
  if v_listing.company_id is null then
    perform private.ensure_participant(v_conversation.id, v_listing.owner_id);
  end if;
  return v_conversation;
end
$$;
