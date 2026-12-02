-- Public change signals for listings and seller profiles.
--
-- A Realtime subscription on public.listings would miss a row that no longer
-- passes the public select policy, and it would also deliver private columns
-- to anyone who can read the row. One public version row moves on every
-- listing or listing-media insert, update, and delete. Open screens refetch
-- through the existing public queries.
--
-- Profile names, avatars, and verification use the same pattern so a feed
-- card does not keep the seller row it copied at fetch time.
--
-- The linked database already has these objects, created outside
-- supabase_migrations.schema_migrations. This file therefore creates an
-- object only when it is absent. When the object is present, the definition
-- is compared with the shape below and the migration stops if it differs.
-- Existing rows, including listing_changes.changed_at, are left unchanged.
--
-- Rollback: drop the two triggers, the two functions, and the two tables.
-- Do not run this file from the app.

do $migration$
declare
  v_signature text;
  v_trigger text;
begin
  if to_regclass('public.listing_changes') is null then
    create table public.listing_changes (
      id smallint primary key default 1 check (id = 1),
      changed_at timestamptz not null default now()
    );
  else
    select string_agg(
      a.attname || '|' || format_type(a.atttypid, a.atttypmod) || '|' ||
      case when a.attnotnull then 'NO' else 'YES' end || '|' ||
      coalesce(pg_get_expr(ad.adbin, ad.adrelid), ''),
      ',' order by a.attnum
    )
    into v_signature
    from pg_attribute a
    left join pg_attrdef ad
      on ad.adrelid = a.attrelid
     and ad.adnum = a.attnum
    where a.attrelid = 'public.listing_changes'::regclass
      and a.attnum > 0
      and not a.attisdropped;

    if v_signature is distinct from
      'id|smallint|NO|1,changed_at|timestamp with time zone|NO|now()'
      or (
        select string_agg(pg_get_constraintdef(oid), ' | ' order by conname)
        from pg_constraint
        where conrelid = 'public.listing_changes'::regclass
      ) is distinct from 'CHECK ((id = 1)) | PRIMARY KEY (id)'
    then
      raise exception
        'public.listing_changes does not match 20261114200000 (%). Refusing to recreate it.',
        v_signature;
    end if;
  end if;

  if (select count(*) from public.listing_changes) = 0 then
    insert into public.listing_changes (id) values (1);
  elsif (select count(*) from public.listing_changes where id = 1) <> 1
     or (select count(*) from public.listing_changes) <> 1
  then
    raise exception
      'public.listing_changes must contain exactly the singleton row id = 1';
  end if;

  alter table public.listing_changes enable row level security;
  revoke all on public.listing_changes from public, anon, authenticated;
  grant select on public.listing_changes to anon, authenticated;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_changes'
      and policyname = 'listing changes are public'
  ) then
    if exists (
      select 1 from pg_policies
      where schemaname = 'public' and tablename = 'listing_changes'
    ) then
      raise exception
        'public.listing_changes has an unexpected policy';
    end if;
    create policy "listing changes are public"
      on public.listing_changes
      for select
      to anon, authenticated
      using (true);
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_changes'
      and policyname = 'listing changes are public'
      and cmd = 'SELECT'
      and qual = 'true'
      and with_check is null
      and roles @> array['anon', 'authenticated']::name[]
      and cardinality(roles) = 2
  ) or (
    select count(*) from pg_policies
    where schemaname = 'public' and tablename = 'listing_changes'
  ) <> 1
  then
    raise exception
      'policy "listing changes are public" does not match 20261114200000';
  end if;

  if to_regclass('public.profile_changes') is null then
    create table public.profile_changes (
      id smallint primary key default 1 check (id = 1),
      changed_at timestamptz not null default now()
    );
  else
    select string_agg(
      a.attname || '|' || format_type(a.atttypid, a.atttypmod) || '|' ||
      case when a.attnotnull then 'NO' else 'YES' end || '|' ||
      coalesce(pg_get_expr(ad.adbin, ad.adrelid), ''),
      ',' order by a.attnum
    )
    into v_signature
    from pg_attribute a
    left join pg_attrdef ad
      on ad.adrelid = a.attrelid
     and ad.adnum = a.attnum
    where a.attrelid = 'public.profile_changes'::regclass
      and a.attnum > 0
      and not a.attisdropped;

    if v_signature is distinct from
      'id|smallint|NO|1,changed_at|timestamp with time zone|NO|now()'
      or (
        select string_agg(pg_get_constraintdef(oid), ' | ' order by conname)
        from pg_constraint
        where conrelid = 'public.profile_changes'::regclass
      ) is distinct from 'CHECK ((id = 1)) | PRIMARY KEY (id)'
    then
      raise exception
        'public.profile_changes does not match 20261114200000 (%). Refusing to recreate it.',
        v_signature;
    end if;
  end if;

  if (select count(*) from public.profile_changes) = 0 then
    insert into public.profile_changes (id) values (1);
  elsif (select count(*) from public.profile_changes where id = 1) <> 1
     or (select count(*) from public.profile_changes) <> 1
  then
    raise exception
      'public.profile_changes must contain exactly the singleton row id = 1';
  end if;

  alter table public.profile_changes enable row level security;
  revoke all on public.profile_changes from public, anon, authenticated;
  grant select on public.profile_changes to anon, authenticated;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'profile_changes'
      and policyname = 'profile changes are public'
  ) then
    if exists (
      select 1 from pg_policies
      where schemaname = 'public' and tablename = 'profile_changes'
    ) then
      raise exception
        'public.profile_changes has an unexpected policy';
    end if;
    create policy "profile changes are public"
      on public.profile_changes
      for select
      to anon, authenticated
      using (true);
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'profile_changes'
      and policyname = 'profile changes are public'
      and cmd = 'SELECT'
      and qual = 'true'
      and with_check is null
      and roles @> array['anon', 'authenticated']::name[]
      and cardinality(roles) = 2
  ) or (
    select count(*) from pg_policies
    where schemaname = 'public' and tablename = 'profile_changes'
  ) <> 1
  then
    raise exception
      'policy "profile changes are public" does not match 20261114200000';
  end if;

  if to_regprocedure('private.touch_listing_changes()') is null then
    create function private.touch_listing_changes()
    returns trigger
    language plpgsql
    security definer
    set search_path = ''
    as $fn$
begin
  update public.listing_changes
  set changed_at = now()
  where id = 1;
  return null;
end
$fn$;
  elsif not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private'
      and p.proname = 'touch_listing_changes'
      and pg_get_function_identity_arguments(p.oid) = ''
      and pg_get_function_result(p.oid) = 'trigger'
      and p.prosecdef
      and exists (
        select 1
        from unnest(p.proconfig) as cfg(value)
        where cfg.value in ('search_path=', 'search_path=""')
      )
      and btrim(regexp_replace(p.prosrc, '\s+', ' ', 'g')) =
        'begin update public.listing_changes set changed_at = now() where id = 1; return null; end'
  ) then
    raise exception
      'private.touch_listing_changes() does not match 20261114200000';
  end if;

  revoke all on function private.touch_listing_changes() from public, anon, authenticated;

  select pg_get_triggerdef(t.oid)
  into v_trigger
  from pg_trigger t
  where t.tgrelid = 'public.listings'::regclass
    and t.tgname = 'listings_touch_changes'
    and not t.tgisinternal;

  if v_trigger is null then
    create trigger listings_touch_changes
    after insert or update or delete on public.listings
    for each statement
    execute function private.touch_listing_changes();
  elsif v_trigger is distinct from
    'CREATE TRIGGER listings_touch_changes AFTER INSERT OR DELETE OR UPDATE ON public.listings FOR EACH STATEMENT EXECUTE FUNCTION private.touch_listing_changes()'
  then
    raise exception
      'trigger listings_touch_changes does not match 20261114200000 (%)',
      v_trigger;
  end if;

  select pg_get_triggerdef(t.oid)
  into v_trigger
  from pg_trigger t
  where t.tgrelid = 'public.listing_media'::regclass
    and t.tgname = 'listing_media_touch_changes'
    and not t.tgisinternal;

  if v_trigger is null then
    create trigger listing_media_touch_changes
    after insert or update or delete on public.listing_media
    for each statement
    execute function private.touch_listing_changes();
  elsif v_trigger is distinct from
    'CREATE TRIGGER listing_media_touch_changes AFTER INSERT OR DELETE OR UPDATE ON public.listing_media FOR EACH STATEMENT EXECUTE FUNCTION private.touch_listing_changes()'
  then
    raise exception
      'trigger listing_media_touch_changes does not match 20261114200000 (%)',
      v_trigger;
  end if;

  if to_regprocedure('private.touch_profile_changes()') is null then
    create function private.touch_profile_changes()
    returns trigger
    language plpgsql
    security definer
    set search_path = ''
    as $fn$
begin
  update public.profile_changes
  set changed_at = now()
  where id = 1;
  return null;
end
$fn$;
  elsif not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private'
      and p.proname = 'touch_profile_changes'
      and pg_get_function_identity_arguments(p.oid) = ''
      and pg_get_function_result(p.oid) = 'trigger'
      and p.prosecdef
      and exists (
        select 1
        from unnest(p.proconfig) as cfg(value)
        where cfg.value in ('search_path=', 'search_path=""')
      )
      and btrim(regexp_replace(p.prosrc, '\s+', ' ', 'g')) =
        'begin update public.profile_changes set changed_at = now() where id = 1; return null; end'
  ) then
    raise exception
      'private.touch_profile_changes() does not match 20261114200000';
  end if;

  revoke all on function private.touch_profile_changes() from public, anon, authenticated;

  select pg_get_triggerdef(t.oid)
  into v_trigger
  from pg_trigger t
  where t.tgrelid = 'public.profiles'::regclass
    and t.tgname = 'profiles_touch_changes'
    and not t.tgisinternal;

  if v_trigger is null then
    create trigger profiles_touch_changes
    after update on public.profiles
    for each statement
    execute function private.touch_profile_changes();
  elsif v_trigger is distinct from
    'CREATE TRIGGER profiles_touch_changes AFTER UPDATE ON public.profiles FOR EACH STATEMENT EXECUTE FUNCTION private.touch_profile_changes()'
  then
    raise exception
      'trigger profiles_touch_changes does not match 20261114200000 (%)',
      v_trigger;
  end if;

  select pg_get_triggerdef(t.oid)
  into v_trigger
  from pg_trigger t
  where t.tgrelid = 'public.companies'::regclass
    and t.tgname = 'companies_touch_changes'
    and not t.tgisinternal;

  if v_trigger is null then
    create trigger companies_touch_changes
    after update on public.companies
    for each statement
    execute function private.touch_profile_changes();
  elsif v_trigger is distinct from
    'CREATE TRIGGER companies_touch_changes AFTER UPDATE ON public.companies FOR EACH STATEMENT EXECUTE FUNCTION private.touch_profile_changes()'
  then
    raise exception
      'trigger companies_touch_changes does not match 20261114200000 (%)',
      v_trigger;
  end if;
end
$migration$;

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
      and tablename = 'listing_changes'
  ) then
    alter publication supabase_realtime add table public.listing_changes;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profile_changes'
  ) then
    alter publication supabase_realtime add table public.profile_changes;
  end if;
end
$$;
