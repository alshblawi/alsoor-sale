-- External store directory. Additive and not applied to production from the app.
-- Historical stores, products, offers, and purchase requests stay in the tables.
-- Public clients can read published external stores only. Writes are admin-only.

create or replace function private.is_public_https_url(p_url text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_text text := btrim(p_url);
  v_rest text;
  v_authority text;
  v_host text;
  v_a int;
  v_b int;
  v_c int;
  v_d int;
begin
  if v_text is null or v_text = '' or v_text !~ '^https://' then
    return false;
  end if;
  if position('@' in v_text) > 0
    or position(' ' in v_text) > 0
    or position(E'\\' in v_text) > 0
  then
    return false;
  end if;
  v_rest := substring(v_text from 9);
  v_authority := split_part(v_rest, '/', 1);
  if v_authority = '' or position('[' in v_authority) > 0 then
    return false;
  end if;
  v_host := lower(split_part(v_authority, ':', 1));
  if v_host = ''
    or v_host = 'localhost'
    or v_host like '%.localhost'
    or v_host like '%.local'
    or v_host like '%.internal'
  then
    return false;
  end if;
  if v_host ~ '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' then
    v_a := split_part(v_host, '.', 1)::int;
    v_b := split_part(v_host, '.', 2)::int;
    v_c := split_part(v_host, '.', 3)::int;
    v_d := split_part(v_host, '.', 4)::int;
    if v_a > 255 or v_b > 255 or v_c > 255 or v_d > 255 then
      return false;
    end if;
    if v_a in (0, 10, 127)
      or (v_a = 169 and v_b = 254)
      or (v_a = 192 and v_b = 168)
      or (v_a = 172 and v_b between 16 and 31)
    then
      return false;
    end if;
    return true;
  end if;
  if position(':' in v_host) > 0 or position('.' in v_host) = 0 then
    return false;
  end if;
  return v_host ~ '^[a-z0-9.-]+$';
end
$$;

revoke all on function private.is_public_https_url(text) from public, anon, authenticated;

alter table public.digital_stores add column if not exists store_type text;
alter table public.digital_stores add column if not exists external_website_url text;
alter table public.digital_stores
  add column if not exists display_order integer not null default 0;

update public.digital_stores set store_type = 'internal' where store_type is null;

alter table public.digital_stores alter column store_type set default 'external';
alter table public.digital_stores alter column store_type set not null;
alter table public.digital_stores alter column owner_id drop not null;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'digital_stores_type_check'
      and conrelid = 'public.digital_stores'::regclass
  ) then
    alter table public.digital_stores
      add constraint digital_stores_type_check
      check (store_type in ('internal', 'external'));
  end if;
  if not exists (
    select 1 from pg_constraint
    where conname = 'digital_stores_website_check'
      and conrelid = 'public.digital_stores'::regclass
  ) then
    alter table public.digital_stores
      add constraint digital_stores_website_check
      check (
        external_website_url is null
        or private.is_public_https_url(external_website_url)
      );
  end if;
  if not exists (
    select 1 from pg_constraint
    where conname = 'digital_stores_external_active_url'
      and conrelid = 'public.digital_stores'::regclass
  ) then
    alter table public.digital_stores
      add constraint digital_stores_external_active_url
      check (
        store_type <> 'external'
        or status <> 'active'
        or external_website_url is not null
      );
  end if;
  if not exists (
    select 1 from pg_constraint
    where conname = 'digital_stores_display_order_check'
      and conrelid = 'public.digital_stores'::regclass
  ) then
    alter table public.digital_stores
      add constraint digital_stores_display_order_check
      check (display_order between 0 and 9999);
  end if;
end
$$;

create index if not exists digital_stores_directory_idx
  on public.digital_stores (display_order, name)
  where status = 'active' and store_type = 'external';

create or replace function private.protect_digital_store()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and not private.is_admin() then
    new.status := old.status;
    new.owner_id := old.owner_id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;
    new.store_type := old.store_type;
    new.external_website_url := old.external_website_url;
    new.display_order := old.display_order;
  end if;
  if new.store_type is null or new.store_type not in ('internal', 'external') then
    raise exception 'store_type' using errcode = '23514';
  end if;
  if new.external_website_url is not null
    and not private.is_public_https_url(new.external_website_url)
  then
    raise exception 'invalid_store_website' using errcode = '23514';
  end if;
  if new.store_type = 'external'
    and new.status = 'active'
    and (
      new.external_website_url is null
      or not private.is_public_https_url(new.external_website_url)
      or new.logo_path is null
    )
  then
    raise exception 'invalid_store_website' using errcode = '23514';
  end if;
  if new.logo_path is not null and new.logo_path !~ ('^' || new.id::text || '/logo-[A-Za-z0-9._-]{1,80}\.(jpg|jpeg|png|webp)$') then
    raise exception 'store_logo_path' using errcode = '23514';
  end if;
  if new.banner_path is not null and new.banner_path !~ ('^' || new.id::text || '/banner-[A-Za-z0-9._-]{1,80}\.(jpg|jpeg|png|webp)$') then
    raise exception 'store_banner_path' using errcode = '23514';
  end if;
  if new.logo_path is not null and (
    tg_op = 'INSERT' or new.logo_path is distinct from old.logo_path
  ) and not private.storage_object_exists('store-images', new.logo_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  if new.banner_path is not null and (
    tg_op = 'INSERT' or new.banner_path is distinct from old.banner_path
  ) and not private.storage_object_exists('store-images', new.banner_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  return new;
end
$$;

revoke insert, update, delete on public.digital_stores from anon, authenticated;

drop policy if exists digital_stores_read on public.digital_stores;
create policy digital_stores_read on public.digital_stores for select
  to anon, authenticated
  using (
    (
      status = 'active'
      and store_type = 'external'
      and logo_path is not null
      and external_website_url is not null
      and private.is_public_https_url(external_website_url)
    )
    or (select private.is_admin())
  );

drop policy if exists digital_stores_update on public.digital_stores;
create policy digital_stores_update on public.digital_stores for update
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

drop policy if exists store_collections_read on public.store_collections;
drop policy if exists store_collections_write on public.store_collections;
create policy store_collections_read on public.store_collections for select
  to authenticated
  using ((select private.is_admin()));
create policy store_collections_write on public.store_collections for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

drop policy if exists store_products_read on public.store_products;
drop policy if exists store_products_insert on public.store_products;
drop policy if exists store_products_update on public.store_products;
drop policy if exists store_products_delete on public.store_products;
create policy store_products_read on public.store_products for select
  to authenticated
  using ((select private.is_admin()));
create policy store_products_insert on public.store_products for insert
  to authenticated
  with check ((select private.is_admin()));
create policy store_products_update on public.store_products for update
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));
create policy store_products_delete on public.store_products for delete
  to authenticated
  using ((select private.is_admin()));

drop policy if exists store_media_read on public.store_product_media;
drop policy if exists store_media_write on public.store_product_media;
drop policy if exists store_media_delete on public.store_product_media;
create policy store_media_read on public.store_product_media for select
  to authenticated
  using ((select private.is_admin()));
create policy store_media_write on public.store_product_media for insert
  to authenticated
  with check ((select private.is_admin()));
create policy store_media_delete on public.store_product_media for delete
  to authenticated
  using ((select private.is_admin()));

drop policy if exists store_variants_read on public.store_product_variants;
drop policy if exists store_variants_write on public.store_product_variants;
create policy store_variants_read on public.store_product_variants for select
  to authenticated
  using ((select private.is_admin()));
create policy store_variants_write on public.store_product_variants for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

drop policy if exists store_offers_read on public.store_offers;
drop policy if exists store_offers_write on public.store_offers;
create policy store_offers_read on public.store_offers for select
  to authenticated
  using ((select private.is_admin()));
create policy store_offers_write on public.store_offers for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

drop policy if exists store_offer_products_read on public.store_offer_products;
drop policy if exists store_offer_products_write on public.store_offer_products;
create policy store_offer_products_read on public.store_offer_products for select
  to authenticated
  using ((select private.is_admin()));
create policy store_offer_products_write on public.store_offer_products for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

drop policy if exists "4sale store images insert" on storage.objects;
drop policy if exists "4sale store images delete" on storage.objects;
create policy "4sale store images insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'store-images' and (select private.is_admin()));
create policy "4sale store images delete" on storage.objects for delete
  to authenticated
  using (bucket_id = 'store-images' and (select private.is_admin()));

drop policy if exists "4sale store videos insert" on storage.objects;
drop policy if exists "4sale store videos delete" on storage.objects;
create policy "4sale store videos insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'store-videos' and (select private.is_admin()));
create policy "4sale store videos delete" on storage.objects for delete
  to authenticated
  using (bucket_id = 'store-videos' and (select private.is_admin()));

revoke execute on function public.place_store_order(uuid, uuid, integer, text, text) from public, anon, authenticated;
revoke execute on function public.owner_bulk_store_products(uuid[], text) from public, anon, authenticated;
revoke execute on function public.store_dashboard_summary(uuid) from public, anon, authenticated;

create or replace function public.admin_directory_access()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_admin()
$$;

revoke all on function public.admin_directory_access() from public;
grant execute on function public.admin_directory_access() to authenticated;

create or replace function public.admin_save_external_store(
  p_id uuid,
  p_name text,
  p_url text,
  p_logo text,
  p_published boolean,
  p_order integer
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := private.assert_admin();
  v_name text := btrim(p_name);
  v_url text := btrim(p_url);
  v_status public.digital_store_status;
  v_slug text;
begin
  if p_id is null then
    raise exception 'store_id' using errcode = '23514';
  end if;
  if v_name is null or char_length(v_name) < 2 or char_length(v_name) > 80 then
    raise exception 'store_name' using errcode = '23514';
  end if;
  if not private.is_public_https_url(v_url) then
    raise exception 'invalid_store_website' using errcode = '23514';
  end if;
  if p_logo is null
    or p_logo !~ ('^' || p_id::text || '/logo-[A-Za-z0-9._-]{1,80}\.(jpg|jpeg|png|webp)$')
  then
    raise exception 'store_logo_path' using errcode = '23514';
  end if;
  if not private.storage_object_exists('store-images', p_logo) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  if p_order is null or p_order < 0 or p_order > 9999 then
    raise exception 'store_order' using errcode = '23514';
  end if;
  v_status := case
    when coalesce(p_published, false) then 'active'::public.digital_store_status
    else 'suspended'::public.digital_store_status
  end;
  if exists (select 1 from public.digital_stores where id = p_id) then
    update public.digital_stores
      set name = v_name,
          external_website_url = v_url,
          logo_path = p_logo,
          status = v_status,
          store_type = 'external',
          display_order = p_order,
          updated_at = now()
      where id = p_id;
  else
    v_slug := 'store-' || substr(replace(p_id::text, '-', ''), 1, 12);
    insert into public.digital_stores (
      id, owner_id, slug, name, description, logo_path, status, is_open,
      created_by, store_type, external_website_url, display_order
    ) values (
      p_id, null, v_slug, v_name, '', p_logo, v_status, true,
      v_admin, 'external', v_url, p_order
    );
  end if;
  return p_id;
end
$$;

revoke all on function public.admin_save_external_store(uuid, text, text, text, boolean, integer) from public;
grant execute on function public.admin_save_external_store(uuid, text, text, text, boolean, integer) to authenticated;

create or replace function public.admin_retire_external_store(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  update public.digital_stores
    set status = 'deactivated',
        updated_at = now()
    where id = p_id;
  if not found then
    raise exception 'store_unavailable' using errcode = 'P0002';
  end if;
end
$$;

revoke all on function public.admin_retire_external_store(uuid) from public;
grant execute on function public.admin_retire_external_store(uuid) to authenticated;
