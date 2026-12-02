-- Not applied to production from this change.
-- A published official story notifies every active user except the publisher,
-- once, through the existing notifications outbox and push worker.
-- Drafts do not exist on this path, and edits do not call it again.
-- The live-support welcome, when stored at all, is a system message so the
-- chat trigger does not send a push for it.

create or replace function public.publish_official_story(
  p_kind text,
  p_body text,
  p_media_path text,
  p_duration_ms integer default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_official uuid;
  v_id uuid;
  v_body text := nullif(btrim(p_body), '');
  v_path text := nullif(btrim(p_media_path), '');
begin
  perform private.assert_admin();
  perform private.enforce_rate_limit('official_story', 60, interval '1 hour');
  v_official := private.official_account_id();
  if v_official is null then
    raise exception 'official_account_missing' using errcode = 'P0002';
  end if;
  if p_kind = 'text' then
    if v_body is null or char_length(v_body) > 500 then
      raise exception 'invalid_story' using errcode = '23514';
    end if;
    v_path := null;
  elsif p_kind in ('image', 'video') then
    if v_path is null or v_path !~ '^stories/[A-Za-z0-9._-]+$' then
      raise exception 'invalid_story_media' using errcode = '23514';
    end if;
    if v_body is not null and char_length(v_body) > 500 then
      raise exception 'invalid_story' using errcode = '23514';
    end if;
  else
    raise exception 'invalid_story' using errcode = '23514';
  end if;
  if p_kind = 'video'
    and (p_duration_ms is null or p_duration_ms < 1 or p_duration_ms > 60000) then
    raise exception 'story_video_too_long' using errcode = '23514';
  end if;

  insert into public.official_stories (
    official_user_id, created_by, kind, body, media_path, expires_at
  ) values (
    v_official, auth.uid(), p_kind, v_body, v_path, now() + interval '24 hours'
  )
  returning id into v_id;

  insert into public.notifications (
    user_id, type, title_en, title_ar, body_en, body_ar, data,
    entity_type, entity_id, dedupe_key, push_status
  )
  select
    p.id,
    'system',
    left('New story on ALSOOR', 200),
    left('قصة جديدة في السور', 200),
    left('Don''t miss our new story! Open ALSOOR and watch it now.', 1000),
    left('لا تفوّت مشاهدة قصتنا الجديدة! افتح تطبيق السور وشاهدها الآن.', 1000),
    jsonb_build_object('story_id', v_id),
    'official_story',
    v_id,
    'official_story:' || v_id::text || ':' || p.id::text,
    case
      when coalesce(np.push_enabled, true) then 'pending'
      else 'skipped'
    end::public.push_status
  from public.profiles p
  left join public.notification_preferences np
    on np.user_id = p.id
   and np.notification_type = 'system'
  where p.status = 'active'
    and p.id is distinct from auth.uid()
    and (
      coalesce(np.in_app_enabled, true)
      or coalesce(np.push_enabled, true)
    )
  on conflict (user_id, dedupe_key) where dedupe_key is not null do nothing;

  perform private.log_admin_action(
    'publish_official_story',
    'official_story',
    v_id,
    jsonb_build_object('kind', p_kind)
  );
  return v_id;
end
$$;

revoke all on function public.publish_official_story(text, text, text, integer) from public, anon;
grant execute on function public.publish_official_story(text, text, text, integer) to authenticated;

create or replace function public.ensure_support_welcome(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_support uuid;
  v_conversation public.conversations;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  select * into v_conversation
  from public.conversations
  where id = p_conversation_id;
  if not found then
    raise exception 'conversation_not_found' using errcode = 'PT404';
  end if;
  if v_uid is distinct from v_conversation.buyer_id
     and v_uid is distinct from v_conversation.seller_id then
    raise exception 'conversation_forbidden' using errcode = '42501';
  end if;
  select a.user_id into v_support
  from private.admin_users a
  where a.support_recipient
  limit 1;
  if v_support is null
     or v_conversation.listing_id is not null
     or (v_support is distinct from v_conversation.buyer_id
         and v_support is distinct from v_conversation.seller_id) then
    return;
  end if;
  if exists (
    select 1
    from public.messages m
    where m.conversation_id = p_conversation_id
      and m.deleted_at is null
      and (
        m.body = 'مرحبا ، شلون اقدر اساعدك ؟'
        or m.kind = 'system'
      )
  ) then
    return;
  end if;
  -- system kind is skipped by messages_after_insert, so this row cannot push.
  insert into public.messages (conversation_id, sender_id, kind, body)
  values (
    p_conversation_id,
    null,
    'system',
    'مرحبا ، شلون اقدر اساعدك ؟'
  );
end
$$;

revoke all on function public.ensure_support_welcome(uuid) from public, anon;
grant execute on function public.ensure_support_welcome(uuid) to authenticated;
