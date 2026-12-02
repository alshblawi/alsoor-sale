-- Digital stores. Additive. Do not apply this file to production from the app.
-- Classified listings, companies, and their policies are unchanged.
--
-- An administrator provisions one store per account. The owner then customizes
-- branding and products. Orders are purchase requests: payment_collected is
-- forced false because ALSOOR does not take payment.

create type public.digital_store_status as enum ('active', 'suspended', 'deactivated');
create type public.store_product_status as enum ('available', 'unavailable', 'archived');
create type public.store_media_kind as enum ('image', 'video');
create type public.store_offer_template as enum (
  'percent', 'fixed', 'limited_time', 'featured', 'new_arrival', 'seasonal'
);
create type public.store_order_status as enum ('pending', 'confirmed', 'cancelled', 'completed');
create type public.store_report_status as enum ('open', 'reviewed', 'dismissed');

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'digital-stores', null, 'Digital Stores', 'متاجر رقمية', 'store',
  coalesce((select max(sort_order) + 1 from public.categories where parent_id is null), 0)
where not exists (select 1 from public.categories where slug = 'digital-stores');

create table public.digital_stores (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references public.profiles (id) on delete restrict,
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) between 3 and 60),
  name text not null check (char_length(btrim(name)) between 2 and 80),
  description text not null default '' check (char_length(description) <= 2000),
  theme_color text not null default '#0A84FF' check (theme_color ~ '^#[0-9A-Fa-f]{6}$'),
  logo_path text,
  banner_path text,
  phone text check (phone is null or phone ~ '^\+[1-9][0-9]{6,14}$'),
  email text check (email is null or (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and char_length(email) <= 254)),
  contact_note text not null default '' check (char_length(contact_note) <= 300),
  status public.digital_store_status not null default 'active',
  is_open boolean not null default true,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index digital_stores_public_idx on public.digital_stores (created_at desc) where status = 'active';
create index digital_stores_name_idx on public.digital_stores (lower(name));

create table public.store_collections (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (store_id, name)
);

create index store_collections_store_idx on public.store_collections (store_id, sort_order, name);

create table public.store_products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  collection_id uuid references public.store_collections (id) on delete set null,
  title text not null check (char_length(btrim(title)) between 2 and 120),
  description text not null default '' check (char_length(description) <= 4000),
  price_fils integer not null check (price_fils >= 0 and price_fils <= 100000000000),
  stock_qty integer not null default 0 check (stock_qty >= 0 and stock_qty <= 1000000),
  status public.store_product_status not null default 'available',
  featured boolean not null default false,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index store_products_store_idx on public.store_products (store_id, created_at desc);
create index store_products_public_idx on public.store_products (store_id, created_at desc)
  where deleted_at is null and status <> 'archived';
create index store_products_featured_idx on public.store_products (store_id)
  where featured and deleted_at is null and status = 'available';

create table public.store_product_media (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.store_products (id) on delete cascade,
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  kind public.store_media_kind not null,
  storage_path text not null,
  mime_type text not null,
  size_bytes bigint not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (product_id, storage_path),
  check (
    (kind = 'image' and mime_type in ('image/jpeg', 'image/png', 'image/webp') and size_bytes between 1 and 8388608)
    or (kind = 'video' and mime_type in ('video/mp4', 'video/quicktime') and size_bytes between 1 and 104857600)
  )
);

create index store_product_media_product_idx on public.store_product_media (product_id, sort_order, created_at);

create table public.store_product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.store_products (id) on delete cascade,
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  price_fils integer check (price_fils is null or (price_fils >= 0 and price_fils <= 100000000000)),
  stock_qty integer not null default 0 check (stock_qty >= 0 and stock_qty <= 1000000),
  available boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (product_id, name)
);

create index store_product_variants_product_idx on public.store_product_variants (product_id, sort_order);

create table public.store_offers (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  template public.store_offer_template not null,
  title text not null check (char_length(btrim(title)) between 2 and 80),
  body text not null default '' check (char_length(body) <= 500),
  color text not null default '#0A84FF' check (color ~ '^#[0-9A-Fa-f]{6}$'),
  percent_off integer,
  amount_off_fils integer,
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at > starts_at),
  check (
    (template = 'percent' and percent_off between 1 and 90 and amount_off_fils is null)
    or (template = 'fixed' and amount_off_fils > 0 and percent_off is null)
    or (
      template = 'limited_time'
      and ends_at is not null
      and num_nonnulls(percent_off, amount_off_fils) = 1
      and (percent_off is null or percent_off between 1 and 90)
      and (amount_off_fils is null or amount_off_fils > 0)
    )
    or (
      template in ('featured', 'new_arrival', 'seasonal')
      and num_nonnulls(percent_off, amount_off_fils) = 1
      and (percent_off is null or percent_off between 1 and 90)
      and (amount_off_fils is null or amount_off_fils > 0)
    )
  )
);

create index store_offers_store_idx on public.store_offers (store_id, starts_at desc);

create table public.store_offer_products (
  offer_id uuid not null references public.store_offers (id) on delete cascade,
  product_id uuid not null references public.store_products (id) on delete cascade,
  primary key (offer_id, product_id)
);

create table public.store_orders (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete restrict,
  buyer_id uuid not null references public.profiles (id) on delete restrict,
  product_id uuid not null references public.store_products (id) on delete restrict,
  variant_id uuid references public.store_product_variants (id) on delete restrict,
  quantity integer not null check (quantity between 1 and 99),
  unit_price_fils integer not null check (unit_price_fils >= 0),
  currency text not null default 'KWD' check (currency = 'KWD'),
  status public.store_order_status not null default 'pending',
  note text not null default '' check (char_length(note) <= 1000),
  idempotency_key text not null check (char_length(idempotency_key) between 8 and 80),
  conversation_id uuid references public.conversations (id) on delete set null,
  payment_collected boolean not null default false check (payment_collected = false),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (buyer_id, idempotency_key)
);

create index store_orders_store_idx on public.store_orders (store_id, created_at desc);
create index store_orders_buyer_idx on public.store_orders (buyer_id, created_at desc);

create table public.store_product_stats (
  product_id uuid primary key references public.store_products (id) on delete cascade,
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  view_count integer not null default 0 check (view_count >= 0)
);

create index store_product_stats_store_idx on public.store_product_stats (store_id);

create table public.store_audit_logs (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  actor_id uuid,
  action text not null check (char_length(action) between 1 and 80),
  entity_type text,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index store_audit_logs_store_idx on public.store_audit_logs (store_id, created_at desc);

create table public.store_reports (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.digital_stores (id) on delete cascade,
  product_id uuid references public.store_products (id) on delete set null,
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null check (char_length(btrim(reason)) between 3 and 80),
  details text not null default '' check (char_length(details) <= 2000),
  status public.store_report_status not null default 'open',
  created_at timestamptz not null default now()
);

create unique index store_reports_open_key on public.store_reports (
  reporter_id,
  store_id,
  coalesce(product_id, '00000000-0000-0000-0000-000000000000'::uuid)
) where status = 'open';
create index store_reports_store_idx on public.store_reports (store_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create function private.is_store_owner(p_store_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.digital_stores s
    join public.profiles p on p.id = s.owner_id and p.status <> 'banned'
    where s.id = p_store_id and s.owner_id = auth.uid()
  )
$$;

create function private.store_audit(
  p_store_id uuid,
  p_action text,
  p_entity_type text,
  p_entity_id uuid,
  p_details jsonb
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.store_audit_logs (store_id, actor_id, action, entity_type, entity_id, details)
  values (p_store_id, auth.uid(), p_action, p_entity_type, p_entity_id, coalesce(p_details, '{}'::jsonb))
$$;

create function private.store_media_path_ok(p_store_id uuid, p_product_id uuid, p_path text, p_kind public.store_media_kind)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_path ~ (
    '^' || p_store_id::text || '/' || p_product_id::text || '/[A-Za-z0-9._-]{1,80}\.'
    || case when p_kind = 'image' then '(jpg|jpeg|png|webp)' else '(mp4|mov)' end || '$'
  )
$$;

create function private.assert_same_store_collection()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.collection_id is not null and not exists (
    select 1 from public.store_collections c
    where c.id = new.collection_id and c.store_id = new.store_id
  ) then
    raise exception 'collection_store_mismatch' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.assert_store_product_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.store_id is distinct from old.store_id and not private.is_admin() then
    raise exception 'store_product_move' using errcode = '42501';
  end if;
  if tg_op = 'DELETE' and exists (
    select 1 from public.store_orders o where o.product_id = old.id
  ) then
    raise exception 'product_has_orders' using errcode = '23514';
  end if;
  return coalesce(new, old);
end
$$;

create function private.assert_variant_store()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_store uuid;
begin
  select store_id into v_store from public.store_products where id = new.product_id;
  if v_store is null or v_store is distinct from new.store_id then
    raise exception 'variant_store_mismatch' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.assert_media_store()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_store uuid;
  v_bucket text;
begin
  select store_id into v_store from public.store_products where id = new.product_id;
  if v_store is null or v_store is distinct from new.store_id then
    raise exception 'media_store_mismatch' using errcode = '23514';
  end if;
  if not private.store_media_path_ok(new.store_id, new.product_id, new.storage_path, new.kind) then
    raise exception 'invalid_media_path' using errcode = '23514';
  end if;
  v_bucket := case when new.kind = 'image' then 'store-images' else 'store-videos' end;
  if not private.storage_object_exists(v_bucket, new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.assert_offer_product_store()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.store_offers o
    join public.store_products p on p.id = new.product_id
    where o.id = new.offer_id and o.store_id = p.store_id and p.deleted_at is null
  ) then
    raise exception 'offer_product_store' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.protect_digital_store()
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

create function private.protect_store_order()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.payment_collected := false;
  if tg_op = 'UPDATE' and not private.is_admin() then
    new.unit_price_fils := old.unit_price_fils;
    new.quantity := old.quantity;
    new.buyer_id := old.buyer_id;
    new.store_id := old.store_id;
    new.product_id := old.product_id;
    new.variant_id := old.variant_id;
    new.idempotency_key := old.idempotency_key;
    new.currency := old.currency;
  end if;
  return new;
end
$$;

create function private.store_reports_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.role() in ('anon', 'authenticated') and not private.is_admin() then
    new.reporter_id := auth.uid();
    new.status := 'open';
  end if;
  return new;
end
$$;

create trigger digital_stores_updated before update on public.digital_stores
  for each row execute function private.set_updated_at();
create trigger digital_stores_protect before insert or update on public.digital_stores
  for each row execute function private.protect_digital_store();
create trigger store_products_updated before update on public.store_products
  for each row execute function private.set_updated_at();
create trigger store_products_collection before insert or update on public.store_products
  for each row execute function private.assert_same_store_collection();
create trigger store_products_guard before update or delete on public.store_products
  for each row execute function private.assert_store_product_guard();
create trigger store_variants_store before insert or update on public.store_product_variants
  for each row execute function private.assert_variant_store();
create trigger store_media_store before insert or update on public.store_product_media
  for each row execute function private.assert_media_store();
create trigger store_offers_updated before update on public.store_offers
  for each row execute function private.set_updated_at();
create trigger store_offer_products_store before insert or update on public.store_offer_products
  for each row execute function private.assert_offer_product_store();
create trigger store_orders_updated before update on public.store_orders
  for each row execute function private.set_updated_at();
create trigger store_orders_protect before insert or update on public.store_orders
  for each row execute function private.protect_store_order();
create trigger store_audit_append_only before update or delete on public.store_audit_logs
  for each row execute function private.prevent_mutation();
create trigger store_reports_guard before insert on public.store_reports
  for each row execute function private.store_reports_guard();

-- ---------------------------------------------------------------------------
-- Commands
-- ---------------------------------------------------------------------------

create function public.admin_provision_digital_store(
  p_owner uuid,
  p_name text,
  p_description text default ''
)
returns table (store_id uuid, created boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_existing uuid;
  v_id uuid;
  v_slug text;
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if p_owner is null or not private.is_active_user(p_owner) then
    raise exception 'owner_not_available' using errcode = '23514';
  end if;
  if p_name is null or char_length(btrim(p_name)) < 2 or char_length(btrim(p_name)) > 80 then
    raise exception 'store_name_invalid' using errcode = '23514';
  end if;
  if p_description is not null and char_length(p_description) > 2000 then
    raise exception 'store_description_invalid' using errcode = '23514';
  end if;

  select s.id into v_existing from public.digital_stores s where s.owner_id = p_owner;
  if v_existing is not null then
    store_id := v_existing;
    created := false;
    return next;
    return;
  end if;

  v_slug := 'store-' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10);
  insert into public.digital_stores (owner_id, slug, name, description, created_by, status, is_open)
  values (p_owner, v_slug, btrim(p_name), coalesce(p_description, ''), auth.uid(), 'active', true)
  returning id into v_id;
  perform private.store_audit(v_id, 'store_provisioned', 'digital_store', v_id, jsonb_build_object('owner_id', p_owner));
  store_id := v_id;
  created := true;
  return next;
end
$$;

create function public.admin_assign_store_owner(p_store uuid, p_owner uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_previous uuid;
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if p_owner is null or not private.is_active_user(p_owner) then
    raise exception 'owner_not_available' using errcode = '23514';
  end if;
  if exists (
    select 1 from public.digital_stores s where s.owner_id = p_owner and s.id <> p_store
  ) then
    raise exception 'owner_already_has_store' using errcode = '23505';
  end if;
  select owner_id into v_previous from public.digital_stores where id = p_store;
  if v_previous is null then
    raise exception 'store_not_found' using errcode = '23514';
  end if;
  if v_previous = p_owner then
    return;
  end if;
  update public.digital_stores set owner_id = p_owner where id = p_store;
  perform private.store_audit(
    p_store, 'owner_assigned', 'digital_store', p_store,
    jsonb_build_object('from', v_previous, 'to', p_owner)
  );
end
$$;

create function public.admin_set_store_status(p_store uuid, p_status public.digital_store_status)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  update public.digital_stores set status = p_status where id = p_store;
  if not found then
    raise exception 'store_not_found' using errcode = '23514';
  end if;
  perform private.store_audit(p_store, 'status_changed', 'digital_store', p_store, jsonb_build_object('status', p_status));
end
$$;

create function public.admin_moderate_store_product(p_product uuid, p_status public.store_product_status)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_store uuid;
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  update public.store_products
  set status = p_status
  where id = p_product and deleted_at is null
  returning store_id into v_store;
  if v_store is null then
    raise exception 'product_not_found' using errcode = '23514';
  end if;
  perform private.store_audit(v_store, 'product_moderated', 'store_product', p_product, jsonb_build_object('status', p_status));
end
$$;

create function public.admin_review_store_report(p_report uuid, p_status public.store_report_status)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_store uuid;
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if p_status = 'open' then
    raise exception 'report_status_invalid' using errcode = '23514';
  end if;
  update public.store_reports set status = p_status where id = p_report returning store_id into v_store;
  if v_store is null then
    raise exception 'report_not_found' using errcode = '23514';
  end if;
  perform private.store_audit(v_store, 'report_reviewed', 'store_report', p_report, jsonb_build_object('status', p_status));
end
$$;

create function private.store_discounted_fils(p_price integer, p_product uuid, p_store uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select next_price
    from (
      select case
        when o.percent_off is not null then round(p_price * (100 - o.percent_off) / 100.0)::integer
        else greatest(p_price - o.amount_off_fils, 0)
      end as next_price
      from public.store_offers o
      join public.store_offer_products link on link.offer_id = o.id and link.product_id = p_product
      where o.store_id = p_store
        and o.starts_at <= now()
        and (o.ends_at is null or o.ends_at > now())
    ) priced
    order by next_price asc
    limit 1
  ), p_price)
$$;

create function public.place_store_order(
  p_product uuid,
  p_variant uuid,
  p_quantity integer,
  p_note text,
  p_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_product public.store_products;
  v_store public.digital_stores;
  v_variant public.store_product_variants;
  v_base integer;
  v_price integer;
  v_existing public.store_orders;
  v_order uuid;
  v_conversation public.conversations;
  v_conversation_id uuid;
  v_body text;
  v_has_variants boolean;
begin
  perform private.assert_active_user(v_uid);
  perform private.enforce_rate_limit('store_order', 20, interval '1 hour');
  if p_key is null or char_length(p_key) < 8 or char_length(p_key) > 80 then
    raise exception 'idempotency_key_invalid' using errcode = '23514';
  end if;
  if p_quantity is null or p_quantity < 1 or p_quantity > 99 then
    raise exception 'quantity_invalid' using errcode = '23514';
  end if;
  if p_note is not null and char_length(p_note) > 1000 then
    raise exception 'note_invalid' using errcode = '23514';
  end if;

  perform pg_advisory_xact_lock(hashtext('store-order'), hashtext(v_uid::text || ':' || p_key));
  select * into v_existing from public.store_orders where buyer_id = v_uid and idempotency_key = p_key;
  if v_existing.id is not null then
    return jsonb_build_object(
      'id', v_existing.id,
      'unit_price_fils', v_existing.unit_price_fils,
      'quantity', v_existing.quantity,
      'status', v_existing.status,
      'conversation_id', v_existing.conversation_id,
      'created', false,
      'payment_collected', false
    );
  end if;

  select * into v_product from public.store_products where id = p_product for update;
  if v_product.id is null or v_product.deleted_at is not null then
    raise exception 'product_not_found' using errcode = '23514';
  end if;
  select * into v_store from public.digital_stores where id = v_product.store_id for update;
  if v_store.status <> 'active' or not v_store.is_open then
    raise exception 'store_unavailable' using errcode = '23514';
  end if;
  if v_store.owner_id = v_uid then
    raise exception 'cannot_order_own_store' using errcode = '23514';
  end if;
  if v_product.status <> 'available' then
    raise exception 'product_unavailable' using errcode = '23514';
  end if;

  select exists (
    select 1 from public.store_product_variants where product_id = v_product.id
  ) into v_has_variants;

  v_base := v_product.price_fils;
  if v_has_variants then
    if p_variant is null then
      raise exception 'variant_required' using errcode = '23514';
    end if;
    select * into v_variant from public.store_product_variants where id = p_variant and product_id = v_product.id for update;
    if v_variant.id is null or not v_variant.available then
      raise exception 'variant_unavailable' using errcode = '23514';
    end if;
    if v_variant.stock_qty < p_quantity then
      raise exception 'insufficient_stock' using errcode = '23514';
    end if;
    if v_variant.price_fils is not null then
      v_base := v_variant.price_fils;
    end if;
    update public.store_product_variants set stock_qty = stock_qty - p_quantity where id = v_variant.id;
  else
    if p_variant is not null then
      raise exception 'variant_not_allowed' using errcode = '23514';
    end if;
    if v_product.stock_qty < p_quantity then
      raise exception 'insufficient_stock' using errcode = '23514';
    end if;
    update public.store_products set stock_qty = stock_qty - p_quantity where id = v_product.id;
  end if;

  v_price := private.store_discounted_fils(v_base, v_product.id, v_store.id);
  insert into public.store_orders (
    store_id, buyer_id, product_id, variant_id, quantity, unit_price_fils, note, idempotency_key
  ) values (
    v_store.id, v_uid, v_product.id, p_variant, p_quantity, v_price, coalesce(p_note, ''), p_key
  ) returning id into v_order;

  perform private.store_audit(
    v_store.id, 'order_placed', 'store_order', v_order,
    jsonb_build_object('product_id', v_product.id, 'quantity', p_quantity, 'unit_price_fils', v_price)
  );

  begin
    v_conversation := public.start_direct_conversation(v_store.owner_id, null);
    v_body := 'Purchase request: ' || v_product.title || ' × ' || p_quantity::text
      || ' at ' || trim(to_char(v_price / 1000.0, 'FM999999990.000')) || ' KWD each. '
      || 'طلب شراء. ALSOOR did not collect payment.';
    if coalesce(p_note, '') <> '' then
      v_body := v_body || E'\n' || left(p_note, 500);
    end if;
    insert into public.messages (conversation_id, sender_id, kind, body)
    values (v_conversation.id, v_uid, 'text', left(v_body, 4000));
    update public.store_orders set conversation_id = v_conversation.id where id = v_order;
    v_conversation_id := v_conversation.id;
  exception when others then
    v_conversation_id := null;
  end;

  return jsonb_build_object(
    'id', v_order,
    'unit_price_fils', v_price,
    'quantity', p_quantity,
    'status', 'pending',
    'conversation_id', v_conversation_id,
    'created', true,
    'payment_collected', false
  );
end
$$;

create function public.set_store_order_status(p_order uuid, p_status public.store_order_status)
returns public.store_order_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.store_orders;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  select * into v_order from public.store_orders where id = p_order for update;
  if v_order.id is null then
    raise exception 'order_not_found' using errcode = '23514';
  end if;
  if not private.is_store_owner(v_order.store_id) and not private.is_admin() then
    raise exception 'store_forbidden' using errcode = '42501';
  end if;
  if v_order.status = p_status then
    return v_order.status;
  end if;
  if not (
    (v_order.status = 'pending' and p_status in ('confirmed', 'cancelled'))
    or (v_order.status = 'confirmed' and p_status in ('completed', 'cancelled'))
  ) then
    raise exception 'order_transition_invalid' using errcode = '23514';
  end if;
  update public.store_orders set status = p_status where id = p_order;
  perform private.store_audit(
    v_order.store_id, 'order_status', 'store_order', p_order,
    jsonb_build_object('from', v_order.status, 'to', p_status)
  );
  return p_status;
end
$$;

create function public.record_store_product_view(p_product uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_store uuid;
begin
  perform private.enforce_rate_limit('store_product_view', 60, interval '10 minutes');
  select p.store_id into v_store
  from public.store_products p
  join public.digital_stores s on s.id = p.store_id
  where p.id = p_product
    and p.deleted_at is null
    and p.status <> 'archived'
    and s.status = 'active';
  if v_store is null then
    return;
  end if;
  insert into public.store_product_stats (product_id, store_id, view_count)
  values (p_product, v_store, 1)
  on conflict (product_id) do update
  set view_count = public.store_product_stats.view_count + 1;
end
$$;

create function public.owner_bulk_store_products(p_ids uuid[], p_action text)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_store uuid;
  v_count integer := 0;
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_ids is null or cardinality(p_ids) < 1 or cardinality(p_ids) > 50 then
    raise exception 'bulk_size_invalid' using errcode = '23514';
  end if;
  if p_action not in ('archive', 'available', 'unavailable', 'feature', 'unfeature', 'delete') then
    raise exception 'bulk_action_invalid' using errcode = '23514';
  end if;
  if (
    select count(distinct store_id) from public.store_products where id = any (p_ids)
  ) <> 1 then
    raise exception 'bulk_store_mismatch' using errcode = '23514';
  end if;
  select store_id into v_store from public.store_products where id = any (p_ids) limit 1;
  if not private.is_store_owner(v_store) and not private.is_admin() then
    raise exception 'store_forbidden' using errcode = '42501';
  end if;

  if p_action = 'delete' then
    foreach v_id in array p_ids loop
      if exists (select 1 from public.store_orders o where o.product_id = v_id) then
        update public.store_products
        set deleted_at = now(), status = 'archived'
        where id = v_id and store_id = v_store and deleted_at is null;
      else
        delete from public.store_products where id = v_id and store_id = v_store;
      end if;
      v_count := v_count + 1;
    end loop;
  else
    update public.store_products
    set status = case p_action
          when 'archive' then 'archived'::public.store_product_status
          when 'available' then 'available'::public.store_product_status
          when 'unavailable' then 'unavailable'::public.store_product_status
          else status
        end,
        featured = case p_action
          when 'feature' then true
          when 'unfeature' then false
          else featured
        end
    where id = any (p_ids) and store_id = v_store and deleted_at is null;
    get diagnostics v_count = row_count;
  end if;

  perform private.store_audit(
    v_store, 'products_bulk', 'store_product', null,
    jsonb_build_object('action', p_action, 'count', v_count)
  );
  return v_count;
end
$$;

create function public.store_dashboard_summary(p_store uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.is_store_owner(p_store) and not private.is_admin() then
    raise exception 'store_forbidden' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'products', (select count(*) from public.store_products p where p.store_id = p_store and p.deleted_at is null),
    'views', coalesce((select sum(view_count) from public.store_product_stats where store_id = p_store), 0),
    'pending', (select count(*) from public.store_orders o where o.store_id = p_store and o.status = 'pending'),
    'confirmed', (select count(*) from public.store_orders o where o.store_id = p_store and o.status = 'confirmed'),
    'cancelled', (select count(*) from public.store_orders o where o.store_id = p_store and o.status = 'cancelled'),
    'completed', (select count(*) from public.store_orders o where o.store_id = p_store and o.status = 'completed'),
    'completed_request_fils', coalesce((
      select sum(unit_price_fils * quantity)::bigint
      from public.store_orders o
      where o.store_id = p_store and o.status = 'completed'
    ), 0),
    'payment_collected', false
  );
end
$$;

revoke all on function private.is_store_owner(uuid) from public;
grant execute on function private.is_store_owner(uuid) to anon, authenticated;
revoke all on function private.store_audit(uuid, text, text, uuid, jsonb) from public, anon, authenticated;
revoke all on function private.store_media_path_ok(uuid, uuid, text, public.store_media_kind) from public, anon, authenticated;
revoke all on function private.assert_same_store_collection() from public, anon, authenticated;
revoke all on function private.assert_store_product_guard() from public, anon, authenticated;
revoke all on function private.assert_variant_store() from public, anon, authenticated;
revoke all on function private.assert_media_store() from public, anon, authenticated;
revoke all on function private.assert_offer_product_store() from public, anon, authenticated;
revoke all on function private.protect_digital_store() from public, anon, authenticated;
revoke all on function private.protect_store_order() from public, anon, authenticated;
revoke all on function private.store_reports_guard() from public, anon, authenticated;
revoke all on function private.store_discounted_fils(integer, uuid, uuid) from public, anon, authenticated;

revoke all on function public.admin_provision_digital_store(uuid, text, text) from public;
revoke all on function public.admin_assign_store_owner(uuid, uuid) from public;
revoke all on function public.admin_set_store_status(uuid, public.digital_store_status) from public;
revoke all on function public.admin_moderate_store_product(uuid, public.store_product_status) from public;
revoke all on function public.admin_review_store_report(uuid, public.store_report_status) from public;
revoke all on function public.place_store_order(uuid, uuid, integer, text, text) from public;
revoke all on function public.set_store_order_status(uuid, public.store_order_status) from public;
revoke all on function public.record_store_product_view(uuid) from public;
revoke all on function public.owner_bulk_store_products(uuid[], text) from public;
revoke all on function public.store_dashboard_summary(uuid) from public;

grant execute on function public.admin_provision_digital_store(uuid, text, text) to authenticated;
grant execute on function public.admin_assign_store_owner(uuid, uuid) to authenticated;
grant execute on function public.admin_set_store_status(uuid, public.digital_store_status) to authenticated;
grant execute on function public.admin_moderate_store_product(uuid, public.store_product_status) to authenticated;
grant execute on function public.admin_review_store_report(uuid, public.store_report_status) to authenticated;
grant execute on function public.place_store_order(uuid, uuid, integer, text, text) to authenticated;
grant execute on function public.set_store_order_status(uuid, public.store_order_status) to authenticated;
grant execute on function public.record_store_product_view(uuid) to anon, authenticated;
grant execute on function public.owner_bulk_store_products(uuid[], text) to authenticated;
grant execute on function public.store_dashboard_summary(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------

alter table public.digital_stores enable row level security;
alter table public.store_collections enable row level security;
alter table public.store_products enable row level security;
alter table public.store_product_media enable row level security;
alter table public.store_product_variants enable row level security;
alter table public.store_offers enable row level security;
alter table public.store_offer_products enable row level security;
alter table public.store_orders enable row level security;
alter table public.store_product_stats enable row level security;
alter table public.store_audit_logs enable row level security;
alter table public.store_reports enable row level security;

revoke all on public.digital_stores from anon, authenticated;
revoke all on public.store_collections from anon, authenticated;
revoke all on public.store_products from anon, authenticated;
revoke all on public.store_product_media from anon, authenticated;
revoke all on public.store_product_variants from anon, authenticated;
revoke all on public.store_offers from anon, authenticated;
revoke all on public.store_offer_products from anon, authenticated;
revoke all on public.store_orders from anon, authenticated;
revoke all on public.store_product_stats from anon, authenticated;
revoke all on public.store_audit_logs from anon, authenticated;
revoke all on public.store_reports from anon, authenticated;

grant select on public.digital_stores to anon, authenticated;
grant update (slug, name, description, theme_color, logo_path, banner_path, phone, email, contact_note, is_open)
  on public.digital_stores to authenticated;
grant select, insert, update, delete on public.store_collections to authenticated;
grant select on public.store_collections to anon;
grant select, insert, update, delete on public.store_products to authenticated;
grant select on public.store_products to anon;
grant select, insert, delete on public.store_product_media to authenticated;
grant select on public.store_product_media to anon;
grant select, insert, update, delete on public.store_product_variants to authenticated;
grant select on public.store_product_variants to anon;
grant select, insert, update, delete on public.store_offers to authenticated;
grant select on public.store_offers to anon;
grant select, insert, delete on public.store_offer_products to authenticated;
grant select on public.store_offer_products to anon;
grant select on public.store_orders to authenticated;
grant select on public.store_product_stats to anon, authenticated;
grant select on public.store_audit_logs to authenticated;
grant select, insert on public.store_reports to authenticated;
grant update (status) on public.store_reports to authenticated;

create policy digital_stores_read on public.digital_stores for select
  to anon, authenticated
  using (
    status = 'active'
    or private.is_store_owner(id)
    or (select private.is_admin())
  );

create policy digital_stores_update on public.digital_stores for update
  to authenticated
  using (private.is_store_owner(id) or (select private.is_admin()))
  with check (private.is_store_owner(id) or (select private.is_admin()));

create policy store_collections_read on public.store_collections for select
  to anon, authenticated
  using (
    private.is_store_owner(store_id)
    or (select private.is_admin())
    or exists (
      select 1 from public.digital_stores s
      where s.id = store_id and s.status = 'active'
    )
  );
create policy store_collections_write on public.store_collections for all
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()))
  with check (private.is_store_owner(store_id) or (select private.is_admin()));

create policy store_products_read on public.store_products for select
  to anon, authenticated
  using (
    (select private.is_admin())
    or private.is_store_owner(store_id)
    or (
      deleted_at is null
      and status <> 'archived'
      and exists (
        select 1 from public.digital_stores s
        where s.id = store_id and s.status = 'active'
      )
    )
  );
create policy store_products_insert on public.store_products for insert
  to authenticated
  with check (private.is_store_owner(store_id) or (select private.is_admin()));
create policy store_products_update on public.store_products for update
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()))
  with check (private.is_store_owner(store_id) or (select private.is_admin()));
create policy store_products_delete on public.store_products for delete
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()));

create policy store_media_read on public.store_product_media for select
  to anon, authenticated
  using (
    (select private.is_admin())
    or private.is_store_owner(store_id)
    or exists (
      select 1
      from public.store_products p
      join public.digital_stores s on s.id = p.store_id
      where p.id = product_id
        and p.deleted_at is null
        and p.status <> 'archived'
        and s.status = 'active'
    )
  );
create policy store_media_write on public.store_product_media for insert
  to authenticated
  with check (private.is_store_owner(store_id) or (select private.is_admin()));
create policy store_media_delete on public.store_product_media for delete
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()));

create policy store_variants_read on public.store_product_variants for select
  to anon, authenticated
  using (
    (select private.is_admin())
    or private.is_store_owner(store_id)
    or exists (
      select 1
      from public.store_products p
      join public.digital_stores s on s.id = p.store_id
      where p.id = product_id
        and p.deleted_at is null
        and p.status <> 'archived'
        and s.status = 'active'
    )
  );
create policy store_variants_write on public.store_product_variants for all
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()))
  with check (private.is_store_owner(store_id) or (select private.is_admin()));

create policy store_offers_read on public.store_offers for select
  to anon, authenticated
  using (
    private.is_store_owner(store_id)
    or (select private.is_admin())
    or exists (
      select 1 from public.digital_stores s
      where s.id = store_id and s.status = 'active'
    )
  );
create policy store_offers_write on public.store_offers for all
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()))
  with check (private.is_store_owner(store_id) or (select private.is_admin()));

create policy store_offer_products_read on public.store_offer_products for select
  to anon, authenticated
  using (
    exists (
      select 1 from public.store_offers o
      where o.id = offer_id
        and (
          private.is_store_owner(o.store_id)
          or (select private.is_admin())
          or exists (
            select 1 from public.digital_stores s
            where s.id = o.store_id and s.status = 'active'
          )
        )
    )
  );
create policy store_offer_products_write on public.store_offer_products for all
  to authenticated
  using (
    exists (
      select 1 from public.store_offers o
      where o.id = offer_id and (private.is_store_owner(o.store_id) or (select private.is_admin()))
    )
  )
  with check (
    exists (
      select 1 from public.store_offers o
      where o.id = offer_id and (private.is_store_owner(o.store_id) or (select private.is_admin()))
    )
  );

create policy store_orders_read on public.store_orders for select
  to authenticated
  using (
    buyer_id = (select auth.uid())
    or private.is_store_owner(store_id)
    or (select private.is_admin())
  );

create policy store_stats_read on public.store_product_stats for select
  to anon, authenticated
  using (
    private.is_store_owner(store_id)
    or (select private.is_admin())
    or exists (
      select 1
      from public.store_products p
      join public.digital_stores s on s.id = p.store_id
      where p.id = product_id
        and p.deleted_at is null
        and p.status <> 'archived'
        and s.status = 'active'
    )
  );

create policy store_audit_read on public.store_audit_logs for select
  to authenticated
  using (private.is_store_owner(store_id) or (select private.is_admin()));

create policy store_reports_read on public.store_reports for select
  to authenticated
  using (
    reporter_id = (select auth.uid())
    or private.is_store_owner(store_id)
    or (select private.is_admin())
  );
create policy store_reports_insert on public.store_reports for insert
  to authenticated
  with check (
    reporter_id = (select auth.uid())
    and exists (select 1 from public.digital_stores s where s.id = store_id and s.status = 'active')
  );
create policy store_reports_review on public.store_reports for update
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

-- ---------------------------------------------------------------------------
-- Storage
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('store-images', 'store-images', true, 8388608, array['image/jpeg', 'image/png', 'image/webp']),
  ('store-videos', 'store-videos', true, 104857600, array['video/mp4', 'video/quicktime'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "4sale store images read" on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'store-images');
create policy "4sale store images insert" on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'store-images'
    and (
      private.is_store_owner(private.try_uuid(private.path_segment(name, 1)))
      or (select private.is_admin())
    )
  );
create policy "4sale store images delete" on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'store-images'
    and (
      private.is_store_owner(private.try_uuid(private.path_segment(name, 1)))
      or (select private.is_admin())
    )
  );

create policy "4sale store videos read" on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'store-videos');
create policy "4sale store videos insert" on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'store-videos'
    and (
      private.is_store_owner(private.try_uuid(private.path_segment(name, 1)))
      or (select private.is_admin())
    )
  );
create policy "4sale store videos delete" on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'store-videos'
    and (
      private.is_store_owner(private.try_uuid(private.path_segment(name, 1)))
      or (select private.is_admin())
    )
  );
