-- Used and new car feeds sort across both categories before the page offset.
begin;

select tests.set_id('car_seller', tests.create_user('car-seller@example.com', 'Car Seller'));

insert into public.listings (
  owner_id, category_id, country_id, title, description, price_kwd,
  status, condition, attributes, published_at, ranked_at, expires_at
) values
(
  tests.id('car_seller'),
  (select id from public.categories where slug = 'vehicles-used-cars'),
  (select id from public.countries where code = 'KW'),
  'Older used car', 'Low year and high mileage', 5000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year": 2010, "mileage_km": 180000}'::jsonb,
  now() - interval '2 days', now() - interval '2 days', now() + interval '7 days'
),
(
  tests.id('car_seller'),
  (select id from public.categories where slug = 'vehicles-cars'),
  (select id from public.countries where code = 'KW'),
  'Legacy used car', 'Higher year and low mileage', 9000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year": 2020, "mileage_km": 12000}'::jsonb,
  now() - interval '1 day', now() - interval '1 day', now() + interval '7 days'
),
(
  tests.id('car_seller'),
  (select id from public.categories where slug = 'vehicles-cars'),
  (select id from public.countries where code = 'KW'),
  'Legacy new car', 'Must stay out of the used feed', 12000,
  'active', 'new', '{"make":"Toyota","model":"Camry","year": 2024, "mileage_km": 10}'::jsonb,
  now(), now(), now() + interval '7 days'
);

select tests.eq(
  (select title from public.search_car_feed(
    (select id from public.categories where slug = 'vehicles-used-cars'),
    (select id from public.categories where slug = 'vehicles-cars'),
    'used', null, null, null, null, null, 'year_desc', 0, 1
  )),
  'Legacy used car',
  'the first year page is the newer car from the legacy category');

select tests.eq(
  (select title from public.search_car_feed(
    (select id from public.categories where slug = 'vehicles-used-cars'),
    (select id from public.categories where slug = 'vehicles-cars'),
    'used', null, null, null, null, null, 'year_desc', 1, 1
  )),
  'Older used car',
  'the second year page continues across both categories');

select tests.eq(
  (select title from public.search_car_feed(
    (select id from public.categories where slug = 'vehicles-used-cars'),
    (select id from public.categories where slug = 'vehicles-cars'),
    'used', null, null, null, null, null, 'mileage_asc', 0, 1
  )),
  'Legacy used car',
  'mileage ascending starts with the lower mileage');

select tests.eq(
  (select title from public.search_car_feed(
    (select id from public.categories where slug = 'vehicles-used-cars'),
    (select id from public.categories where slug = 'vehicles-cars'),
    'used', null, null, null, null, null, 'price_asc', 0, 1
  )),
  'Older used car',
  'price ascending starts with the lower price');

select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    (select id from public.categories where slug = 'vehicles-used-cars'),
    (select id from public.categories where slug = 'vehicles-cars'),
    'used', null, null, null, null, null, 'newest', 0, 20
  )),
  2,
  'a new legacy car is not included in the used feed');

rollback;
