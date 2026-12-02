-- Car dealerships, official agencies, and rental offices. Additive. Do not
-- apply this file to production from the app or a script. Existing listings,
-- categories, users, and companies are left in place.
--
-- Only an administrator can create a business or assign its owner. The owner
-- can be any active registered profile. Dealerships and rental offices are
-- public when active. Agencies stay out of the public directory until an
-- administrator approves them. Cars stay on the existing listings table and
-- are linked with listings.car_business_id. Unlinked listings are not copied
-- and are not assigned to an office automatically.

create type public.car_business_kind as enum ('dealership', 'agency', 'rental');
create type public.car_business_status as enum ('active', 'suspended');
create type public.car_business_approval as enum (
  'not_required', 'pending', 'approved', 'rejected'
);

create table public.car_businesses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references public.profiles (id) on delete restrict,
  kind public.car_business_kind not null,
  slug text not null unique check (
    slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) between 3 and 60
  ),
  name text not null check (char_length(btrim(name)) between 2 and 80),
  description text not null default '' check (char_length(description) <= 2000),
  logo_path text,
  phone text check (phone is null or phone ~ '^\+[1-9][0-9]{6,14}$'),
  status public.car_business_status not null default 'active',
  approval_status public.car_business_approval not null default 'not_required',
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (
    (kind in ('dealership', 'rental') and approval_status = 'not_required' and approved_at is not null)
    or (kind = 'agency' and approval_status in ('pending', 'approved', 'rejected'))
  ),
  check (approval_status <> 'approved' or approved_at is not null),
  check (
    logo_path is null
    or logo_path like ('car-businesses/' || id::text || '/%')
  )
);

create index car_businesses_dealership_name_idx
  on public.car_businesses (lower(name))
  where kind = 'dealership' and status = 'active';
create index car_businesses_agency_name_idx
  on public.car_businesses (lower(name))
  where kind = 'agency' and status = 'active' and approval_status = 'approved';
create index car_businesses_rental_name_idx
  on public.car_businesses (lower(name))
  where kind = 'rental' and status = 'active';

alter table public.listings
  add column if not exists car_business_id uuid references public.car_businesses (id) on delete set null;

create index if not exists listings_car_business_idx
  on public.listings (car_business_id, created_at desc)
  where car_business_id is not null;

create function private.car_business_id_for_owner(p_owner uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select id from public.car_businesses where owner_id = p_owner
$$;

revoke all on function private.car_business_id_for_owner(uuid) from public;
grant execute on function private.car_business_id_for_owner(uuid) to authenticated;

create function private.guard_car_business()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.user_status;
begin
  if tg_op = 'INSERT' then
    if not private.is_admin() then
      raise exception 'admin_required' using errcode = '42501';
    end if;
    select status into v_status
    from public.profiles
    where id = new.owner_id;
    if v_status is distinct from 'active' then
      raise exception 'owner_unavailable' using errcode = '42501';
    end if;
    new.slug := 'cb-' || substr(replace(new.owner_id::text, '-', ''), 1, 20);
    new.status := 'active';
    if new.kind = 'agency' then
      new.approval_status := 'pending';
      new.approved_at := null;
    else
      new.approval_status := 'not_required';
      new.approved_at := now();
    end if;
    return new;
  end if;

  if private.is_admin() then
    return new;
  end if;

  new.owner_id := old.owner_id;
  new.kind := old.kind;
  new.slug := old.slug;
  new.status := old.status;
  if old.kind = 'agency' and old.approval_status = 'rejected' then
    new.approval_status := 'pending';
    new.approved_at := null;
  else
    new.approval_status := old.approval_status;
    new.approved_at := old.approved_at;
  end if;
  return new;
end
$$;

create trigger car_businesses_guard
  before insert or update on public.car_businesses
  for each row execute function private.guard_car_business();

create trigger car_businesses_touch
  before update on public.car_businesses
  for each row execute function private.set_updated_at();

create function private.guard_listing_car_business()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_kind public.car_business_kind;
  v_slug text;
begin
  if new.car_business_id is null then
    return new;
  end if;
  select owner_id, kind into v_owner, v_kind
  from public.car_businesses
  where id = new.car_business_id;
  if v_owner is null or v_owner is distinct from new.owner_id then
    raise exception 'car_business_forbidden' using errcode = '42501';
  end if;
  select slug into v_slug from public.categories where id = new.category_id;
  if v_kind = 'rental' and v_slug = 'vehicles-rentals' then
    return new;
  end if;
  if v_kind in ('dealership', 'agency') and v_slug in (
    'vehicles-new-cars',
    'vehicles-used-cars',
    'vehicles-classic-cars',
    'vehicles-scrap-cars'
  ) then
    return new;
  end if;
  raise exception 'car_business_category' using errcode = '23514';
end
$$;

create trigger listings_car_business_guard
  before insert or update on public.listings
  for each row execute function private.guard_listing_car_business();

create function public.admin_review_car_business(p_id uuid, p_decision text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if p_decision = 'approved' then
    update public.car_businesses
    set approval_status = 'approved',
        approved_at = now(),
        status = 'active'
    where id = p_id and kind = 'agency';
  elsif p_decision = 'rejected' then
    update public.car_businesses
    set approval_status = 'rejected',
        approved_at = null
    where id = p_id and kind = 'agency';
  elsif p_decision = 'suspended' then
    update public.car_businesses
    set status = 'suspended'
    where id = p_id;
  else
    raise exception 'invalid_decision' using errcode = '22023';
  end if;
  if not found then
    raise exception 'car_business_not_found' using errcode = 'PT404';
  end if;
end
$$;

revoke all on function public.admin_review_car_business(uuid, text) from public, anon;
grant execute on function public.admin_review_car_business(uuid, text) to authenticated;

alter table public.car_businesses enable row level security;

create policy "public car businesses"
  on public.car_businesses for select
  to anon, authenticated
  using (
    status = 'active'
    and (
      kind in ('dealership', 'rental')
      or (kind = 'agency' and approval_status = 'approved')
    )
  );

create policy "owners and admin read car businesses"
  on public.car_businesses for select
  to authenticated
  using (owner_id = (select auth.uid()) or (select private.is_admin()));

create policy "admins create a car business"
  on public.car_businesses for insert
  to authenticated
  with check ((select private.is_admin()));

create policy "owners update their car business"
  on public.car_businesses for update
  to authenticated
  using (owner_id = (select auth.uid()) or (select private.is_admin()))
  with check (
    (select private.is_admin())
    or (
      owner_id = (select auth.uid())
      and owner_id is not distinct from (
        select current.owner_id from public.car_businesses as current where current.id = id
      )
      and status is not distinct from (
        select current.status from public.car_businesses as current where current.id = id
      )
      and approval_status is not distinct from (
        select current.approval_status from public.car_businesses as current where current.id = id
      )
      and kind is not distinct from (
        select current.kind from public.car_businesses as current where current.id = id
      )
    )
  );

grant select on public.car_businesses to anon, authenticated;
grant insert (
  owner_id, kind, slug, name, description, logo_path, phone
) on public.car_businesses to authenticated;
grant update (
  owner_id, name, description, logo_path, phone, status, approval_status, approved_at
) on public.car_businesses to authenticated;

grant insert (car_business_id) on public.listings to authenticated;
grant update (car_business_id) on public.listings to authenticated;

create policy "car business logos read" on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'store-images' and name like 'car-businesses/%');

create policy "car business logos insert" on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'store-images'
    and name like 'car-businesses/%'
    and (
      (select private.is_admin())
      or (
        private.car_business_id_for_owner((select auth.uid())) is not null
        and name like (
          'car-businesses/'
          || private.car_business_id_for_owner((select auth.uid()))::text
          || '/%'
        )
      )
    )
  );

create policy "car business logos update" on storage.objects for update
  to authenticated
  using (
    bucket_id = 'store-images'
    and name like 'car-businesses/%'
    and (
      (select private.is_admin())
      or (
        private.car_business_id_for_owner((select auth.uid())) is not null
        and name like (
          'car-businesses/'
          || private.car_business_id_for_owner((select auth.uid()))::text
          || '/%'
        )
      )
    )
  );

create policy "car business logos delete" on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'store-images'
    and name like 'car-businesses/%'
    and (
      (select private.is_admin())
      or (
        private.car_business_id_for_owner((select auth.uid())) is not null
        and name like (
          'car-businesses/'
          || private.car_business_id_for_owner((select auth.uid()))::text
          || '/%'
        )
      )
    )
  );
