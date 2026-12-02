-- A soft-deleted story no longer matches official_stories_active_read, so a
-- Realtime subscription on official_stories misses the removal. One public
-- version row moves on every insert, update, and delete. Home refetches the
-- active list when it moves. Expiry still depends on that refetch: the read
-- policy hides a story once expires_at has passed, and the client refetches
-- when the soonest active story is due.

do $$
begin
  if to_regclass('public.story_changes') is null then
    create table public.story_changes (
      id smallint primary key default 1 check (id = 1),
      changed_at timestamptz not null default now()
    );
    insert into public.story_changes (id) values (1);
  end if;
end
$$;

alter table public.story_changes enable row level security;

revoke all on public.story_changes from public, anon, authenticated;
grant select on public.story_changes to anon, authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public'
      and tablename = 'story_changes'
      and policyname = 'story changes are public'
  ) then
    create policy "story changes are public"
      on public.story_changes
      for select
      to anon, authenticated
      using (true);
  end if;
end
$$;

create or replace function private.touch_story_changes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.story_changes
  set changed_at = now()
  where id = 1;
  return null;
end
$$;

revoke all on function private.touch_story_changes() from public, anon, authenticated;

drop trigger if exists official_stories_touch_changes on public.official_stories;
create trigger official_stories_touch_changes
after insert or update or delete on public.official_stories
for each statement
execute function private.touch_story_changes();

do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping Realtime setup.';
    return;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'story_changes'
  ) then
    alter publication supabase_realtime add table public.story_changes;
  end if;
end
$$;
