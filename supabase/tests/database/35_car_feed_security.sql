-- Security and pagination for the public car feed.
-- The function is not security definer. Hidden rows stay hidden for
-- anonymous clients, signed-in users, and administrators.
begin;

select tests.ok(
  not p.prosecdef
  and p.proconfig @> array['search_path=""']
  and p.proacl is not null,
  'search_car_feed is invoker-only and pins an empty search path'
)
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.proname = 'search_car_feed';

select tests.ok(
  not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    cross join lateral aclexplode(p.proacl) a
    where n.nspname = 'public'
      and p.proname = 'search_car_feed'
      and a.grantee = 0
      and a.privilege_type = 'EXECUTE'
  ),
  'public execute was revoked from search_car_feed');

select tests.ok(
  has_function_privilege('anon', 'public.search_car_feed(uuid,uuid,public.listing_condition,uuid,numeric,numeric,jsonb,jsonb,text,integer,integer)', 'execute')
  and has_function_privilege('authenticated', 'public.search_car_feed(uuid,uuid,public.listing_condition,uuid,numeric,numeric,jsonb,jsonb,text,integer,integer)', 'execute'),
  'anonymous and signed-in clients can call the public feed');

select tests.set_id('feed_owner', tests.create_user('feed-owner@example.com', 'Feed Owner'));
select tests.set_id('feed_stranger', tests.create_user('feed-stranger@example.com', 'Feed Stranger'));
select tests.set_id('feed_admin', tests.create_user('feed-admin@example.com', 'Feed Admin'));
insert into private.admin_users (user_id) values (tests.id('feed_admin'));

select tests.set_id('used_cat', (select id from public.categories where slug = 'vehicles-used-cars'));
select tests.set_id('new_cat', (select id from public.categories where slug = 'vehicles-new-cars'));
select tests.set_id('legacy_cat', (select id from public.categories where slug = 'vehicles-cars'));
select tests.set_id('phone_cat', (select id from public.categories where slug = 'electronics-iphone'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('sa', (select id from public.countries where code = 'SA'));

insert into public.listings (
  owner_id, category_id, country_id, title, description, price_kwd,
  status, condition, attributes, published_at, ranked_at, expires_at, sold_at
) values
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Low mileage', '900 km must sort before 1000', 5000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year":2010,"mileage_km":900}'::jsonb,
  now() - interval '3 days', now() - interval '3 days', now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'High mileage', '1000 km must sort after 900', 8000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year":2018,"mileage_km":1000}'::jsonb,
  now() - interval '2 days', now() - interval '2 days', now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('legacy_cat'), tests.id('kw'),
  'Legacy used', 'Legacy used car', 7000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year":2020,"mileage_km":5000}'::jsonb,
  now() - interval '1 day', now() - interval '1 day', now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('legacy_cat'), tests.id('kw'),
  'Legacy new', 'Legacy new car', 15000,
  'active', 'new', '{"make":"Toyota","model":"Camry","year":2024,"mileage_km":10}'::jsonb,
  now(), now(), now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('new_cat'), tests.id('kw'),
  'Showroom new', 'New category car', 14000,
  'active', 'new', '{"make":"Toyota","model":"Camry","year":2023,"mileage_km":20}'::jsonb,
  now() - interval '1 hour', now() - interval '1 hour', now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Reserved car', 'Reserved cars stay public', 9000,
  'reserved', 'used', '{"make":"Toyota","model":"Camry","year":2015,"mileage_km":2000}'::jsonb,
  now(), now(), now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Secret draft', 'Owner draft', 1000,
  'draft', 'used', '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":1}'::jsonb,
  null, null, now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Sold car', 'Recently sold', 1000,
  'sold', 'used', '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":1}'::jsonb,
  now(), now(), now() + interval '7 days', now()
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Removed car', 'Removed by moderation', 1000,
  'removed', 'used', '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":1}'::jsonb,
  now(), now(), now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Suspended car', 'Suspended listing', 1000,
  'suspended', 'used', '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":1}'::jsonb,
  now(), now(), now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Expired car', 'Past the expiry time', 1000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":1}'::jsonb,
  now() - interval '2 days', now() - interval '2 days', now() - interval '1 hour', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('kw'),
  'Deleted car', 'Past the publication month', 1000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year":2019,"mileage_km":1}'::jsonb,
  now() - interval '40 days', now() - interval '40 days', now() + interval '7 days', null
),
(
  tests.id('feed_owner'), tests.id('used_cat'), tests.id('sa'),
  'Saudi car', 'Another country', 6000,
  'active', 'used', '{"make":"Toyota","model":"Camry","year":2016,"mileage_km":3000}'::jsonb,
  now() - interval '12 hours', now() - interval '12 hours', now() + interval '7 days', null
),
(
  tests.id('feed_stranger'), tests.id('phone_cat'), tests.id('kw'),
  'Stranger phone', 'Not a car', 300,
  'active', 'used', '{"manufacturer":"Apple","model":"iPhone"}'::jsonb,
  now(), now(), now() + interval '7 days', null
);

select tests.eq(
  (select string_agg(title, '>' order by n)
   from unnest(array[0, 1, 2, 3]) n
   cross join lateral (
     select title from public.search_car_feed(
       tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
       null, null, null, null, 'newest', n, 1)
   ) page),
  'Reserved car>Saudi car>Legacy used>High mileage',
  'newest pages stay in order without a skip or a repeat');

select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'oldest', 0, 1)),
  'Low mileage',
  'oldest starts with the earliest ranked car');

select tests.eq(
  (select string_agg(title, '>' order by n)
   from unnest(array[0, 1, 2, 3]) n
   cross join lateral (
     select title from public.search_car_feed(
       tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
       null, null, null, null, 'price_asc', n, 1)
   ) page),
  'Low mileage>Saudi car>Legacy used>High mileage',
  'price ascending is applied before the page offset');

select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'price_desc', 0, 1)),
  'Reserved car',
  'price descending starts with the highest price');

select tests.eq(
  (select string_agg(title, '>' order by n)
   from unnest(array[0, 1, 2, 3]) n
   cross join lateral (
     select title from public.search_car_feed(
       tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
       null, null, null, null, 'year_asc', n, 1)
   ) page),
  'Low mileage>Reserved car>Saudi car>High mileage',
  'model year ascending is numeric and complete across pages');

select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'year_desc', 0, 1)),
  'Legacy used',
  'model year descending starts with the newest year');

select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'mileage_asc', 0, 1)),
  'Low mileage',
  'mileage ascending is numeric, so 900 comes before 1000');

select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'mileage_desc', 0, 1)),
  'Legacy used',
  'mileage descending starts with the highest mileage');

select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('new_cat'), tests.id('legacy_cat'), 'new', tests.id('kw'),
    null, null, null, null, 'newest', 0, 20)
   where title in ('Showroom new', 'Legacy new')),
  2,
  'the new feed contains the new category and a legacy new car');

select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('new_cat'), tests.id('legacy_cat'), 'new', tests.id('kw'),
    null, null, null, null, 'newest', 0, 20)
   where title in ('Legacy used', 'Low mileage', 'Reserved car')),
  0,
  'the new feed excludes used cars from both categories');

select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'newest', 0, 20)
   where title in (
     'Secret draft', 'Sold car', 'Removed car', 'Suspended car',
     'Expired car', 'Deleted car', 'Stranger phone',
     'Legacy new', 'Showroom new'
   )),
  0,
  'draft, sold, removed, suspended, expired, deleted, foreign, and unrelated rows stay out');

select tests.eq(
  (select country_id from public.listings where title = 'Saudi car'),
  tests.id('kw'),
  'a new listing requested for another country is stored in Kuwait');
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('sa'),
    null, null, null, null, 'newest', 0, 20)
   where title = 'Saudi car'),
  0,
  'the Saudi filter does not keep a listing that was stored in Kuwait');
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'newest', 0, 20)
   where title = 'Saudi car'),
  1,
  'the Kuwait feed contains that new listing');

select tests.throws(
  $$ select * from public.search_car_feed(
    null, null, null, null, null, null, null, null, 'newest', 0, 5) $$,
  'a missing category is rejected',
  '22023');

select tests.throws(
  format($$ select * from public.search_car_feed(
    %L::uuid, null, null, null, null, null, null,
    '{"year; drop table public.listings":{"min":1}}'::jsonb,
    'newest', 0, 5) $$, tests.id('used_cat')),
  'an attribute key cannot change the query',
  '22023');

select tests.throws(
  format($$ select * from public.search_car_feed(
    %L::uuid, null, null, null, null, null, null, null,
    'newest; drop table public.listings', 0, 5) $$, tests.id('used_cat')),
  'a sort value cannot change the query',
  '22023');

select tests.eq(
  (select count(*)::integer from public.listings where title = 'Low mileage'),
  1,
  'rejected input does not remove a listing');

select tests.login(tests.id('feed_admin'));
set role authenticated;
select public.admin_set_listing_pin(
  (select id from public.listings where title = 'Low mileage'),
  true);
reset role;
select tests.logout();

select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'newest', 0, 1)),
  'Low mileage',
  'a pinned car stays ahead of a newer unpinned car');

select tests.eq(
  (select string_agg(title, '>' order by n)
   from unnest(array[0, 1, 2, 3]) n
   cross join lateral (
     select title from public.search_car_feed(
       tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
       null, null, null, null, 'newest', n, 1)
   ) page),
  'Low mileage>Reserved car>Saudi car>Legacy used',
  'later pages continue after the pin without repeating it');

select tests.login(tests.id('feed_owner'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.listings where title = 'Secret draft'),
  1,
  'the owner can still read the draft directly');
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', null,
    null, null, null, null, 'newest', 0, 50)
   where title = 'Secret draft'),
  0,
  'the owner does not receive the draft from the public feed');
reset role;
select tests.logout();

select tests.login(tests.id('feed_stranger'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', null,
    null, null, null, null, 'newest', 0, 50)
   where title in ('Secret draft', 'Sold car', 'Removed car', 'Stranger phone')),
  0,
  'another signed-in user cannot read hidden or unrelated rows');
reset role;
select tests.logout();

select tests.login(tests.id('feed_admin'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.listings where title = 'Secret draft'),
  1,
  'an administrator can read the draft directly');
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', null,
    null, null, null, null, 'newest', 0, 50)
   where title in ('Secret draft', 'Sold car', 'Removed car', 'Expired car', 'Deleted car')),
  0,
  'an administrator does not receive hidden rows from the public feed');
reset role;
select tests.logout();

set role anon;
select tests.eq(
  (select count(*)::integer from public.listings where title = 'Sold car'),
  1,
  'anonymous clients can still read a recent sold listing directly');
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'newest', 0, 50)
   where title in (
     'Secret draft', 'Sold car', 'Removed car', 'Suspended car',
     'Expired car', 'Deleted car'
   )),
  0,
  'anonymous clients receive only the live Kuwait used-car page');
select tests.eq(
  (select title from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', tests.id('kw'),
    null, null, null, null, 'newest', 0, 1)),
  'Low mileage',
  'anonymous clients keep the pinned car first');
reset role;

set role service_role;
select tests.eq(
  (select count(*)::integer from public.search_car_feed(
    tests.id('used_cat'), tests.id('legacy_cat'), 'used', null,
    null, null, null, null, 'newest', 0, 50)
   where title = 'Secret draft'),
  0,
  'the service role still does not receive a draft from this feed');
reset role;

rollback;
