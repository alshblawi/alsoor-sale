-- Not applied to production from this change.
-- Replaces official-story publish notifications with the ALSOOR story copy.
-- Followers only. The publisher is excluded. One row per story and recipient.
-- Delivery still uses the existing private.notify outbox and push worker.
-- A follower who turned off the "system" notification type is not notified.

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
  v_name text;
  v_body text := nullif(btrim(p_body), '');
  v_path text := nullif(btrim(p_media_path), '');
  v_follower uuid;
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

  select coalesce(nullif(btrim(display_name), ''), nullif(btrim(username), ''), 'ALSOOR')
    into v_name
  from public.profiles
  where id = v_official;

  for v_follower in
    select distinct f.follower_id
    from public.follows f
    left join public.companies c on c.id = f.followed_company_id
    where f.follower_id is distinct from auth.uid()
      and f.follower_id is distinct from v_official
      and (
        f.followed_user_id = v_official
        or c.owner_id = v_official
      )
  loop
    begin
      perform private.notify(
        v_follower,
        'system',
        'New Story on ALSOOR',
        'قصة جديدة على السور',
        v_name || ' published a new story. Watch it now!',
        'نشر ' || v_name || ' قصة جديدة. شاهدها الآن!',
        jsonb_build_object('story_id', v_id),
        'official_story',
        v_id,
        'official_story:' || v_id::text || ':' || v_follower::text
      );
    exception
      when unique_violation then
        null;
    end;
  end loop;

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
