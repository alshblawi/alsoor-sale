-- One car business per user: a dealership, an agency, or a rental office.
-- Location, owner logo updates, and reactivation stay additive.
-- Does not delete rows, drop the owner unique constraint, or make
-- listings.category_id nullable. Not applied from the app.

alter table public.car_businesses
  add column if not exists location text;

alter table public.car_businesses
  drop constraint if exists car_businesses_location_check;

alter table public.car_businesses
  add constraint car_businesses_location_check
  check (location is null or char_length(btrim(location)) between 1 and 160);

create or replace function private.guard_car_business()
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
    if exists (
      select 1 from public.car_businesses
      where owner_id = new.owner_id
    ) then
      raise exception 'car_business_exists' using errcode = '23505';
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
    if new.owner_id is distinct from old.owner_id and exists (
      select 1 from public.car_businesses
      where owner_id = new.owner_id
        and id <> old.id
    ) then
      raise exception 'car_business_exists' using errcode = '23505';
    end if;
    if new.kind = 'agency' and new.approval_status = 'not_required' then
      new.approval_status := 'pending';
      new.approved_at := null;
    elsif new.kind in ('dealership', 'rental') then
      new.approval_status := 'not_required';
      if new.approved_at is null then
        new.approved_at := now();
      end if;
    end if;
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

create or replace function private.guard_listing_car_business()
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

create or replace function private.owns_car_business_object(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.car_businesses as business
    where business.owner_id = (select auth.uid())
      and p_name like ('car-businesses/' || business.id::text || '/%')
  );
$$;

revoke all on function private.owns_car_business_object(text) from public;
grant execute on function private.owns_car_business_object(text) to authenticated;

drop policy if exists "car business logos insert" on storage.objects;
drop policy if exists "car business logos update" on storage.objects;
drop policy if exists "car business logos delete" on storage.objects;

create policy "car business logos insert" on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'store-images'
    and name like 'car-businesses/%'
    and (
      (select private.is_admin())
      or private.owns_car_business_object(name)
    )
  );

create policy "car business logos update" on storage.objects for update
  to authenticated
  using (
    bucket_id = 'store-images'
    and name like 'car-businesses/%'
    and (
      (select private.is_admin())
      or private.owns_car_business_object(name)
    )
  );

create policy "car business logos delete" on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'store-images'
    and name like 'car-businesses/%'
    and (
      (select private.is_admin())
      or private.owns_car_business_object(name)
    )
  );

create or replace function public.admin_review_car_business(p_id uuid, p_decision text)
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
  elsif p_decision = 'active' then
    update public.car_businesses
    set status = 'active'
    where id = p_id;
  else
    raise exception 'invalid_decision' using errcode = '22023';
  end if;
  if not found then
    raise exception 'car_business_not_found' using errcode = 'PT404';
  end if;
end
$$;

grant insert (location) on public.car_businesses to authenticated;
grant update (location) on public.car_businesses to authenticated;
-- Kind stays locked for owners inside private.guard_car_business.
-- Administrators are the only role that update can change it.
grant update (kind) on public.car_businesses to authenticated;
