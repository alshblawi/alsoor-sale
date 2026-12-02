-- Live home banners.
--
-- Guests can read only active banners, so a Realtime subscription on
-- public.banners would miss a disable: the updated row no longer passes
-- the select policy. One public version row changes on every banner
-- insert, update, and delete. Home refetches get_banners when it moves.
-- Website links may be http or https.

do $$
declare
  r record;
begin
  for r in
    select con.conname
    from pg_constraint con
    where con.conrelid = 'public.banners'::regclass
      and con.contype = 'c'
      and pg_get_constraintdef(con.oid) like '%https://%'
  loop
    execute format('alter table public.banners drop constraint %I', r.conname);
  end loop;
end
$$;

alter table public.banners
  add constraint banners_url_http_or_https
  check (link_type <> 'url' or link_value ~ '^https?://[^\s]+$');

create table public.banner_changes (
  id smallint primary key default 1 check (id = 1),
  changed_at timestamptz not null default now()
);

insert into public.banner_changes (id) values (1);

alter table public.banner_changes enable row level security;

grant select on public.banner_changes to anon, authenticated;

create policy "banner changes are public"
  on public.banner_changes
  for select
  to anon, authenticated
  using (true);

create function private.touch_banner_changes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.banner_changes
  set changed_at = now()
  where id = 1;
  return null;
end
$$;

revoke all on function private.touch_banner_changes() from public, anon, authenticated;

create trigger banners_30_touch
after insert or update or delete on public.banners
for each statement
execute function private.touch_banner_changes();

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
      and tablename = 'banner_changes'
  ) then
    alter publication supabase_realtime add table public.banner_changes;
  end if;
end
$$;
