-- One user may own any number of dealerships, agencies, and rental offices.
-- owner_id stays a foreign key to public.profiles (id).
-- Existing rows, owner ids, slugs, listings, and media are not rewritten.
-- Not applied from the app. Do not run supabase db push from this change.

alter table public.car_businesses
  drop constraint if exists car_businesses_owner_id_key;

create index if not exists car_businesses_owner_idx
  on public.car_businesses (owner_id, created_at desc);

create or replace function private.car_business_id_for_owner(p_owner uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select id
  from public.car_businesses
  where owner_id = p_owner
  order by created_at
  limit 1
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

create or replace function private.guard_car_business()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.user_status;
  v_slug text;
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
    loop
      v_slug := 'cb-' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 20);
      exit when not exists (
        select 1 from public.car_businesses where slug = v_slug
      );
    end loop;
    new.slug := v_slug;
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

-- Logo access follows the business id in the path, for every business the
-- same owner has. A second business does not grant access to the first.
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
