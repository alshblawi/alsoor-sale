-- The official administrator account is the support recipient, so every direct
-- conversation they join was treated as permanent live support. Ordinary
-- participants still cannot hide that history. The administrator who is a
-- participant can hide it from their own inbox only. The other person's
-- messages, permissions, and conversation row stay.

create or replace function public.delete_conversation_for_me(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
  v_support boolean;
begin
  perform private.ensure_participant(p_conversation_id, v_uid);
  select exists (
    select 1
    from public.conversations c
    where c.id = p_conversation_id
      and c.listing_id is null
      and c.company_id is null
      and (
        c.buyer_id in (select a.user_id from private.admin_users a where a.support_recipient)
        or c.seller_id in (select a.user_id from private.admin_users a where a.support_recipient)
      )
  ) into v_support;
  if v_support and not private.is_admin() then
    raise exception 'support_conversation_permanent' using errcode = '42501';
  end if;
  update public.conversation_participants
  set cleared_at = now()
  where conversation_id = p_conversation_id and user_id = v_uid;
end
$$;
