-- Publishing does not require a mobile number. An entered number still
-- needs the existing format and consent.
begin;

select tests.set_id('seller', tests.create_user('phone-seller@example.com', 'Phone Seller'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('capital', (select id from public.cities where slug = 'capital'));

select tests.login(tests.id('seller'));
set role authenticated;

select tests.throws($$
  insert into public.listings (category_id, country_id, title)
  values (tests.id('misc'), tests.id('kw'), 'Ab') $$,
  'a title is still required',
  '23514');

with ins as (
  insert into public.listings (
    category_id, country_id, city_id, title, description, price_kwd
  )
  values (
    tests.id('misc'), tests.id('kw'), tests.id('capital'),
    'Listing without a phone', 'Description', 10
  )
  returning id
)
select tests.set_id('no_phone', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('no_phone'), 'image', tests.id('no_phone')::text || '/cover.jpg', 0, 'image/jpeg');

select tests.eq(
  (select contact_phone is null and contact_phone_published = false
   from public.listings where id = tests.id('no_phone')),
  true,
  'an omitted mobile number is stored as unpublished');
select tests.lives(
  $$ select public.publish_listing(tests.id('no_phone')) $$,
  'publishing succeeds without a mobile number');
select tests.eq(
  (select status::text from public.listings where id = tests.id('no_phone')),
  'active',
  'a listing without a phone becomes active');

with ins as (
  insert into public.listings (
    category_id, country_id, city_id, title, description, price_kwd,
    contact_phone, contact_phone_published
  )
  values (
    tests.id('misc'), tests.id('kw'), tests.id('capital'),
    'Listing with spaces', 'Description', 10,
    '   ', true
  )
  returning id
)
select tests.set_id('blank_phone', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('blank_phone'), 'image', tests.id('blank_phone')::text || '/cover.jpg', 0, 'image/jpeg');
select tests.eq(
  (select contact_phone is null and contact_phone_published = false
   from public.listings where id = tests.id('blank_phone')),
  true,
  'whitespace is stored as no mobile number');
select tests.lives(
  $$ select public.publish_listing(tests.id('blank_phone')) $$,
  'publishing succeeds when the mobile number is only whitespace');

select tests.throws($$
  insert into public.listings (
    category_id, country_id, title, contact_phone, contact_phone_published
  )
  values (tests.id('misc'), tests.id('kw'), 'Bad phone listing', '+96512', true) $$,
  'an invalid mobile number is rejected',
  '23514');

with ins as (
  insert into public.listings (
    category_id, country_id, city_id, title, description, price_kwd,
    contact_phone, contact_phone_published
  )
  values (
    tests.id('misc'), tests.id('kw'), tests.id('capital'),
    'Listing with a phone', 'Description', 10,
    '+96551110009', true
  )
  returning id
)
select tests.set_id('with_phone', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('with_phone'), 'image', tests.id('with_phone')::text || '/cover.jpg', 0, 'image/jpeg');
select tests.lives(
  $$ select public.publish_listing(tests.id('with_phone')) $$,
  'publishing succeeds with a valid mobile number');

with ins as (
  insert into public.listings (
    category_id, country_id, city_id, title, description, price_kwd,
    contact_phone, contact_phone_published
  )
  values (
    tests.id('misc'), tests.id('kw'), tests.id('capital'),
    'Unconsented phone listing', 'Description', 10,
    '+96551110008', false
  )
  returning id
)
select tests.set_id('hidden_phone', id) from ins;
select tests.throws(
  $$ select public.publish_listing(tests.id('hidden_phone')) $$,
  'a stored number still requires publishing consent',
  '23514',
  'listing_contact_required');

update public.listings
set contact_phone = null,
    contact_phone_published = false
where id = tests.id('with_phone');
select tests.eq(
  (select contact_phone is null from public.listings where id = tests.id('with_phone')),
  true,
  'editing can clear a stored mobile number');

reset role;
select tests.finish();
rollback;
