-- forsale · follows notify the person who was followed, and two users
-- can open one direct conversation without a listing or a follow.
-- Apply this file in the Supabase SQL editor. Do not deploy it from the app.

create or replace function private.follows_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.followed_user_id is not null and not private.is_active_user(new.followed_user_id) then
    raise exception 'user_not_available' using errcode = '23514';
  end if;
  if new.followed_company_id is not null and not exists (
    select 1 from public.companies c where c.id = new.followed_company_id and c.status = 'approved'
  ) then
    raise exception 'company_not_available' using errcode = '23514';
  end if;
  if new.followed_company_id is not null and exists (
    select 1 from public.companies c
    where c.id = new.followed_company_id and c.owner_id = new.follower_id
  ) then
    raise exception 'cannot_follow_self' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('follow', 100, interval '1 hour');
  if (select count(*) from public.follows f where f.follower_id = new.follower_id) >= 1000 then
    raise exception 'follow_limit_reached' using errcode = '23514';
  end if;
  return new;
end
$$;

create or replace function private.follows_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.follows := case when tg_op = 'INSERT' then new else old end;
  v_delta integer := case when tg_op = 'INSERT' then 1 else -1 end;
  v_recipient uuid;
  v_name text;
  v_body_en text;
  v_body_ar text;
begin
  if v_row.followed_user_id is not null then
    update public.profiles set follower_count = greatest(0, follower_count + v_delta)
    where id = v_row.followed_user_id;
    v_recipient := v_row.followed_user_id;
  else
    update public.companies set follower_count = greatest(0, follower_count + v_delta)
    where id = v_row.followed_company_id;
    select c.owner_id into v_recipient from public.companies c where c.id = v_row.followed_company_id;
  end if;

  if tg_op <> 'INSERT' or v_recipient is null or v_recipient = v_row.follower_id then
    return null;
  end if;

  select p.display_name into v_name from public.profiles p where p.id = v_row.follower_id;
  v_name := coalesce(nullif(btrim(v_name), ''), 'Someone');
  if v_row.followed_company_id is not null then
    v_body_en := v_name || ' started following your company.';
    v_body_ar := v_name || ' بدأ بمتابعة شركتك.';
  else
    v_body_en := v_name || ' started following you.';
    v_body_ar := v_name || ' بدأ بمتابعتك.';
  end if;

  perform private.notify(
    v_recipient,
    'system',
    'New follower',
    'متابع جديد',
    v_body_en,
    v_body_ar,
    jsonb_build_object('follower_id', v_row.follower_id),
    'profile',
    v_row.follower_id,
    'follow:' || v_row.id::text
  );
  return null;
end
$$;

create unique index if not exists conversations_direct_pair_key
  on public.conversations (least(buyer_id, seller_id), greatest(buyer_id, seller_id))
  where listing_id is null
    and company_id is null
    and buyer_id is not null
    and seller_id is not null;

create unique index if not exists conversations_direct_company_key
  on public.conversations (buyer_id, company_id)
  where listing_id is null
    and company_id is not null
    and buyer_id is not null;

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

    select * into v_conversation from public.conversations c
    where c.listing_id is null
      and c.company_id is null
      and ((c.buyer_id = v_uid and c.seller_id = p_user_id)
        or (c.buyer_id = p_user_id and c.seller_id = v_uid))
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
          and ((c.buyer_id = v_uid and c.seller_id = p_user_id)
            or (c.buyer_id = p_user_id and c.seller_id = v_uid))
        limit 1;
        if not found then
          raise;
        end if;
      end;
    end if;

    -- Either person may open the same pair. Roles follow buyer_id / seller_id
    -- and are not swapped when the other person calls this again.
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

  select * into v_conversation from public.conversations c
  where c.listing_id is null and c.company_id = p_company_id and c.buyer_id = v_uid
  limit 1;
  if not found then
    perform private.enforce_rate_limit('conversation_start', 30, interval '1 hour');
    begin
      insert into public.conversations (buyer_id, seller_id, company_id)
      values (v_uid, v_owner, p_company_id)
      returning * into v_conversation;
    exception when unique_violation then
      select * into v_conversation from public.conversations c
      where c.listing_id is null and c.company_id = p_company_id and c.buyer_id = v_uid
      limit 1;
      if not found then
        raise;
      end if;
    end;
  end if;

  -- Same rule as public.start_conversation for a company listing. Only the
  -- buyer is recorded up front. The owner and staff are not copied into
  -- conversation_participants: read access is view_chats and send access is
  -- reply_chats, checked live by the existing RLS helpers. A member gets a
  -- participant row only when that member opens or replies
  -- (private.ensure_participant), so removing the member drops access
  -- immediately. A participant row is not itself permission to read or send.
  perform private.ensure_participant(v_conversation.id, v_uid);
  return v_conversation;
end
$$;

revoke all on function public.start_direct_conversation(uuid, uuid) from public, anon, authenticated;
grant execute on function public.start_direct_conversation(uuid, uuid) to authenticated, service_role;
