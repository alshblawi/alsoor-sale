-- Listing lifecycle, quota, privileged columns, media limits, search, stats.
begin;

select tests.set_id('alice', tests.create_user('alice@example.com', 'Alice'));
select tests.set_id('bob', tests.create_user('bob@example.com', 'Bob'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('vehicles', (select id from public.categories where slug = 'vehicles'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('capital', (select id from public.cities where slug = 'capital'));
select tests.set_id('riyadh', (select id from public.cities where slug = 'riyadh'));

update public.user_contact_settings
set phone = '+96550000001', show_phone = true, allow_calls = true
where user_id = tests.id('alice');

-- Alice creates and publishes ------------------------------------------------
select tests.login(tests.id('alice'));
set role authenticated;

select tests.throws($$
  insert into public.listings (category_id, country_id, title, status)
  values (tests.id('misc'), tests.id('kw'), 'Sneaky active', 'active') $$,
  'clients cannot insert a listing as active', '42501');
select tests.throws($$
  insert into public.listings (category_id, country_id, title, expires_at)
  values (tests.id('misc'), tests.id('kw'), 'Sneaky expiry', now() + interval '1 year') $$,
  'clients cannot choose the expiry date', '42501');

with ins as (
  insert into public.listings (
    category_id, country_id, city_id, title, description, price_kwd, latitude, longitude,
    contact_phone, contact_phone_published
  )
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'سيارة تويوتا كامري', 'Clean Toyota Camry', 2500.5,
          29.3759123, 47.9774456, '+96551110001', true)
  returning id)
select tests.set_id('l1', id) from ins;
select tests.eq((select status::text from public.listings where id = tests.id('l1')), 'draft', 'new listings start as drafts');
select tests.eq((select owner_id from public.listings where id = tests.id('l1')), tests.id('alice'),
  'owner is forced to the caller');
select tests.eq((select latitude from public.listings where id = tests.id('l1')), 29.376::numeric(8, 5),
  'coordinates are rounded to an approximate location');

select tests.throws($$
  insert into public.listings (category_id, country_id, city_id, title)
  values (tests.id('misc'), tests.id('kw'), tests.id('riyadh'), 'Wrong city') $$,
  'city must belong to the country', '23514', 'city_not_in_country');
select tests.throws($$
  insert into public.listings (category_id, country_id, title, attributes)
  values (tests.id('vehicles'), tests.id('kw'), 'Car with bad attribute', '{"transmission": "robot"}') $$,
  'select attributes are validated', '23514', 'invalid_attributes');
select tests.throws($$
  insert into public.listings (category_id, country_id, title, attributes)
  values (tests.id('vehicles'), tests.id('kw'), 'Car with unknown attribute', '{"colour_code": "x"}') $$,
  'unknown attributes are rejected', '23514', 'invalid_attributes');

with ins as (
  insert into public.listings (
    category_id, country_id, title, attributes, contact_phone, contact_phone_published
  )
  values (tests.id('vehicles'), tests.id('kw'), 'Draft car', '{"year": 2020}', '+96551110002', true) returning id)
select tests.set_id('car', id) from ins;
select tests.throws($$ select public.publish_listing(tests.id('car')) $$,
  'publishing still requires one image', '23514', 'listing_image_required');
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('l1'), 'image', tests.id('l1')::text || '/cover.jpg', 0, 'image/jpeg');

select tests.lives($$ select public.publish_listing(tests.id('l1')) $$, 'owner publishes a draft');
select tests.ok((select status = 'active' and expires_at = timestamptz '9999-12-31 00:00:00+00' and published_at = now()
                 from public.listings where id = tests.id('l1')),
  'publishing stores no age deadline');

select tests.throws($$ update public.listings set status = 'active' where id = tests.id('car') $$,
  'status cannot be updated directly', '42501');
select tests.throws($$ update public.listings set expires_at = now() + interval '30 days' where id = tests.id('l1') $$,
  'expiry cannot be extended directly', '42501');

select tests.lives($$ update public.listings set title = 'سيارة تويوتا كامري 2020', price_kwd = 2400
                      where id = tests.id('l1') $$, 'owner edits an active listing');
select tests.ok((select expires_at = timestamptz '9999-12-31 00:00:00+00' and edited_at is not null
                 and published_at is not null
                 from public.listings where id = tests.id('l1')),
  'editing keeps the publication time and does not add an expiry');

select tests.lives($$ update public.listings set category_id = tests.id('vehicles') where id = tests.id('l1') $$,
  'moving a published listing does not require category attributes');
select tests.throws($$ update public.listings set country_id = (select id from public.countries where code = 'SA'), city_id = null where id = tests.id('l1') $$,
  'country stays locked after publishing', '23514', 'listing_core_fields_locked');

select tests.throws($$
  insert into public.listings (category_id, country_id, title, description)
  values (tests.id('misc'), tests.id('kw'), 'سيارة تويوتا كامري 2020', 'Clean Toyota Camry') $$,
  'duplicate listings are rejected', '23505', '%listings_owner_fingerprint_key%');

select tests.lives($$
  insert into public.listings (category_id, country_id, title, description)
  values (tests.id('misc'), tests.id('kw'), 'صورة فقط', '')
$$, 'a listing with an empty description is accepted');
select tests.lives($$
  insert into public.listings (category_id, country_id, title, description)
  values (tests.id('misc'), tests.id('kw'), 'صورة فقط', '')
$$, 'another listing with the same title and an empty description is accepted');

-- Launch policy: individuals are not capped at three live listings.
with ins as (insert into public.listings (category_id, country_id, title, contact_phone, contact_phone_published)
  values (tests.id('misc'), tests.id('kw'), 'Second item', '+96551110003', true) returning id)
select tests.set_id('l2', id) from ins;
with ins as (insert into public.listings (category_id, country_id, title, contact_phone, contact_phone_published)
  values (tests.id('misc'), tests.id('kw'), 'Third item', '+96551110004', true) returning id)
select tests.set_id('l3', id) from ins;
with ins as (insert into public.listings (category_id, country_id, title, contact_phone, contact_phone_published)
  values (tests.id('misc'), tests.id('kw'), 'Fourth item', '+96551110005', true) returning id)
select tests.set_id('l4', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values
  (tests.id('l2'), 'image', tests.id('l2')::text || '/cover.jpg', 0, 'image/jpeg'),
  (tests.id('l3'), 'image', tests.id('l3')::text || '/cover.jpg', 0, 'image/jpeg'),
  (tests.id('l4'), 'image', tests.id('l4')::text || '/cover.jpg', 0, 'image/jpeg');
select public.publish_listing(tests.id('l2'));
select public.publish_listing(tests.id('l3'));
select tests.lives($$ select public.publish_listing(tests.id('l4')) $$,
  'a 4th active listing is accepted for individuals');
select tests.lives($$ select public.set_listing_status(tests.id('l3'), 'reserved') $$, 'owner reserves a listing');
select tests.lives($$ select public.set_listing_status(tests.id('l3'), 'sold') $$, 'owner marks a listing sold');
select tests.lives($$ select public.set_listing_status(tests.id('l3'), 'active') $$,
  'the owner can offer a sold listing again before it expires');

select tests.lives($$ select public.renew_listing(tests.id('l1')) $$,
  'renewing a permanent listing succeeds');
select tests.ok((select renewal_count = 0 and last_renewed_at is null
                 and expires_at = timestamptz '9999-12-31 00:00:00+00'
                 from public.listings where id = tests.id('l1')),
  'renewing a live listing does not start a new term');

-- Media limits
reset role;
select tests.put_object('listing-images', tests.id('l1') || '/' || g || '.jpg') from generate_series(0, 10) g;
select tests.put_object('listing-videos', tests.id('l1') || '/v1.mp4');
select tests.put_object('listing-videos', tests.id('l1') || '/v2.mp4');
select tests.login(tests.id('alice'));
set role authenticated;

select tests.lives($$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  select tests.id('l1'), 'image', tests.id('l1') || '/' || g || '.jpg', g, 'image/jpeg' from generate_series(0, 4) g $$,
  'a listing can have 5 images');
select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('l1'), 'image', tests.id('l1') || '/5.jpg', 5, 'image/jpeg') $$,
  'a 6th image is rejected', '23514', 'listing_image_limit_reached');
select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
  values (tests.id('l1'), 'video', tests.id('l1') || '/v2.mp4', 'video/mp4', 31) $$,
  'a video longer than 30 seconds is rejected', '23514', 'video_too_long');
select tests.lives($$
  insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
  values (tests.id('l1'), 'video', tests.id('l1') || '/v1.mp4', 'video/mp4', 30) $$, 'a listing can have 1 video of 30 seconds');
select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
  values (tests.id('l1'), 'video', tests.id('l1') || '/v2.mp4', 'video/mp4', 30) $$,
  'a 2nd video is rejected', '23514', 'listing_video_limit_reached');
select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('l2'), 'image', tests.id('l2') || '/missing.jpg', 0, 'image/jpeg') $$,
  'media rows require an uploaded object', '23514', 'storage_object_missing');
reset role;

-- Other users -----------------------------------------------------------------
select tests.login(tests.id('bob'));
set role authenticated;
select tests.affects($$ update public.listings set title = 'Hijacked' where id = tests.id('l1') $$, 0,
  'other users cannot edit a listing');
select tests.affects($$ delete from public.listings where id = tests.id('l1') $$, 0,
  'other users cannot delete a listing');
select tests.eq((select count(*)::integer from public.listings where id = tests.id('car')), 0,
  'drafts are private');
select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('l2'), 'image', tests.id('l2') || '/x.jpg', 0, 'image/jpeg') $$,
  'other users cannot add media', '42501');
select tests.throws($$ select public.renew_listing(tests.id('l1')) $$, 'other users cannot renew', 'PT404');

select tests.eq((select phone from public.get_listing_contact(tests.id('l1'))), '+96550000001',
  'signed-in buyers can see the seller phone when shared');
select public.record_listing_view(tests.id('l1'));
select public.record_listing_view(tests.id('l1'));
select tests.eq((select view_count from public.listing_stats where listing_id = tests.id('l1')), 1::bigint,
  'views are counted once per viewer per day');
select tests.eq((select contact_count from public.listing_stats where listing_id = tests.id('l1')), 1::bigint,
  'contact reveals are counted');
select tests.eq((select count(*)::integer from public.listing_daily_stats where listing_id = tests.id('l1')), 0,
  'daily analytics are private to the seller');
reset role;

select tests.login(tests.id('alice'));
set role authenticated;
select public.record_listing_view(tests.id('l1'));
select tests.eq((select view_count from public.listing_stats where listing_id = tests.id('l1')), 1::bigint,
  'owner views are not counted');
select tests.eq((select views from public.listing_daily_stats where listing_id = tests.id('l1')), 1,
  'seller sees daily analytics');
reset role;

-- Anonymous visibility and search ----------------------------------------------
select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from public.listings where id = tests.id('l1')), 1, 'live listings are public');
select tests.eq((select count(*)::integer from public.listings where id = tests.id('car')), 0, 'drafts are hidden from anon');
select tests.eq((select count(*)::integer from public.listing_media where listing_id = tests.id('l1')), 6,
  'media of live listings is public');
select tests.ok(exists (select 1 from public.search_listings(p_query => 'سياره تويوتا') where id = tests.id('l1')),
  'Arabic search tolerates spelling variants');
select tests.ok(exists (select 1 from public.search_listings(p_query => 'camr') where id = tests.id('l1')),
  'English prefix search matches');
select tests.ok(not exists (select 1 from public.search_listings(p_query => 'سياره', p_max_price => 100)),
  'price filters apply');
select tests.eq((select count(*)::integer from public.search_listings(p_country_id => tests.id('kw'), p_limit => 2)), 2,
  'search results are limited');
select tests.ok(not exists (select 1 from public.similar_listings(tests.id('l1')) where id = tests.id('l1')),
  'similar listings exclude the listing itself');
select tests.ok(exists (select 1 from public.similar_listings(tests.id('l1'))), 'similar listings are returned');
reset role;

-- Age no longer expires a listing ---------------------------------------------
update public.listings set expires_at = now() - interval '1 minute' where id = tests.id('l2');

select tests.ok((select status = 'active' and expires_at = timestamptz '9999-12-31 00:00:00+00'
                 from public.listings where id = tests.id('l2')),
  'a legacy expiry date is stored as permanent');
select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from public.listings where id = tests.id('l2')), 1,
  'a listing stays public after its old 30-day date');
reset role;

select tests.eq(private.expire_listings(), 0, 'the expiration job does not expire listings');
select tests.eq(private.notify_expiring_listings(), 0, 'the reminder job sends nothing');
select tests.eq((select status::text from public.listings where id = tests.id('l2')), 'active',
  'the listing stays active');
select tests.ok(not exists (select 1 from public.notifications
                        where user_id = tests.id('alice') and type = 'listing_expired' and entity_id = tests.id('l2')),
  'no age-expiry notification is sent');

select tests.login(tests.id('alice'));
set role authenticated;
select tests.lives($$ select public.renew_listing(tests.id('l2')) $$, 'renewing a permanent listing succeeds');
select tests.ok((select status = 'active' and expires_at = timestamptz '9999-12-31 00:00:00+00'
                 and renewal_count = 0 and published_at is not null
                 from public.listings where id = tests.id('l2')),
  'renewal does not start a new deadline');
select tests.lives($$ select public.remove_listing(tests.id('l4')) $$, 'owner removes a listing');
select tests.affects($$ delete from public.listings where id = tests.id('car') $$, 1, 'owner deletes a draft');
select tests.affects($$ delete from public.listings where id = tests.id('l1') $$, 0, 'live listings cannot be hard-deleted');

-- Price drops are recorded for alerts
select tests.lives($$ update public.listings set price_kwd = 2000 where id = tests.id('l1') $$, 'owner lowers the price');
reset role;
select tests.ok(exists (select 1 from public.listing_price_changes where listing_id = tests.id('l1') and new_price_kwd = 2000),
  'price changes are recorded');
select tests.ok(exists (select 1 from private.event_outbox where event_type = 'listing.price_dropped'
                        and aggregate_id = tests.id('l1')),
  'price drop event queued');

-- Fraud heuristics ---------------------------------------------------------------
select tests.login(tests.id('bob'));
set role authenticated;
with ins as (insert into public.listings (category_id, country_id, title, description)
  values (tests.id('misc'), tests.id('kw'), 'Cheap phones', 'Order at https://example.test now') returning id)
select tests.set_id('spam', id) from ins;
select tests.eq((select count(*)::integer from public.listing_fraud_flags), 0, 'fraud flags are admin-only');
reset role;
select tests.ok(exists (select 1 from public.listing_fraud_flags where listing_id = tests.id('spam') and reason_code = 'external_link'),
  'external links raise a fraud flag');
select tests.eq((select fraud_status::text from public.listings where id = tests.id('spam')), 'flagged',
  'listing marked as flagged');

-- Banned users cannot create listings
update public.profiles set status = 'banned' where id = tests.id('bob');
select tests.login(tests.id('bob'));
set role authenticated;
select tests.throws($$
  insert into public.listings (category_id, country_id, title) values (tests.id('misc'), tests.id('kw'), 'Banned post') $$,
  'banned users cannot create listings', '42501', 'account_restricted');
reset role;

select tests.finish();
rollback;
