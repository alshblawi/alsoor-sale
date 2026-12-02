-- Throwaway schema for the pending digital-store order migration.
-- It is not production and it does not connect to the hosted Supabase project.

do $$ begin
  create role anon nologin;
exception when duplicate_object then null;
end $$;
do $$ begin
  create role authenticated nologin;
exception when duplicate_object then null;
end $$;

create schema if not exists auth;
create schema if not exists private;
create schema if not exists storage;

create or replace function private.assert_admin()
returns uuid
language plpgsql
stable
as $$
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  return auth.uid();
end
$$;

create or replace function private.is_public_https_url(p_url text)
returns boolean
language sql
immutable
as $$
  select coalesce(p_url, '') ~ '^https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}(/.*)?$';
$$;

create or replace function private.storage_object_exists(p_bucket text, p_name text)
returns boolean
language sql
stable
as $$
  select true;
$$;

create or replace function private.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end
$$;

create or replace function private.protect_digital_store()
returns trigger
language plpgsql
as $$
begin
  if tg_op = 'UPDATE' and not private.is_admin() then
    new.display_order := old.display_order;
    new.owner_id := old.owner_id;
  end if;
  return new;
end
$$;

create or replace function private.log_admin_action(
  p_action text,
  p_entity text,
  p_id uuid,
  p_details jsonb
)
returns void
language plpgsql
as $$
begin
  return;
end
$$;

do $$ begin
  create type public.digital_store_status as enum ('active', 'suspended', 'deactivated');
exception when duplicate_object then null;
end $$;

create table if not exists public.digital_stores (
  id uuid primary key,
  owner_id uuid,
  slug text not null unique,
  name text not null,
  description text not null default '',
  logo_path text,
  banner_path text,
  status public.digital_store_status not null default 'active',
  is_open boolean not null default true,
  created_by uuid,
  store_type text not null default 'external',
  external_website_url text,
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint digital_stores_display_order_check check (display_order between 0 and 9999)
);

drop trigger if exists digital_stores_updated on public.digital_stores;
create trigger digital_stores_updated
  before update on public.digital_stores
  for each row execute function private.set_updated_at();

drop trigger if exists digital_stores_protect on public.digital_stores;
create trigger digital_stores_protect
  before insert or update on public.digital_stores
  for each row execute function private.protect_digital_store();

create table if not exists storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text not null,
  name text not null
);

create table if not exists public.store_orders (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete restrict
);

create table if not exists public.store_product_media (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  storage_path text not null
);

create table if not exists public.store_audit_logs (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null,
  action text not null default 'note'
);

insert into public.digital_stores (id, slug, name, display_order, owner_id, logo_path, external_website_url) values
  ('00000000-0000-0000-0000-000000000001', 'zebra', 'Zebra', 5, '10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001/logo-a.png', 'https://zebra.example.com'),
  ('00000000-0000-0000-0000-000000000003', 'amber', 'Amber', 5, '10000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000003/logo-a.png', 'https://amber.example.com'),
  ('00000000-0000-0000-0000-000000000002', 'arabic', 'متجر', 5, '10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000002/logo-a.png', 'https://arabic.example.com'),
  ('00000000-0000-0000-0000-000000000010', 'gap-a', 'Gap A', 1, '10000000-0000-0000-0000-000000000010', null, null),
  ('00000000-0000-0000-0000-000000000011', 'gap-b', 'Gap B', 4, '10000000-0000-0000-0000-000000000011', null, null),
  ('00000000-0000-0000-0000-000000000012', 'zero', 'Zero', 0, '10000000-0000-0000-0000-000000000012', null, null);
