-- Private copies of vehicle photos whose public file hides the plate.
--
-- The public listing-images object is the file buyers see. The original
-- stays in a private bucket and is readable only by someone who can edit
-- the listing, or an administrator. A covered public file cannot be
-- restored when this original was never stored.
--
-- The linked database already has this table, its index, the private
-- bucket, and the policies. A matching object is kept, including every
-- stored original. A different definition stops the migration. Nothing in
-- this file deletes a row or a storage object.
--
-- Rollback: drop the policies, the table, and the bucket. Objects already
-- stored are not public. Do not run this file from the app.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'listing-originals',
  'listing-originals',
  false,
  8388608,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
)
on conflict (id) do nothing;

do $migration$
declare
  v_signature text;
  v_constraint text;
begin
  if not exists (
    select 1
    from storage.buckets
    where id = 'listing-originals'
      and name = 'listing-originals'
      and public = false
      and file_size_limit = 8388608
      and allowed_mime_types = array[
        'image/jpeg', 'image/png', 'image/webp', 'image/heic'
      ]::text[]
  ) then
    raise exception
      'storage bucket listing-originals does not match 20261114201000';
  end if;

  if to_regclass('public.listing_image_originals') is null then
    create table public.listing_image_originals (
      listing_media_id uuid primary key
        references public.listing_media (id) on delete cascade,
      listing_id uuid not null references public.listings (id) on delete cascade,
      storage_path text not null,
      created_at timestamptz not null default now(),
      check (storage_path ~ '^[0-9a-fA-F-]{36}/[A-Za-z0-9._-]+$')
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
    where a.attrelid = 'public.listing_image_originals'::regclass
      and a.attnum > 0
      and not a.attisdropped;

    if v_signature is distinct from
      'listing_media_id|uuid|NO|,listing_id|uuid|NO|,storage_path|text|NO|,created_at|timestamp with time zone|NO|now()'
    then
      raise exception
        'public.listing_image_originals columns do not match 20261114201000 (%)',
        v_signature;
    end if;

    if (
      select count(*)
      from pg_constraint
      where conrelid = 'public.listing_image_originals'::regclass
    ) <> 4 then
      raise exception
        'public.listing_image_originals has an unexpected constraint set';
    end if;

    select pg_get_constraintdef(oid)
    into v_constraint
    from pg_constraint
    where conrelid = 'public.listing_image_originals'::regclass
      and contype = 'p';
    if v_constraint is distinct from 'PRIMARY KEY (listing_media_id)' then
      raise exception
        'listing_image_originals primary key does not match 20261114201000 (%)',
        v_constraint;
    end if;

    if not exists (
      select 1
      from pg_constraint
      where conrelid = 'public.listing_image_originals'::regclass
        and contype = 'f'
        and pg_get_constraintdef(oid) =
          'FOREIGN KEY (listing_media_id) REFERENCES listing_media(id) ON DELETE CASCADE'
    ) or not exists (
      select 1
      from pg_constraint
      where conrelid = 'public.listing_image_originals'::regclass
        and contype = 'f'
        and pg_get_constraintdef(oid) =
          'FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE'
    ) then
      raise exception
        'listing_image_originals foreign keys do not match 20261114201000';
    end if;

    select pg_get_constraintdef(oid)
    into v_constraint
    from pg_constraint
    where conrelid = 'public.listing_image_originals'::regclass
      and contype = 'c';
    if v_constraint is distinct from
      'CHECK ((storage_path ~ ''^[0-9a-fA-F-]{36}/[A-Za-z0-9._-]+$''::text))'
    then
      raise exception
        'listing_image_originals path check does not match 20261114201000 (%)',
        v_constraint;
    end if;
  end if;

  if not exists (
    select 1
    from pg_class index_rel
    join pg_namespace index_ns on index_ns.oid = index_rel.relnamespace
    where index_ns.nspname = 'public'
      and index_rel.relname = 'listing_image_originals_listing_idx'
  ) then
    create index listing_image_originals_listing_idx
      on public.listing_image_originals (listing_id);
  elsif not exists (
    select 1
    from pg_index i
    join pg_class index_rel on index_rel.oid = i.indexrelid
    where i.indrelid = 'public.listing_image_originals'::regclass
      and index_rel.relname = 'listing_image_originals_listing_idx'
      and not i.indisunique
      and not i.indisprimary
      and (
        select string_agg(a.attname, ',' order by k.ord)
        from unnest(i.indkey) with ordinality as k(attnum, ord)
        join pg_attribute a
          on a.attrelid = i.indrelid
         and a.attnum = k.attnum
      ) = 'listing_id'
  ) then
    raise exception
      'index listing_image_originals_listing_idx does not match 20261114201000';
  end if;

  alter table public.listing_image_originals enable row level security;
  revoke all on public.listing_image_originals from public, anon, authenticated;
  grant select, insert, delete on public.listing_image_originals to authenticated;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
      and policyname = 'listing managers read plate originals'
  ) then
    create policy "listing managers read plate originals"
      on public.listing_image_originals
      for select
      to authenticated
      using (
        private.can_manage_listing(listing_id, 'edit_listings')
        or (select private.is_admin())
      );
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
      and policyname = 'listing managers read plate originals'
      and cmd = 'SELECT'
      and with_check is null
      and roles = array['authenticated']::name[]
      and qual ilike '%can_manage_listing%'
      and qual ilike '%is_admin%'
  ) then
    raise exception
      'policy "listing managers read plate originals" does not match 20261114201000';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
      and policyname = 'listing managers store plate originals'
  ) then
    create policy "listing managers store plate originals"
      on public.listing_image_originals
      for insert
      to authenticated
      with check (
        private.can_manage_listing(listing_id, 'edit_listings')
        and exists (
          select 1 from public.listing_media media
          where media.id = listing_media_id
            and media.listing_id = listing_image_originals.listing_id
            and media.media_type = 'image'
        )
      );
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
      and policyname = 'listing managers store plate originals'
      and cmd = 'INSERT'
      and qual is null
      and roles = array['authenticated']::name[]
      and with_check ilike '%can_manage_listing%'
      and with_check ilike '%listing_media%'
      and with_check ilike '%image%'
  ) then
    raise exception
      'policy "listing managers store plate originals" does not match 20261114201000';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
      and policyname = 'listing managers delete plate originals'
  ) then
    create policy "listing managers delete plate originals"
      on public.listing_image_originals
      for delete
      to authenticated
      using (
        private.can_manage_listing(listing_id, 'edit_listings')
        or (select private.is_admin())
      );
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
      and policyname = 'listing managers delete plate originals'
      and cmd = 'DELETE'
      and with_check is null
      and roles = array['authenticated']::name[]
      and qual ilike '%can_manage_listing%'
      and qual ilike '%is_admin%'
  ) then
    raise exception
      'policy "listing managers delete plate originals" does not match 20261114201000';
  end if;

  if (
    select count(*) from pg_policies
    where schemaname = 'public'
      and tablename = 'listing_image_originals'
  ) <> 3 then
    raise exception
      'public.listing_image_originals has an unexpected policy set';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = '4sale listing originals read'
  ) then
    create policy "4sale listing originals read" on storage.objects
      for select
      to authenticated
      using (
        bucket_id = 'listing-originals'
        and (
          private.can_manage_listing(
            private.try_uuid(private.path_segment(name, 1)),
            'edit_listings'
          )
          or (select private.is_admin())
        )
        and not private.storage_object_deleted(bucket_id, name)
      );
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = '4sale listing originals read'
      and cmd = 'SELECT'
      and with_check is null
      and roles = array['authenticated']::name[]
      and qual ilike '%listing-originals%'
      and qual ilike '%can_manage_listing%'
      and qual ilike '%is_admin%'
      and qual ilike '%storage_object_deleted%'
  ) then
    raise exception
      'policy "4sale listing originals read" does not match 20261114201000';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = '4sale listing originals insert'
  ) then
    create policy "4sale listing originals insert" on storage.objects
      for insert
      to authenticated
      with check (
        bucket_id = 'listing-originals'
        and private.can_write_listing_media(name)
      );
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = '4sale listing originals insert'
      and cmd = 'INSERT'
      and qual is null
      and roles = array['authenticated']::name[]
      and with_check ilike '%listing-originals%'
      and with_check ilike '%can_write_listing_media%'
  ) then
    raise exception
      'policy "4sale listing originals insert" does not match 20261114201000';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = '4sale listing originals delete'
  ) then
    create policy "4sale listing originals delete" on storage.objects
      for delete
      to authenticated
      using (
        bucket_id = 'listing-originals'
        and private.can_manage_listing(
          private.try_uuid(private.path_segment(name, 1)),
          'edit_listings'
        )
      );
  elsif not exists (
    select 1 from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = '4sale listing originals delete'
      and cmd = 'DELETE'
      and with_check is null
      and roles = array['authenticated']::name[]
      and qual ilike '%listing-originals%'
      and qual ilike '%can_manage_listing%'
      and qual not ilike '%is_admin%'
  ) then
    raise exception
      'policy "4sale listing originals delete" does not match 20261114201000';
  end if;
end
$migration$;
