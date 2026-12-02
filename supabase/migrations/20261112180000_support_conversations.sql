-- Direct support and administrator-started conversations. Not deployed.
-- Resolves the official support account from private.admin_users.support_recipient.
-- Does not create accounts, change profiles, or grant access to other conversations.

create or replace function public.administrator_ids()
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select a.user_id
  from private.admin_users a
  join public.profiles p on p.id = a.user_id
  join auth.users u on u.id = a.user_id
  where p.is_verified
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
$$;

revoke all on function public.administrator_ids() from public;
grant execute on function public.administrator_ids() to anon, authenticated;

create or replace function private.open_direct_user_conversation(
  p_user_id uuid,
  p_ignore_chat_preference boolean
)
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_conversation public.conversations;
begin
  perform private.assert_active_user(v_uid);
  if p_user_id is null or p_user_id = v_uid then
    raise exception 'cannot_message_self' using errcode = '23514';
  end if;
  if not private.is_active_user(p_user_id) then
    raise exception 'user_not_available' using errcode = '23514';
  end if;
  if private.is_blocked_between(v_uid, p_user_id) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;
  if not p_ignore_chat_preference and not coalesce((
    select s.allow_chat from public.user_contact_settings s where s.user_id = p_user_id
  ), true) then
    raise exception 'seller_chat_disabled' using errcode = '23514';
  end if;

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
end
$$;

revoke all on function private.open_direct_user_conversation(uuid, boolean)
  from public, anon, authenticated;

create or replace function public.admin_start_direct_conversation(p_user_id uuid)
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
begin
  perform private.assert_admin();
  v_conversation := private.open_direct_user_conversation(p_user_id, true);
  perform private.log_admin_action(
    'admin_start_conversation',
    'conversation',
    v_conversation.id,
    jsonb_build_object('target_user_id', p_user_id)
  );
  return v_conversation;
end
$$;

revoke all on function public.admin_start_direct_conversation(uuid) from public;
grant execute on function public.admin_start_direct_conversation(uuid) to authenticated;

create or replace function public.start_support_conversation()
returns public.conversations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_support uuid;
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
  return private.open_direct_user_conversation(v_support, true);
end
$$;

revoke all on function public.start_support_conversation() from public;
grant execute on function public.start_support_conversation() to authenticated;
