-- Pinning, the one-month publication lifetime, and sold restoration.
begin;

create temp table pin_marks (
  name text primary key,
  at timestamptz,
  number bigint
);

select tests.eq(
  private.listing_delete_after('2026-01-31 20:00:00+00'),
  '2026-02-28 20:00:00+00'::timestamptz,
  '31 January 23:00 in Kuwait deletes on 28 February');
select tests.eq(
  private.listing_delete_after('2026-01-31 21:30:00+00'),
  '2026-02-28 21:30:00+00'::timestamptz,
  '1 February 00:30 in Kuwait deletes on 1 March');
select tests.eq(
  private.listing_delete_after('2026-03-31 21:00:00+00'),
  '2026-04-30 21:00:00+00'::timestamptz,
  '1 April midnight in Kuwait deletes on 1 May');

select tests.set_id('pin_owner', tests.create_user('pin-owner@example.com', 'Pin Owner'));
select tests.set_id('pin_admin', tests.create_user('pin-admin@example.com', 'Pin Admin'));
insert into private.admin_users (user_id) values (tests.id('pin_admin'));

insert into public.listings (
  owner_id, category_id, country_id, title, description, price_kwd,
  status, published_at, ranked_at, expires_at
) values (
  tests.id('pin_owner'),
  (select id from public.categories where slug = 'miscellaneous'),
  (select id from public.countries where code = 'KW'),
  'Old listing', 'Published more than a month ago', 25,
  'active', now() - interval '40 days', now() - interval '40 days', now() + interval '7 days'
);
select tests.set_id('old_listing', (
  select id from public.listings where title = 'Old listing' and owner_id = tests.id('pin_owner')
));
insert into pin_marks (name, number)
select 'old', listing_number from public.listings where id = tests.id('old_listing');

select tests.ok(
  (select delete_after <= now() from public.listings where id = tests.id('old_listing')),
  'a listing published 40 days ago is already past its deletion deadline');

set role anon;
select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('old_listing')),
  0,
  'the public cannot read a listing past its publication month');
reset role;

select tests.set_id('fresh_listing', tests.create_live_listing(
  tests.id('pin_owner'), 'Fresh listing', 'miscellaneous', null, 80
));
select tests.set_id('later_listing', tests.create_live_listing(
  tests.id('pin_owner'), 'Later listing', 'miscellaneous', null, 120
));
insert into pin_marks (name, at)
select 'fresh', published_at from public.listings where id = tests.id('fresh_listing');

select tests.ok(
  (select delete_after > now() + interval '27 days'
     and delete_after < now() + interval '32 days'
   from public.listings where id = tests.id('fresh_listing')),
  'a new listing is deleted one calendar month after publication');

select tests.login(tests.id('pin_owner'));
set role authenticated;
update public.listings
set title = 'Fresh listing edited',
    delete_after = now() + interval '10 years',
    pinned_at = now()
where id = tests.id('fresh_listing');
select tests.eq(
  (select title from public.listings where id = tests.id('fresh_listing')),
  'Fresh listing edited',
  'the owner can still edit the title');
select tests.ok(
  (select delete_after > now() + interval '27 days' and pinned_at is null
   from public.listings where id = tests.id('fresh_listing')),
  'an ordinary user cannot change the pin or the deletion deadline');
select tests.throws(
  $$ update public.listings
     set published_at = now() + interval '5 years'
     where id = tests.id('fresh_listing') $$,
  'the owner cannot move the publication time',
  '42501');
reset role;
select tests.ok(
  (select published_at = (select at from pin_marks where name = 'fresh')
   from public.listings where id = tests.id('fresh_listing')),
  'editing does not move the original publication time');
select tests.login(tests.id('pin_owner'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_listing_pin(tests.id('fresh_listing'), true) $$,
  'an ordinary user cannot pin through the administrator function',
  '42501',
  'admin_required');
select tests.lives(
  $$ select public.set_listing_status(tests.id('fresh_listing'), 'sold') $$,
  'the owner marks a listing sold');
select tests.ok(
  (select status = 'sold' and delete_after > now() + interval '27 days'
   from public.listings where id = tests.id('fresh_listing')),
  'marking a listing sold does not move its deletion deadline');
select tests.lives(
  $$ select public.set_listing_status(tests.id('fresh_listing'), 'active') $$,
  'the owner offers the listing again');
select tests.eq(
  (select status::text from public.listings where id = tests.id('fresh_listing')),
  'active',
  'the listing is active again');
select tests.ok(
  (select sold_at is null from public.listings where id = tests.id('fresh_listing')),
  'offering a listing again clears the sold time');
reset role;
select tests.ok(
  (select published_at = (select at from pin_marks where name = 'fresh')
   from public.listings where id = tests.id('fresh_listing')),
  'selling and restoring a listing does not move its publication time');

update public.listings
set status = 'sold', sold_at = now(), expires_at = now() - interval '1 minute'
where id = tests.id('later_listing');
select tests.login(tests.id('pin_owner'));
set role authenticated;
select tests.throws(
  $$ select public.set_listing_status(tests.id('later_listing'), 'active') $$,
  'an expired listing cannot be offered again',
  '23514',
  'listing_expired');
reset role;

update public.listings
set status = 'active', sold_at = null, expires_at = now() + interval '7 days',
    ranked_at = now() - interval '2 days'
where id = tests.id('later_listing');
grant insert (pinned_at, delete_after, published_at, status)
  on public.listings to authenticated;
select tests.login(tests.id('pin_owner'));
set role authenticated;
insert into public.listings (
  category_id, country_id, title, description,
  status, published_at, pinned_at, delete_after
) values (
  (select id from public.categories where slug = 'miscellaneous'),
  (select id from public.countries where code = 'KW'),
  'Bypass attempt', 'Client tried to pin and postpone deletion',
  'active', now() + interval '5 years', now(), now() + interval '10 years'
);
reset role;
revoke insert (pinned_at, delete_after, published_at, status)
  on public.listings from authenticated;
select tests.ok(
  (select status = 'draft'
      and published_at is null
      and pinned_at is null
      and delete_after is null
   from public.listings where title = 'Bypass attempt'),
  'a direct insert cannot pin a listing or choose its publication or deletion time');

select tests.login(tests.id('pin_admin'));
set role authenticated;
update public.listings
set pinned_at = now(),
    delete_after = now() + interval '10 years'
where id = tests.id('later_listing');
select tests.throws(
  $$ update public.listings
     set published_at = now() + interval '5 years'
     where id = tests.id('later_listing') $$,
  'an administrator cannot move the publication time directly',
  '42501');
select tests.ok(
  (select pinned_at is null
      and published_at <= now()
      and delete_after > now() + interval '27 days'
      and delete_after < now() + interval '32 days'
   from public.listings where id = tests.id('later_listing')),
  'a direct update cannot pin a listing or extend its deadline, even for an administrator');
select tests.lives(
  $$ select public.admin_set_listing_pin(tests.id('later_listing'), true) $$,
  'an administrator pins a listing');
select tests.ok(
  (select pinned_at is not null
     and delete_after > now() + interval '27 days'
   from public.listings where id = tests.id('later_listing')),
  'pinning does not move the deletion deadline');
reset role;

select tests.eq(
  (select id from public.search_listings(p_sort => 'newest', p_limit => 5) limit 1),
  tests.id('later_listing'),
  'a pinned listing sorts before a newer ordinary listing');

select tests.logout();
reset role;

select tests.put_object('listing-images', tests.id('old_listing') || '/old.jpg');
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (
  tests.id('old_listing'), 'image', tests.id('old_listing') || '/old.jpg', 0, 'image/jpeg'
);

select tests.eq(
  private.delete_listings_past_publication_month(50),
  1,
  'cleanup removes the listing whose publication month has passed');
select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('old_listing')),
  0,
  'the expired listing row is gone');
select tests.eq(
  (select count(*)::integer from public.listing_media where listing_id = tests.id('old_listing')),
  0,
  'media rows are removed with the listing');
select tests.ok(
  exists (
    select 1 from private.storage_cleanup_queue
    where bucket_id = 'listing-images'
      and object_name = tests.id('old_listing') || '/old.jpg'
  ),
  'the listing photo is queued for storage cleanup');
select tests.eq(
  (select count(*)::integer from public.profiles where id = tests.id('pin_owner')),
  1,
  'cleanup never deletes the owner account');
select tests.set_id('after_cleanup', tests.create_live_listing(
  tests.id('pin_owner'), 'After cleanup', 'miscellaneous'
));
select tests.ok(
  (select listing_number > (select number from pin_marks where name = 'old')
   from public.listings where id = tests.id('after_cleanup')),
  'cleanup does not reuse the deleted listing number');

select tests.logout();
set role anon;
select tests.throws(
  $$ select public.admin_set_listing_pin(gen_random_uuid(), true) $$,
  'anonymous clients cannot pin a listing',
  '42501');
reset role;

rollback;
