-- Rename Car Rentals, merge Paint Protection into Tinting & Protection,
-- and make sure rental offices stay valid if an earlier car-business
-- migration was applied without the rental kind. Listings, media, and
-- sellers are kept. The old category row is hidden only after its listings
-- have moved. Do not apply this file to production from the app or a script.

update public.categories
set name_en = 'Car Rentals',
    name_ar = 'تأجير السيارات'
where slug = 'vehicles-rentals';

update public.categories
set name_en = 'Tinting & Protection',
    name_ar = 'تظليل وحماية'
where slug = 'vehicles-tinting';

do $$
declare
  v_tint uuid;
  v_paint uuid;
begin
  select id into v_tint from public.categories where slug = 'vehicles-tinting';
  select id into v_paint from public.categories where slug = 'vehicles-paint-protection';
  if v_tint is null or v_paint is null or v_tint = v_paint then
    return;
  end if;

  update public.listings
  set category_id = v_tint
  where category_id = v_paint;

  if to_regclass('public.buyer_requests') is not null then
    update public.buyer_requests
    set category_id = v_tint
    where category_id = v_paint;
    update public.buyer_requests
    set subcategory_id = v_tint
    where subcategory_id = v_paint;
  end if;

  if to_regclass('public.banners') is not null then
    update public.banners
    set target_category_ids = array_replace(target_category_ids, v_paint, v_tint)
    where v_paint = any (target_category_ids);
    update public.banners
    set link_value = v_tint::text
    where link_type = 'category' and link_value = v_paint::text;
  end if;

  if exists (
    select 1 from public.listings where category_id = v_paint
  ) then
    raise exception 'paint_protection_listings_remain' using errcode = '23514';
  end if;

  update public.categories
  set is_active = false
  where id = v_paint;
end
$$;

update public.category_attributes
set is_required = false
where category_id = (
  select id from public.categories where slug = 'vehicles-rentals'
);

do $$
begin
  if exists (
    select 1
    from pg_type t
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public' and t.typname = 'car_business_kind'
  ) and not exists (
    select 1
    from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public'
      and t.typname = 'car_business_kind'
      and e.enumlabel = 'rental'
  ) then
    alter type public.car_business_kind add value 'rental';
  end if;
end
$$;
