-- Vehicle specifications and private inspection reports.
-- Runs against the local validation database only.
begin;

select tests.set_id('seller', tests.create_user('inspection-seller@example.com', 'Seller'));
select tests.set_id('other', tests.create_user('inspection-other@example.com', 'Other'));
select tests.set_id('listing', tests.create_live_listing(tests.id('seller'), 'Inspection car'));
select tests.set_id('foreign', tests.create_live_listing(tests.id('other'), 'Foreign listing'));

select set_config(
  'tests.number_before',
  (select listing_number::text from public.listings where id = tests.id('listing')),
  false
);
select set_config(
  'tests.views_before',
  (select view_count::text from public.listing_stats where listing_id = tests.id('listing')),
  false
);
select set_config(
  'tests.sequence_before',
  (select last_value::text from public.listing_public_number_seq),
  false
);

select tests.ok(
  exists (
    select 1 from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    where t.typname = 'listing_condition' and e.enumlabel = 'scrap'
  ),
  'scrap is an optional condition value'
);
select tests.eq(
  (select b.public from storage.buckets b where b.id = 'listing-inspections'),
  false,
  'the inspection bucket is private'
);
select tests.eq(
  (select file_size_limit from storage.buckets where id = 'listing-inspections'),
  10485760::bigint,
  'inspection files are limited to 10 MB'
);
select tests.ok(
  (select allowed_mime_types <@ array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']
      and array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'] <@ allowed_mime_types
   from storage.buckets where id = 'listing-inspections'),
  'inspection files accept only pdf and the listed images'
);
select tests.ok(
  (select is_required = false and data_type = 'integer' and max_value = 2000000
   from public.category_attributes a
   join public.categories c on c.id = a.category_id
   where c.slug = 'vehicles' and c.parent_id is null and a.key = 'mileage_value'),
  'entered mileage is an optional integer attribute'
);
select tests.eq(
  (select count(*)::integer from public.categories child
   join public.categories parent on parent.id = child.parent_id
   where parent.slug = 'vehicles'
     and child.slug in (
       'vehicles-cars', 'vehicles-motorcycles', 'vehicles-trucks',
       'vehicles-boats', 'vehicles-parts', 'vehicles-new-cars',
       'vehicles-used-cars', 'vehicles-classic-cars', 'vehicles-scrap-cars'
     )
     and not exists (
       select 1 from public.category_attributes a
       where a.category_id = child.id and a.key = 'mileage_value' and a.is_required = false
     )),
  0,
  'car and existing vehicle groups keep optional mileage'
);

select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-cars'),
       '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":54000,"transmission":"automatic"}'::jsonb,
       true) $$,
  'an existing vehicle listing without the new specifications still validates'
);
select tests.lives(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-cars'),
       '{"make":"toyota","model":"Camry","year":2014,"mileage_km":161,"mileage_value":100,"mileage_unit":"mi","origin":["jp","us"],"sunroof":true,"payment_method":"cash"}'::jsonb,
       true) $$,
  'the new optional specifications validate'
);
select tests.throws(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-cars'),
       '{"make":"toyota","model":"Camry","year":2014,"mileage_value":2000001}'::jsonb,
       false) $$,
  'mileage above the existing limit is rejected',
  '23514'
);
select tests.throws(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-cars'),
       '{"make":"toyota","model":"Camry","year":2014,"origin":["zz"]}'::jsonb,
       false) $$,
  'an unknown origin is rejected',
  '23514'
);
select tests.throws(
  $$ select private.validate_listing_attributes(
       (select id from public.categories where slug = 'vehicles-cars'),
       '{"year":2014}'::jsonb,
       true) $$,
  'publishing still requires the original vehicle fields',
  '23514'
);

select tests.ok(
  position('l.country_id = $3' in pg_get_functiondef(
    'public.search_listings(text, uuid, uuid, uuid, uuid, numeric, numeric, public.listing_condition, jsonb, jsonb, uuid, uuid, text, text, uuid, integer)'::regprocedure
  )) > 0,
  'search still filters by country'
);
select tests.ok(
  position('expires_at > now()' in pg_get_functiondef(
    'public.search_listings(text, uuid, uuid, uuid, uuid, numeric, numeric, public.listing_condition, jsonb, jsonb, uuid, uuid, text, text, uuid, integer)'::regprocedure
  )) > 0
  and position('reserved' in pg_get_functiondef(
    'public.search_listings(text, uuid, uuid, uuid, uuid, numeric, numeric, public.listing_condition, jsonb, jsonb, uuid, uuid, text, text, uuid, integer)'::regprocedure
  )) > 0,
  'search is still limited to live listings'
);
select tests.ok(
  not (select p.prosecdef from pg_proc p
       join pg_namespace n on n.oid = p.pronamespace
       where n.nspname = 'public' and p.proname = 'search_listings'),
  'search still runs with the caller privileges'
);

select tests.login(tests.id('seller'));
set role authenticated;
select tests.lives(
  $$ insert into storage.objects (bucket_id, name)
     values ('listing-inspections', tests.id('listing') || '/report.pdf') $$,
  'the owner uploads an inspection file under the listing'
);
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('listing-inspections', tests.id('listing') || '/../secret.pdf') $$,
  'inspection paths cannot climb out of the listing folder',
  '42501'
);
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('listing-inspections', tests.id('foreign') || '/report.pdf') $$,
  'the owner cannot upload into another listing folder',
  '42501'
);
select tests.lives(
  $$ insert into public.listing_inspections
       (listing_id, storage_path, mime_type, size_bytes, original_name)
     values (tests.id('listing'), tests.id('listing') || '/report.pdf',
             'application/pdf', 1200, 'report.pdf') $$,
  'the owner records the inspection'
);
select tests.throws(
  $$ insert into public.listing_inspections
       (listing_id, storage_path, mime_type, size_bytes, original_name)
     values (tests.id('foreign'), tests.id('foreign') || '/report.pdf',
             'application/pdf', 1200, 'report.pdf') $$,
  'another seller cannot attach an inspection to a listing they do not manage',
  '42501'
);
select tests.throws(
  $$ update public.listing_inspections
     set listing_id = tests.id('foreign')
     where listing_id = tests.id('listing') $$,
  'an inspection row cannot be moved to another listing',
  '42501'
);
reset role;

select tests.login(tests.id('other'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.listing_inspections),
  1,
  'a live inspection report is visible to other signed-in users'
);
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'listing-inspections'),
  1,
  'a live inspection file is readable by other signed-in users'
);
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('listing-inspections', tests.id('listing') || '/other.pdf') $$,
  'another user cannot upload an inspection file',
  '42501'
);
select tests.affects(
  $$ delete from public.listing_inspections $$,
  0,
  'another user cannot delete the inspection row'
);
select tests.affects(
  $$ delete from storage.objects where bucket_id = 'listing-inspections' $$,
  0,
  'another user cannot delete the inspection file'
);
reset role;

select tests.logout();
set role anon;
select tests.eq(
  (select count(*)::integer from public.listing_inspections),
  1,
  'a live inspection report is visible anonymously with the listing'
);
select tests.throws(
  $$ insert into public.listing_inspections
       (listing_id, storage_path, mime_type, size_bytes, original_name)
     values (tests.id('listing'), tests.id('listing') || '/anon.pdf',
             'image/png', 10, 'anon.png') $$,
  'anonymous users cannot attach an inspection',
  '42501'
);
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('listing-inspections', tests.id('listing') || '/anon.pdf') $$,
  'anonymous users cannot upload an inspection file',
  '42501'
);
reset role;

update public.listings set status = 'expired' where id = tests.id('listing');
select tests.logout();
set role anon;
select tests.eq(
  (select count(*)::integer from public.listing_inspections),
  0,
  'an expired listing hides its inspection report'
);
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'listing-inspections'),
  0,
  'an expired listing hides its inspection file'
);
reset role;

update public.listings set status = 'sold' where id = tests.id('listing');
update public.listings set sold_at = now() - interval '31 days' where id = tests.id('listing');
select tests.logout();
set role anon;
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'listing-inspections'),
  0,
  'a sale older than 30 days hides its inspection file'
);
reset role;

update public.listings set status = 'active', expires_at = now() + interval '7 days'
where id = tests.id('listing');
select tests.login(tests.id('seller'));
set role authenticated;
select tests.lives(
  $$ update public.listing_inspections
     set storage_path = tests.id('listing') || '/replacement.pdf'
     where listing_id = tests.id('listing') $$,
  'the owner replaces the inspection path'
);
reset role;
select tests.ok(
  exists (
    select 1 from private.storage_cleanup_queue
    where bucket_id = 'listing-inspections'
      and object_name = tests.id('listing') || '/report.pdf'
  ),
  'replacing an inspection queues the old file for removal'
);

select tests.eq(
  (select listing_number::text from public.listings where id = tests.id('listing')),
  current_setting('tests.number_before'),
  'adding an inspection does not change the listing number'
);
select tests.eq(
  (select view_count::text from public.listing_stats where listing_id = tests.id('listing')),
  current_setting('tests.views_before'),
  'adding an inspection does not change the view counter'
);
select tests.eq(
  (select last_value::text from public.listing_public_number_seq),
  current_setting('tests.sequence_before'),
  'inspection setup does not move the listing number sequence'
);
select tests.ok(
  not exists (
    select 1 from pg_trigger
    where tgrelid = 'public.listings'::regclass
      and not tgisinternal
      and tgenabled <> 'O'
  ),
  'listing triggers stay enabled'
);

select tests.finish();
rollback;
