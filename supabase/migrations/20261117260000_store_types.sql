-- Additive store types. Existing rows stay internal. Do not deploy from the app.
-- Owners may update external_website_url. Only an administrator can change store_type.

create function private.is_public_https_url(p_url text)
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

alter table public.digital_stores
  add column store_type text not null default 'internal',
  add column external_website_url text;

alter table public.digital_stores
  add constraint digital_stores_type_check
    check (store_type in ('internal', 'external')),
  add constraint digital_stores_website_check
    check (
      external_website_url is null
      or private.is_public_https_url(external_website_url)
    ),
  add constraint digital_stores_external_active_url
    check (
      store_type <> 'external'
      or status <> 'active'
      or external_website_url is not null
    );

create or replace function private.protect_digital_store()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.is_admin() then
    new.status := old.status;
    new.owner_id := old.owner_id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;
    new.store_type := old.store_type;
  end if;
  if new.external_website_url is not null
    and not private.is_public_https_url(new.external_website_url)
  then
    raise exception 'invalid_store_website' using errcode = '23514';
  end if;
  if new.store_type = 'external'
    and new.status = 'active'
    and new.external_website_url is null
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

revoke all on function private.protect_digital_store() from public, anon, authenticated;

grant update (external_website_url) on public.digital_stores to authenticated;

create function public.admin_set_store_type(p_store uuid, p_type text, p_url text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text := nullif(btrim(p_url), '');
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if p_type not in ('internal', 'external') then
    raise exception 'invalid_store_type' using errcode = '23514';
  end if;
  if p_type = 'external' and (v_url is null or not private.is_public_https_url(v_url)) then
    raise exception 'invalid_store_website' using errcode = '23514';
  end if;
  if p_type = 'external' then
    update public.digital_stores
      set store_type = 'external',
          external_website_url = v_url
      where id = p_store;
  else
    update public.digital_stores
      set store_type = 'internal'
      where id = p_store;
  end if;
  if not found then
    raise exception 'store_missing' using errcode = 'P0002';
  end if;
end
$$;

revoke all on function public.admin_set_store_type(uuid, text, text) from public, anon;
grant execute on function public.admin_set_store_type(uuid, text, text) to authenticated;
