-- Vehicle category groups. Runs against the local validation database only.
begin;

select tests.set_id('seller', tests.create_user('vehicle-groups@example.com', 'Seller'));
select tests.set_id('vehicles', (select id from public.categories where slug = 'vehicles' and parent_id is null));
select tests.set_id('cars', (select id from public.categories where slug = 'vehicles-cars'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('sa', (select id from public.countries where code = 'SA'));

select tests.eq((select count(*)::integer from public.categories where parent_id is null), 15,
  'the original parent categories stay in place');
select tests.eq((select name_en from public.categories where id = tests.id('vehicles')), 'Vehicles',
  'the vehicles parent keeps its name');
select tests.eq((
  select count(*)::integer from public.categories
  where slug in (
    'vehicles-new-cars', 'vehicles-used-cars', 'vehicles-classic-cars', 'vehicles-scrap-cars',
    'vehicles-wanted-cars', 'vehicles-jet-skis', 'vehicles-heavy-equipment', 'vehicles-food-trucks',
    'vehicles-accessories', 'vehicles-equipment', 'vehicles-rentals', 'vehicles-engine-services',
    'vehicles-mechanical-repairs', 'vehicles-electrical-repairs', 'vehicles-remote-programming',
    'vehicles-detailing', 'vehicles-tinting', 'vehicles-paint-protection', 'vehicles-towing',
    'vehicles-insurance', 'vehicles-shipping', 'vehicles-driving-schools', 'vehicles-boat-services',
    'vehicles-services-other'
  )
), 24, 'all 24 new vehicle groups exist once');
select tests.eq((
  select count(*)::integer from public.categories child
  join public.categories parent on parent.id = child.parent_id
  where parent.id = tests.id('vehicles')
    and child.slug like 'vehicles-%'
), 29, 'every vehicle group hangs from the one vehicles parent');
select tests.ok((
  select bool_and(sort_order between 6 and 29)
  from public.categories
  where slug in ('vehicles-new-cars', 'vehicles-services-other')
), 'new groups use sort positions after the original five');
select tests.eq((select sort_order from public.categories where slug = 'vehicles-cars'), 1::smallint,
  'the original cars group keeps its sort position');

select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'vehicles-new-cars' and attribute.is_required and attribute.key in ('make', 'model', 'year')
), 0, 'new car sales keep brand, model, and year optional');
select tests.eq((
  select count(*)::integer from public.category_attributes new_attribute
  join public.categories new_category on new_category.id = new_attribute.category_id
  join public.category_attributes source
    on source.key = new_attribute.key
   and source.category_id = tests.id('cars')
  where new_category.slug in (
    'vehicles-new-cars', 'vehicles-used-cars', 'vehicles-classic-cars', 'vehicles-scrap-cars'
  )
), 124, 'each car-sale group copies the full cars attribute catalog');
select tests.ok((
  select bool_and(not attribute.is_required)
  from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug in ('vehicles-motorcycles', 'vehicles-trucks')
    and attribute.key in ('make', 'model', 'year')
), 'motorcycles and trucks keep brand, model, and year optional');
select tests.ok((
  select bool_and(not attribute.is_required)
  from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug in ('vehicles-boats', 'vehicles-parts')
    and attribute.key in ('make', 'model', 'year')
), 'boats and spare parts no longer require brand, model, or year');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug in (
    'vehicles-wanted-cars', 'vehicles-heavy-equipment', 'vehicles-accessories',
    'vehicles-equipment', 'vehicles-rentals', 'vehicles-engine-services',
    'vehicles-services-other', 'vehicles-jet-skis', 'vehicles-food-trucks'
  )
), 0, 'services, rentals, wanted ads, and the other new non-car groups have no required vehicle fields');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'services-cleaning'
    and attribute.key in ('make', 'model', 'year', 'mileage_km', 'manufacturer_origin')
), 0, 'a non-vehicle category does not gain vehicle attributes');

select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-new-cars'),
       '{"make":"Toyota","model":"Camry"}'::jsonb, true) $$,
  'publishing a new car no longer requires the year');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-classic-cars'),
       '{"make":"Mercedes","model":"280","year":1972,"origin":["de","us"]}'::jsonb, true) $$,
  'a classic car accepts its required fields and more than one manufacturer origin');
select tests.throws(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-scrap-cars'),
       '{"make":"Toyota","model":"Camry","year":2001,"origin":["zz"]}'::jsonb, false) $$,
  'an unknown manufacturer origin is rejected', '23514');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-motorcycles'),
       '{"make":"Honda","model":"CBR"}'::jsonb, true) $$,
  'a motorcycle can omit the year');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-parts'),
       '{}'::jsonb, true) $$,
  'spare parts publish without brand, model, and year');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-boats'),
       '{}'::jsonb, true) $$,
  'boats publish without brand, model, and year');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-rentals'),
       '{}'::jsonb, true) $$,
  'rentals publish without car-sale fields');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-heavy-equipment'),
       '{}'::jsonb, true) $$,
  'heavy equipment publishes without car-sale fields');
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-engine-services'),
       '{}'::jsonb, true) $$,
  'vehicle services publish without car-sale fields');
select tests.throws(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-rentals'),
       '{"make":"Toyota"}'::jsonb, false) $$,
  'a rental cannot store a car attribute it does not define', '23514');

select tests.login(tests.id('seller'));
set role authenticated;
with ins as (
  insert into public.listings (
    category_id, country_id, title, attributes, contact_phone, contact_phone_published
  ) values (
    (select id from public.categories where slug = 'vehicles-new-cars'),
    tests.id('kw'), 'Grouped Camry',
    '{"make":"Toyota","model":"Camry","year":2024}'::jsonb,
    '+96550000021', true
  ) returning id
)
select tests.set_id('new_car', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('new_car'), 'image', tests.id('new_car')::text || '/cover.jpg', 0, 'image/jpeg');
select tests.lives($$ select public.publish_listing(tests.id('new_car')) $$,
  'a complete new-car listing publishes');
with ins as (
  insert into public.listings (
    category_id, country_id, title, attributes, contact_phone, contact_phone_published
  ) values (
    (select id from public.categories where slug = 'vehicles-parts'),
    tests.id('kw'), 'Grouped brake pads', '{}'::jsonb,
    '+96550000022', true
  ) returning id
)
select tests.set_id('parts', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('parts'), 'image', tests.id('parts')::text || '/cover.jpg', 0, 'image/jpeg');
select tests.lives($$ select public.publish_listing(tests.id('parts')) $$,
  'a spare-parts listing publishes without car fields');
select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => tests.id('vehicles'), p_country_id => tests.id('kw')
)), 2, 'a vehicles search includes the new groups in the selected country');
select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => (select id from public.categories where slug = 'vehicles-new-cars'),
  p_country_id => tests.id('kw')
)), 1, 'a new-car search does not include spare parts');
select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => tests.id('vehicles'), p_country_id => tests.id('sa')
)), 0, 'the selected country still limits vehicle search');
select tests.throws($$
  insert into public.categories (slug, name_en, name_ar) values ('vehicles-injected', 'No', 'لا')
$$, 'signed-in users cannot create vehicle groups', '42501');
reset role;

set role anon;
select tests.eq((select count(*)::integer from public.categories where slug = 'vehicles-new-cars'), 1,
  'anonymous visitors can read a new vehicle group');
select tests.throws($$
  insert into public.categories (slug, name_en, name_ar) values ('vehicles-injected', 'No', 'لا')
$$, 'anonymous visitors cannot create vehicle groups', '42501');
reset role;

select set_config('tests.car_id', tests.id('cars')::text, true);
select set_config('tests.number_before',
  (select listing_number::text from public.listings where id = tests.id('new_car')), true);
select set_config('tests.views_before',
  (select coalesce(view_count, 0)::text from public.listing_stats where listing_id = tests.id('new_car')), true);
select set_config('tests.sequence_before',
  (select last_value::text || ':' || is_called::text from public.listing_public_number_seq), true);
select set_config('tests.cars_updated',
  (select updated_at::text from public.categories where slug = 'vehicles-cars'), true);

\ir ../../migrations/20261111060000_vehicle_category_groups.sql

select tests.eq((select id::text from public.categories where slug = 'vehicles-cars'),
  current_setting('tests.car_id'), 'reapplying the migration keeps the cars category id');
select tests.eq((select name_en from public.categories where slug = 'vehicles-new-cars'), 'New Cars',
  'reapplying the migration does not rename a group');
select tests.eq((select count(*)::integer from public.categories where slug = 'vehicles-new-cars'), 1,
  'reapplying the migration does not duplicate a group');
select tests.eq((select listing_number::text from public.listings where id = tests.id('new_car')),
  current_setting('tests.number_before'), 'reapplying the migration keeps the listing number');
select tests.eq((select category_id from public.listings where id = tests.id('new_car')),
  (select id from public.categories where slug = 'vehicles-new-cars'),
  'reapplying the migration keeps the listing category');
select tests.eq((
  select coalesce(view_count, 0)::text from public.listing_stats where listing_id = tests.id('new_car')
), current_setting('tests.views_before'), 'reapplying the migration keeps the view counter');
select tests.eq((
  select last_value::text || ':' || is_called::text from public.listing_public_number_seq
), current_setting('tests.sequence_before'), 'reapplying the migration does not move the number sequence');
select tests.eq((select updated_at::text from public.categories where slug = 'vehicles-cars'),
  current_setting('tests.cars_updated'), 'reapplying the migration does not rewrite the cars row');
select tests.ok((select relrowsecurity from pg_class where oid = 'public.categories'::regclass),
  'category row security stays enabled');
select tests.ok((
  select not p.prosecdef from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname = 'search_listings'
), 'search still runs with the caller privileges');

select tests.finish();
rollback;
