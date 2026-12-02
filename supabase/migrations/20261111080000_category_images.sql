-- forsale · category images
--
-- Local migration. Do not apply this file to production from the app.
-- Existing rows keep image_path null, so older app builds continue to show
-- their bundled category photographs.
--
-- Administrators upload into the public category-images bucket, then call
-- admin_set_category_image. The write is authorized by a private token the
-- client cannot insert. A session setting cannot bypass it. Client roles
-- also have no INSERT or UPDATE privilege on image_path, so hiding a
-- category cannot change its photograph. Storage writes require
-- private.is_admin(). Objects are immutable: replacement uses a new name,
-- and a name still stored on a category cannot be deleted.

alter table public.categories
  add column if not exists image_path text;

alter table public.categories
  drop constraint if exists categories_image_path_format;

alter table public.categories
  add constraint categories_image_path_format
  check (
    image_path is null
    or (
      image_path ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'
      and position('..' in image_path) = 0
    )
  );

create table if not exists private.category_image_write_tokens (
  category_id uuid primary key
);

alter table private.category_image_write_tokens enable row level security;
revoke all on table private.category_image_write_tokens from public, anon, authenticated, service_role;

create or replace function private.guard_category_image_path()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if tg_op = 'UPDATE' and new.image_path is not distinct from old.image_path then
    return new;
  end if;
  if tg_op = 'INSERT' and new.image_path is null then
    return new;
  end if;
  if not exists (
    select 1
    from private.category_image_write_tokens token
    where token.category_id = new.id
  ) then
    raise exception 'category image path is managed by admin_set_category_image'
      using errcode = '42501';
  end if;
  if new.image_path is not null and (
    new.image_path !~ (
      '^' || lower(new.id::text) ||
      '/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'
    )
    or position('..' in new.image_path) > 0
  ) then
    raise exception 'invalid category image path' using errcode = '22023';
  end if;
  return new;
end;
$function$;

revoke all on function private.guard_category_image_path() from public, anon, authenticated, service_role;
grant execute on function private.guard_category_image_path() to authenticated, service_role;

-- A table-level UPDATE would still cover the new column, so replace it
-- with column privileges that omit image_path.
revoke insert, update on table public.categories from authenticated;
grant insert (
  id, slug, parent_id, name_en, name_ar, icon, sort_order, is_active, created_at, updated_at
), update (
  slug, parent_id, name_en, name_ar, icon, sort_order, is_active, updated_at
) on table public.categories to authenticated;

drop trigger if exists categories_guard_image_path on public.categories;
create trigger categories_guard_image_path
  before insert or update on public.categories
  for each row execute function private.guard_category_image_path();

create or replace function public.admin_set_category_image(
  p_category_id uuid,
  p_image_path text
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_path text := nullif(btrim(p_image_path), '');
  v_updated integer;
begin
  if not private.is_admin() then
    raise exception 'admin only' using errcode = '42501';
  end if;
  if v_path is not null and (
    v_path !~ (
      '^' || lower(p_category_id::text) ||
      '/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'
    )
    or position('..' in v_path) > 0
  ) then
    raise exception 'invalid category image path' using errcode = '22023';
  end if;
  if v_path is not null and lower(split_part(v_path, '/', 1)) is distinct from lower(p_category_id::text) then
    raise exception 'invalid category image path' using errcode = '22023';
  end if;
  insert into private.category_image_write_tokens (category_id)
  values (p_category_id)
  on conflict (category_id) do nothing;
  update public.categories
     set image_path = v_path
   where id = p_category_id;
  get diagnostics v_updated = row_count;
  delete from private.category_image_write_tokens
   where category_id = p_category_id;
  if v_updated = 0 then
    raise exception 'category not found' using errcode = 'P0002';
  end if;
end;
$function$;

revoke all on function public.admin_set_category_image(uuid, text) from public, anon, service_role;
grant execute on function public.admin_set_category_image(uuid, text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'category-images',
  'category-images',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set name = excluded.name,
    public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "4sale category images read" on storage.objects;
create policy "4sale category images read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'category-images');

drop policy if exists "4sale category images insert" on storage.objects;
create policy "4sale category images insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'category-images'
    and (select private.is_admin())
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'
    and position('..' in name) = 0
  );

drop policy if exists "4sale category images update" on storage.objects;

drop policy if exists "4sale category images delete" on storage.objects;
create policy "4sale category images delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'category-images'
    and (select private.is_admin())
    and not exists (
      select 1 from public.categories c where c.image_path = name
    )
  );
