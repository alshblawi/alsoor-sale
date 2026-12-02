-- Administrators can hide a car business and later restore the same row.
-- Listings, listing media, storage files, and the owner account are not
-- touched. The unique owner constraint stays, so removal does not free the
-- slot and restoration cannot insert a second business.
-- Not applied from the app. Do not run supabase db push from this change.

alter table public.car_businesses
  add column if not exists deleted_at timestamptz;

comment on column public.car_businesses.deleted_at is
  'Administrator removal. Null means the business is still in use.';

create or replace function public.admin_delete_car_business(p_id uuid)
returns public.car_businesses
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.car_businesses;
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  select * into v_row
  from public.car_businesses
  where id = p_id;
  if v_row.id is null then
    raise exception 'car_business_not_found' using errcode = 'PT404';
  end if;
  if v_row.deleted_at is null then
    update public.car_businesses
    set deleted_at = now()
    where id = p_id
    returning * into v_row;
  end if;
  return v_row;
end
$$;

create or replace function public.admin_restore_car_business(p_id uuid)
returns public.car_businesses
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.car_businesses;
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  select * into v_row
  from public.car_businesses
  where id = p_id;
  if v_row.id is null then
    raise exception 'car_business_not_found' using errcode = 'PT404';
  end if;
  if v_row.deleted_at is not null then
    update public.car_businesses
    set deleted_at = null
    where id = p_id
    returning * into v_row;
  end if;
  return v_row;
end
$$;

revoke all on function public.admin_delete_car_business(uuid) from public, anon;
revoke all on function public.admin_restore_car_business(uuid) from public, anon;
grant execute on function public.admin_delete_car_business(uuid) to authenticated;
grant execute on function public.admin_restore_car_business(uuid) to authenticated;

drop policy if exists "public car businesses" on public.car_businesses;
create policy "public car businesses"
  on public.car_businesses for select
  to anon, authenticated
  using (
    deleted_at is null
    and status = 'active'
    and (
      kind in ('dealership', 'rental')
      or (kind = 'agency' and approval_status = 'approved')
    )
  );

drop policy if exists "owners and admin read car businesses" on public.car_businesses;
create policy "owners and admin read car businesses"
  on public.car_businesses for select
  to authenticated
  using (
    (select private.is_admin())
    or (
      deleted_at is null
      and owner_id = (select auth.uid())
    )
  );

drop policy if exists "owners update their car business" on public.car_businesses;
create policy "owners update their car business"
  on public.car_businesses for update
  to authenticated
  using (
    (select private.is_admin())
    or (
      deleted_at is null
      and owner_id = (select auth.uid())
    )
  )
  with check (
    (select private.is_admin())
    or (
      deleted_at is null
      and owner_id = (select auth.uid())
    )
  );

grant update (updated_at) on public.car_businesses to authenticated;
