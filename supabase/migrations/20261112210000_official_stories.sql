-- Local only. Not deployed.
-- Official ALSOOR stories. Administrators publish them for the designated
-- support account. Ordinary users can view and like active stories. Expired
-- and deleted stories stay stored for audit and are absent from public reads.
-- There is no posts table, posts feed, or post notification.

create table private.official_follower_stats (
  subject_id uuid primary key,
  follower_count integer not null default 0 check (follower_count >= 0)
);

revoke all on private.official_follower_stats from public, anon, authenticated;

create function private.official_account_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select a.user_id
  from private.admin_users a
  join public.profiles p on p.id = a.user_id
  join auth.users u on u.id = a.user_id
  where a.support_recipient
    and p.status = 'active'
    and p.is_verified
    and (p.suspended_until is null or p.suspended_until <= now())
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
  order by a.created_at
  limit 1
$$;

revoke all on function private.official_account_id() from public, anon, authenticated;

create function public.official_account_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select private.official_account_id()
$$;

create function public.is_official_account(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_user_id is not null and p_user_id = private.official_account_id()
$$;

revoke all on function public.official_account_id() from public;
revoke all on function public.is_official_account(uuid) from public;
grant execute on function public.official_account_id() to anon, authenticated;
grant execute on function public.is_official_account(uuid) to anon, authenticated;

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
  v_official uuid := private.official_account_id();
  v_private boolean := false;
begin
  if v_row.followed_user_id is not null then
    v_private := v_official is not null and v_row.followed_user_id = v_official;
    if v_private then
      insert into private.official_follower_stats (subject_id, follower_count)
      values (v_row.followed_user_id, greatest(0, v_delta))
      on conflict (subject_id) do update
        set follower_count = greatest(0, private.official_follower_stats.follower_count + v_delta);
      update public.profiles set follower_count = 0
      where id = v_row.followed_user_id;
    else
      update public.profiles set follower_count = greatest(0, follower_count + v_delta)
      where id = v_row.followed_user_id;
    end if;
    v_recipient := v_row.followed_user_id;
  else
    select c.owner_id = v_official and v_official is not null
      into v_private
    from public.companies c
    where c.id = v_row.followed_company_id;
    v_private := coalesce(v_private, false);
    if v_private then
      insert into private.official_follower_stats (subject_id, follower_count)
      values (v_row.followed_company_id, greatest(0, v_delta))
      on conflict (subject_id) do update
        set follower_count = greatest(0, private.official_follower_stats.follower_count + v_delta);
      update public.companies set follower_count = 0
      where id = v_row.followed_company_id;
    else
      update public.companies set follower_count = greatest(0, follower_count + v_delta)
      where id = v_row.followed_company_id;
    end if;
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

revoke all on function private.follows_after_write() from public, anon, authenticated;

insert into private.official_follower_stats (subject_id, follower_count)
select p.id, p.follower_count
from public.profiles p
where p.id = private.official_account_id()
on conflict (subject_id) do update
  set follower_count = excluded.follower_count;

update public.profiles
set follower_count = 0
where id = private.official_account_id();

insert into private.official_follower_stats (subject_id, follower_count)
select c.id, c.follower_count
from public.companies c
where c.owner_id = private.official_account_id()
on conflict (subject_id) do update
  set follower_count = excluded.follower_count;

update public.companies
set follower_count = 0
where owner_id = private.official_account_id();

create function public.official_follower_count(p_subject uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if p_subject is null then
    return null;
  end if;
  if p_subject is distinct from private.official_account_id()
     and not exists (
       select 1 from public.companies c
       where c.id = p_subject and c.owner_id = private.official_account_id()
     ) then
    return null;
  end if;
  return coalesce(
    (select follower_count from private.official_follower_stats where subject_id = p_subject),
    0
  );
end
$$;

revoke all on function public.official_follower_count(uuid) from public, anon;
grant execute on function public.official_follower_count(uuid) to authenticated;

create table public.official_stories (
  id uuid primary key default gen_random_uuid(),
  official_user_id uuid not null references public.profiles (id),
  created_by uuid not null references public.profiles (id),
  kind text not null check (kind in ('text', 'image', 'video')),
  body text check (body is null or char_length(body) <= 500),
  media_path text,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  deleted_at timestamptz,
  check (
    (kind = 'text' and media_path is null and body is not null and char_length(btrim(body)) > 0)
    or (
      kind in ('image', 'video')
      and media_path ~ '^stories/[A-Za-z0-9._-]+$'
    )
  ),
  check (expires_at > created_at)
);

create index official_stories_created_idx
  on public.official_stories (created_at)
  where deleted_at is null;

create table public.official_story_views (
  story_id uuid not null references public.official_stories (id) on delete cascade,
  viewer_id uuid not null references public.profiles (id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (story_id, viewer_id)
);

create table public.official_story_likes (
  story_id uuid not null references public.official_stories (id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (story_id, user_id)
);

alter table public.official_stories enable row level security;
alter table public.official_story_views enable row level security;
alter table public.official_story_likes enable row level security;

revoke all on public.official_stories, public.official_story_views, public.official_story_likes
  from anon, authenticated;

grant select on public.official_stories to anon, authenticated;
grant select on public.official_story_views to authenticated;
grant select, insert, delete on public.official_story_likes to authenticated;

create policy official_stories_active_read on public.official_stories
  for select to anon, authenticated
  using (deleted_at is null and expires_at > now());

create policy official_story_views_own_read on public.official_story_views
  for select to authenticated
  using (viewer_id = (select auth.uid()));

create policy official_story_likes_own_read on public.official_story_likes
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy official_story_likes_own_insert on public.official_story_likes
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.official_stories s
      where s.id = story_id
        and s.deleted_at is null
        and s.expires_at > now()
    )
  );

create policy official_story_likes_own_delete on public.official_story_likes
  for delete to authenticated
  using (user_id = (select auth.uid()));

create function public.publish_official_story(
  p_kind text,
  p_body text,
  p_media_path text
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

  insert into public.official_stories (
    official_user_id, created_by, kind, body, media_path, expires_at
  ) values (
    v_official, auth.uid(), p_kind, v_body, v_path, now() + interval '24 hours'
  )
  returning id into v_id;

  for v_follower in
    select distinct f.follower_id
    from public.follows f
    left join public.companies c on c.id = f.followed_company_id
    where f.follower_id is distinct from auth.uid()
      and (
        f.followed_user_id = v_official
        or c.owner_id = v_official
      )
  loop
    begin
      perform private.notify(
        v_follower,
        'system',
        'ALSOOR published a story',
        'السور نشر قصة',
        'A new story is available for 24 hours.',
        'قصة جديدة متاحة لمدة ٢٤ ساعة.',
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

create function public.delete_official_story(p_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  update public.official_stories
  set deleted_at = now()
  where id = p_story_id
    and deleted_at is null;
  if not found then
    raise exception 'story_not_found' using errcode = 'P0002';
  end if;
  perform private.log_admin_action(
    'delete_official_story',
    'official_story',
    p_story_id,
    '{}'::jsonb
  );
end
$$;

create function public.record_official_story_view(p_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    return;
  end if;
  insert into public.official_story_views (story_id, viewer_id)
  select p_story_id, auth.uid()
  where exists (
    select 1 from public.official_stories s
    where s.id = p_story_id
      and s.deleted_at is null
      and s.expires_at > now()
  )
  on conflict (story_id, viewer_id) do nothing;
end
$$;

create function public.official_story_viewer_count(p_story_id uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return (
    select count(*)::integer
    from public.official_story_views
    where story_id = p_story_id
  );
end
$$;

revoke all on function public.publish_official_story(text, text, text) from public, anon;
revoke all on function public.delete_official_story(uuid) from public, anon;
revoke all on function public.record_official_story_view(uuid) from public, anon;
revoke all on function public.official_story_viewer_count(uuid) from public, anon;
grant execute on function public.publish_official_story(text, text, text) to authenticated;
grant execute on function public.delete_official_story(uuid) to authenticated;
grant execute on function public.record_official_story_view(uuid) to authenticated;
grant execute on function public.official_story_viewer_count(uuid) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'official-stories',
  'official-stories',
  false,
  52428800,
  array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/quicktime']
)
on conflict (id) do nothing;

create policy "4sale official stories read" on storage.objects
  for select to anon, authenticated
  using (
    bucket_id = 'official-stories'
    and (
      (select private.is_admin())
      or exists (
        select 1 from public.official_stories s
        where s.media_path = name
          and s.deleted_at is null
          and s.expires_at > now()
      )
    )
  );

create policy "4sale official stories insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'official-stories'
    and (select private.is_admin())
    and private.path_segment(name, 1) = 'stories'
  );

create policy "4sale official stories delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'official-stories'
    and (select private.is_admin())
  );
