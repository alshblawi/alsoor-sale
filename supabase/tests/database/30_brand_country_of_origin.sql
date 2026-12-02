-- Brand country of origin. Local validation only. No listing rows are written.
begin;

select tests.eq(
  (select count(*)::integer
   from public.category_attributes attribute
   join public.categories category on category.id = attribute.category_id
   where attribute.key = 'manufacturer_origin'
     and attribute.data_type = 'select'
     and attribute.is_required = false
     and category.slug in (
       'vehicles-cars',
       'vehicles-new-cars',
       'vehicles-used-cars',
       'vehicles-classic-cars',
       'vehicles-scrap-cars'
     )),
  5,
  'the five car-sale categories can store a brand country'
);

select tests.ok(
  not exists (
    select 1
    from public.category_attributes attribute
    join public.categories category on category.id = attribute.category_id
    where attribute.key = 'manufacturer_origin'
      and category.slug in (
        'vehicles-motorcycles',
        'vehicles-trucks',
        'vehicles-boats',
        'vehicles-parts'
      )
  ),
  'motorcycles, trucks, boats, and parts do not gain the origin attribute'
);

select tests.eq((select count(*)::integer from public.listings), 0,
  'defining the origin does not create listings');

select tests.ok(private.brand_origin_allowed('toyota', null),
  'a car without a saved origin remains valid');
select tests.ok(private.brand_origin_allowed('Toyota', 'jp'),
  'Toyota may be stored as Japan');
select tests.ok(private.brand_origin_allowed('تويوتا', 'jp'),
  'the Arabic Toyota name is the same marque');
select tests.ok(not private.brand_origin_allowed('Toyota', 'us'),
  'Toyota cannot be stored as the United States');
select tests.ok(private.brand_origin_allowed('BMW', 'de'),
  'BMW may be stored as Germany');
select tests.ok(not private.brand_origin_allowed('Volvo', 'de'),
  'Volvo cannot be stored as Germany');
select tests.ok(private.brand_origin_allowed('Volvo', 'se'),
  'Volvo may be stored as Sweden');
select tests.ok(private.brand_origin_allowed('Hyundai', 'kr'),
  'Hyundai may be stored as South Korea');
select tests.ok(private.brand_origin_allowed('MG', 'gb'),
  'MG may be stored as the United Kingdom');
select tests.ok(private.brand_origin_allowed('Lynk & Co', 'cn'),
  'Lynk & Co may be stored as China');
select tests.ok(private.brand_origin_allowed('Lynk & Co', 'se'),
  'Lynk & Co may be stored as Sweden');
select tests.ok(not private.brand_origin_allowed('Lynk & Co', 'de'),
  'Lynk & Co cannot be stored as Germany');
select tests.ok(not private.brand_origin_allowed('other', 'us'),
  'an unknown brand cannot store a guessed origin');
select tests.ok(
  not has_function_privilege('authenticated', 'private.brand_origin_allowed(text, text)', 'execute')
  and not has_function_privilege('anon', 'private.brand_origin_allowed(text, text)', 'execute')
  and not has_function_privilege('service_role', 'private.brand_origin_allowed(text, text)', 'execute')
  and not has_function_privilege('authenticated', 'private.normalize_vehicle_brand(text)', 'execute')
  and not has_function_privilege('authenticated', 'private.listings_validate_brand_origin()', 'execute')
  and not has_function_privilege('anon', 'private.listings_validate_brand_origin()', 'execute')
  and not has_function_privilege('service_role', 'private.listings_validate_brand_origin()', 'execute'),
  'clients and the service role cannot call the origin functions'
);
select tests.ok((
  select p.prosecdef
     and exists (select 1 from unnest(coalesce(p.proconfig, '{}')) cfg where cfg = 'search_path=""')
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'private' and p.proname = 'listings_validate_brand_origin'
), 'the origin trigger function is security definer with an empty search_path');
select tests.ok((
  select bool_and(not p.prosecdef)
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'private'
    and p.proname in ('normalize_vehicle_brand', 'brand_origin_allowed')
), 'the lookup helpers are not security definer');
select tests.eq((
  select count(*)::integer from pg_trigger
  where tgrelid = 'public.listings'::regclass
    and not tgisinternal
    and tgenabled = 'O'
    and tgname in (
      'listings_10_client_guard',
      'listings_15_assign_number',
      'listings_20_protect_columns',
      'listings_30_validate',
      'listings_40_updated_at',
      'listings_after_write',
      'listings_after_delete',
      'listings_notify_followers',
      'listings_notify_renewed'
    )
), 9, 'the existing listing triggers stay enabled');
select tests.ok((
  select tgenabled = 'O'
  from pg_trigger
  where tgrelid = 'public.listings'::regclass and tgname = 'listings_35_brand_origin'
), 'the origin trigger is enabled');

select tests.set_id('seller', tests.create_user('brand-origin@example.com', 'Seller'));
select tests.set_id('other', tests.create_user('brand-origin-other@example.com', 'Other'));
select tests.set_id('cars', (select id from public.categories where slug = 'vehicles-new-cars'));
select tests.set_id('motorcycles', (select id from public.categories where slug = 'vehicles-motorcycles'));
select tests.set_id('country', (select id from public.countries where code = 'KW'));

insert into public.listings (
  id, owner_id, category_id, country_id, title, description, attributes, status
) values (
  tests.id('cars'), tests.id('seller'), tests.id('cars'), tests.id('country'),
  'Stored Toyota', 'An existing car',
  '{"make":"Toyota","model":"Camry","year":2020}'::jsonb, 'draft'
);

select tests.ok(
  (select attributes->>'manufacturer_origin' is null
     and attributes->>'make' = 'Toyota'
   from public.listings where id = tests.id('cars')),
  'a car without a saved origin remains valid'
);

select tests.login(tests.id('seller'));
set role authenticated;
select tests.lives($$
  update public.listings
     set attributes = attributes || '{"manufacturer_origin":"jp"}'::jsonb
   where id = tests.id('cars')
$$, 'the owner can save the documented Japanese origin');
select tests.throws($$
  update public.listings
     set attributes = jsonb_set(attributes, '{manufacturer_origin}', '"us"')
   where id = tests.id('cars')
$$, 'a direct update cannot relabel Toyota as American', '23514');
select tests.eq(
  (select attributes->>'manufacturer_origin' from public.listings where id = tests.id('cars')),
  'jp',
  'the rejected origin does not replace the saved country'
);
reset role;
select tests.lives($$
  insert into public.listings (
    owner_id, category_id, country_id, title, description, attributes, status
  ) values
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'Ford draft', 'American car',
     '{"make":"Ford","model":"F-150","year":2021,"manufacturer_origin":"us"}'::jsonb, 'draft'),
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'BMW draft', 'German car',
     '{"make":"BMW","model":"X5","year":2022,"manufacturer_origin":"de"}'::jsonb, 'draft'),
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'BYD draft', 'Chinese car',
     '{"make":"BYD","model":"Seal","year":2023,"manufacturer_origin":"cn"}'::jsonb, 'draft'),
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'Volvo draft', 'Swedish car',
     '{"make":"Volvo","model":"XC90","year":2020,"manufacturer_origin":"se"}'::jsonb, 'draft'),
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'Kia draft', 'Korean car',
     '{"make":"Kia","model":"Sportage","year":2021,"manufacturer_origin":"kr"}'::jsonb, 'draft'),
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'MG draft', 'British car',
     '{"make":"MG","model":"HS","year":2022,"manufacturer_origin":"gb"}'::jsonb, 'draft'),
    (tests.id('seller'), tests.id('cars'), tests.id('country'), 'Lynk draft', 'Joint marque',
     '{"make":"Lynk & Co","model":"01","year":2023,"manufacturer_origin":"cn"}'::jsonb, 'draft')
$$, 'documented origins for the representative cars are accepted');
select tests.throws($$
  insert into public.listings (
    owner_id, category_id, country_id, title, description, attributes, status
  ) values (
    tests.id('seller'), tests.id('cars'), tests.id('country'), 'Wrong Kia', 'Rejected car',
    '{"make":"Kia","model":"Rio","year":2020,"manufacturer_origin":"jp"}'::jsonb, 'draft')
$$, 'the trigger rejects Kia stored as Japanese', '23514');
select tests.throws($$
  insert into public.listings (
    owner_id, category_id, country_id, title, description, attributes, status
  ) values (
    tests.id('seller'), tests.id('cars'), tests.id('country'), 'Wrong Volvo', 'Rejected car',
    '{"make":"Volvo","model":"S60","year":2019,"manufacturer_origin":"de"}'::jsonb, 'draft')
$$, 'the trigger rejects Volvo stored as German', '23514');
select tests.throws($$
  insert into public.listings (
    owner_id, category_id, country_id, title, description, attributes, status
  ) values (
    tests.id('seller'), tests.id('motorcycles'), tests.id('country'), 'Motorcycle origin', 'Not a car',
    '{"make":"Honda","model":"CBR","year":2020,"manufacturer_origin":"jp"}'::jsonb, 'draft')
$$, 'a motorcycle category rejects the car origin attribute', '23514');
select tests.login(tests.id('other'));
set role authenticated;
select tests.affects($$
  update public.listings
     set attributes = jsonb_set(attributes, '{manufacturer_origin}', '"us"')
   where id = tests.id('cars')
$$, 0, 'another account cannot change the listing');
reset role;

select tests.ok(
  not exists (
    select 1 from public.listings
    where attributes->>'make' = 'Kia' and attributes->>'manufacturer_origin' = 'jp'
  ),
  'no rejected Korean car was stored as Japanese'
);
select tests.eq((
  select count(*)::integer from public.listings
  where attributes->>'manufacturer_origin' = 'de'
    and attributes->>'make' = 'BMW'
), 1, 'the German car kept Germany');
select tests.eq((
  select count(*)::integer from public.listings
  where attributes->>'make' = 'Volvo' and attributes->>'manufacturer_origin' = 'se'
), 1, 'Volvo kept Sweden rather than Germany');
select tests.eq((
  select count(*)::integer from public.category_attributes where key = 'manufacturer_origin'
), 5, 'repeating the test leaves the origin attribute on the five car categories only');

select tests.finish();
rollback;
