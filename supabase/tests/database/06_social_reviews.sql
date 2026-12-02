-- Favorites, follows, saved searches, alerts and reviews.
begin;

select tests.set_id('sam', tests.create_user('sam@example.com', 'Sam'));
select tests.set_id('bea', tests.create_user('bea@example.com', 'Bea'));
select tests.set_id('oscar', tests.create_user('oscar@example.com', 'Oscar'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('listing', tests.create_live_listing(tests.id('sam'), 'Gaming laptop', 'electronics', null, 300));
select tests.set_id('electronics', (select id from public.categories where slug = 'electronics'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));

-- Favorites ----------------------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives($$ insert into public.favorites (listing_id) values (tests.id('listing')) $$, 'users favorite listings');
select tests.throws($$ insert into public.favorites (listing_id) values (tests.id('listing')) $$,
  'favorites are unique', '23505');
reset role;
select tests.eq((select favorite_count from public.listing_stats where listing_id = tests.id('listing')), 1::bigint,
  'favorite count increments');

select tests.login(tests.id('sam'));
set role authenticated;
select tests.throws($$ insert into public.favorites (listing_id) values (tests.id('listing')) $$,
  'sellers cannot favorite their own listing', '23514', 'cannot_favorite_own_listing');
select tests.eq((select count(*)::integer from public.favorites), 0, 'favorites are private');
reset role;

-- Follows and saved searches ---------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives($$ insert into public.follows (followed_user_id) values (tests.id('sam')) $$, 'users follow sellers');
select tests.throws($$ insert into public.follows (followed_user_id) values (tests.id('bea')) $$,
  'users cannot follow themselves', '23514');
select tests.throws($$ insert into public.saved_searches (name, filters) values ('Bad', '{"owner_id": "x"}') $$,
  'saved search filters are validated', '23514', 'invalid_saved_search_filter');
select tests.lives($$
  insert into public.saved_searches (name, query, filters)
  values ('Laptops', 'laptop', jsonb_build_object('category_id', tests.id('electronics'), 'max_price', 500)) $$,
  'users save searches');
reset role;
select tests.eq((select follower_count from public.profiles where id = tests.id('sam')), 1, 'follower count increments');

-- Alerts via the outbox -----------------------------------------------------------------
select tests.login(tests.id('sam'));
set role authenticated;
select tests.lives($$ update public.listings set price_kwd = 250 where id = tests.id('listing') $$, 'seller drops the price');
with ins as (insert into public.listings (
               category_id, country_id, title, price_kwd, contact_phone, contact_phone_published)
             values (tests.id('electronics'), tests.id('kw'), 'Business laptop', 400, '+96553330001', true) returning id)
select tests.set_id('new_listing', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('new_listing'), 'image', tests.id('new_listing')::text || '/cover.jpg', 0, 'image/jpeg');
select public.publish_listing(tests.id('new_listing'));
reset role;

select tests.ok(private.process_event_outbox() >= 2, 'outbox events are processed');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('bea') and type = 'favorite_price_drop'),
  'favoriters get price-drop alerts');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('bea') and type = 'followed_seller_listing'),
  'followers get new-listing alerts');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('bea') and type = 'saved_search_match'
                        and entity_id = tests.id('new_listing')),
  'saved searches get matching-listing alerts');
select tests.eq(private.process_event_outbox(), 0, 'processed events are not repeated');

-- Reviews ---------------------------------------------------------------------------------
select tests.login(tests.id('oscar'));
set role authenticated;
select tests.throws($$ insert into public.reviews (reviewed_user_id, rating) values (tests.id('sam'), 1) $$,
  'reviews require prior contact', '23514', 'review_requires_prior_contact');
reset role;

select tests.login(tests.id('bea'));
set role authenticated;
with c as (select (public.start_conversation(tests.id('listing'))).id)
select tests.set_id('conv', id) from c;
insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Interested');
select tests.throws($$ insert into public.reviews (reviewed_user_id, rating) values (tests.id('sam'), 5) $$,
  'one-sided contact does not qualify', '23514', 'review_requires_prior_contact');
reset role;

select tests.login(tests.id('sam'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Sure');
select tests.throws($$ insert into public.reviews (reviewed_user_id, rating) values (tests.id('sam'), 5) $$,
  'self-reviews are rejected', '23514');
reset role;

select tests.login(tests.id('bea'));
set role authenticated;
with r as (insert into public.reviews (reviewed_user_id, rating, body) values (tests.id('sam'), 4, 'Smooth deal') returning id)
select tests.set_id('review', id) from r;
select tests.throws($$ insert into public.reviews (reviewed_user_id, rating) values (tests.id('sam'), 5) $$,
  'duplicate reviews are rejected', '23505', 'already_reviewed');
select tests.throws($$ update public.reviews set status = 'published', rating = 5 where id = tests.id('review') $$,
  'reviewers cannot change the moderation status', '42501');
select tests.throws($$ insert into public.reviews (reviewed_user_id, rating) values (tests.id('oscar'), 9) $$,
  'ratings are limited to 1-5', '23514');
reset role;
select tests.ok((select rating_avg = 4 and rating_count = 1 from public.profiles where id = tests.id('sam')),
  'seller rating aggregates update');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives($$ select public.admin_moderate_review(tests.id('review'), 'hidden', 'Off-topic') $$, 'admin hides a review');
reset role;
select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from public.reviews where id = tests.id('review')), 0,
  'hidden reviews are not public');
reset role;
select tests.ok((select rating_count = 0 from public.profiles where id = tests.id('sam')),
  'hidden reviews leave the rating');
select tests.login(tests.id('bea'));
set role authenticated;
select tests.eq((select count(*)::integer from public.reviews where id = tests.id('review')), 1,
  'reviewers still see their hidden review');
select tests.affects($$ update public.reviews set body = 'Edited' where id = tests.id('review') $$, 0,
  'hidden reviews cannot be edited');
reset role;

select tests.finish();
rollback;
