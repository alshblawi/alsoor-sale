-- Find It For Me: category matching, one notice per seller, offers, and RLS.
begin;

select tests.set_id('buyer', tests.create_user('buyer-find@example.com', 'Buyer'));
select tests.set_id('phone_seller', tests.create_user('phone-find@example.com', 'Phone'));
select tests.set_id('phone_seller_2', tests.create_user('phone2-find@example.com', 'Phone 2'));
select tests.set_id('phone_seller_3', tests.create_user('phone3-find@example.com', 'Phone 3'));
select tests.set_id('phone_quiet', tests.create_user('quiet-find@example.com', 'Quiet'));
select tests.set_id('phone_watcher', tests.create_user('watcher-find@example.com', 'Watcher'));
select tests.set_id('computer_seller', tests.create_user('computer-find@example.com', 'Computer'));
select tests.set_id('electronics_seller', tests.create_user('electronics-find@example.com', 'Electronics'));
select tests.set_id('furniture_seller', tests.create_user('furniture-find@example.com', 'Furniture'));
select tests.set_id('expired_seller', tests.create_user('expired-find@example.com', 'Expired'));
select tests.set_id('stranger', tests.create_user('stranger-find@example.com', 'Stranger'));
select tests.set_id('other_buyer', tests.create_user('other-find@example.com', 'Other'));
select tests.set_id('admin', tests.create_user('admin-find@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.set_id('phone_live', tests.create_live_listing(
  tests.id('phone_seller'), 'Phone A', 'electronics-phones', null, 40));
select tests.set_id('phone_reserved', tests.create_live_listing(
  tests.id('phone_seller'), 'Phone B', 'electronics-phones', null, 55));
update public.listings set status = 'reserved' where id = tests.id('phone_reserved');
select tests.set_id('phone_2_listing', tests.create_live_listing(
  tests.id('phone_seller_2'), 'Phone two', 'electronics-phones'));
select tests.set_id('phone_3_listing', tests.create_live_listing(
  tests.id('phone_seller_3'), 'Phone three', 'electronics-phones'));
select tests.set_id('quiet_listing', tests.create_live_listing(
  tests.id('phone_quiet'), 'Quiet phone', 'electronics-phones'));
update public.listings set status = 'reserved' where id = tests.id('quiet_listing');
select tests.create_live_listing(tests.id('phone_watcher'), 'Watcher phone', 'electronics-phones');
select tests.create_live_listing(tests.id('computer_seller'), 'Office laptop', 'electronics-computers');
select tests.create_live_listing(tests.id('electronics_seller'), 'Shelf speaker', 'electronics');
select tests.create_live_listing(tests.id('furniture_seller'), 'Grey sofa', 'furniture-living');
select tests.set_id('expired_listing', tests.create_live_listing(
  tests.id('expired_seller'), 'Old phone', 'electronics-phones'));
update public.listings
set expires_at = now() - interval '1 day'
where id = tests.id('expired_listing');
select tests.create_live_listing(tests.id('buyer'), 'Buyer spare phone', 'electronics-phones');
insert into public.categories (slug, parent_id, name_en, name_ar, sort_order)
select 'electronics-phones-android', id, 'Android phones', 'هواتف أندرويد', 90
from public.categories
where slug = 'electronics-phones';
select tests.set_id('deep_seller', tests.create_user('deep-find@example.com', 'Deep'));
select tests.create_live_listing(
  tests.id('deep_seller'), 'Android handset', 'electronics-phones-android');

select tests.set_id('client_phones', gen_random_uuid());
select tests.set_id('client_parent', gen_random_uuid());
select tests.set_id('client_offer', gen_random_uuid());
select tests.set_id('shared_client', gen_random_uuid());

select tests.ok(
  (select count(*)::integer from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    join pg_namespace n on n.oid = t.typnamespace
   where n.nspname = 'public' and t.typname = 'notification_type'
     and e.enumlabel in ('buyer_request', 'buyer_request_offer', 'buyer_request_offer_status')) = 3,
  'request and offer notification types exist');
select tests.ok(
  (select b.public from storage.buckets b where b.id = 'buyer-request-images'),
  'buyer request images are publicly readable');
select tests.eq(
  (select file_size_limit from storage.buckets where id = 'buyer-request-images'),
  8388608::bigint,
  'buyer request images are limited to 8 MB');
select tests.ok(
  not has_function_privilege(
    'anon',
    'public.create_buyer_request(text,text,uuid,timestamptz,uuid,numeric,public.listing_condition,uuid,text[])',
    'execute')
  and has_function_privilege(
    'authenticated',
    'public.create_buyer_request(text,text,uuid,timestamptz,uuid,numeric,public.listing_condition,uuid,text[])',
    'execute'),
  'only a signed-in user can create a request');
select tests.ok(
  not has_function_privilege('authenticated', 'private.expire_buyer_requests(integer)', 'execute')
  and not has_function_privilege('anon', 'private.expire_buyer_requests(integer)', 'execute'),
  'clients cannot run the request sweeper');
select tests.ok(
  not has_table_privilege('anon', 'public.buyer_requests', 'select')
  and not has_table_privilege('authenticated', 'public.buyer_requests', 'insert,update,delete')
  and not has_table_privilege('authenticated', 'public.buyer_request_offers', 'insert,update,delete'),
  'clients read requests and change them only through RPCs');

select tests.logout();
set role anon;
select tests.throws(
  $$ select * from public.buyer_requests $$,
  'anonymous clients cannot read requests', '42501');
reset role;

-- Subcategory request: only sellers of that subcategory are told.
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.set_id('phones_request', (
  public.create_buyer_request(
    p_title => 'Need a phone',
    p_description => 'Any recent phone in Kuwait',
    p_category_id => (select id from public.categories where slug = 'electronics'),
    p_expires_at => now() + interval '7 days',
    p_subcategory_id => (select id from public.categories where slug = 'electronics-phones'),
    p_max_budget_kwd => 90,
    p_condition => 'used',
    p_client_request_id => tests.id('client_phones')
  )
).id);
select tests.eq(
  (public.create_buyer_request(
    p_title => 'A different title that must not be saved',
    p_description => 'Retry payload',
    p_category_id => (select id from public.categories where slug = 'electronics'),
    p_expires_at => now() + interval '3 days',
    p_subcategory_id => (select id from public.categories where slug = 'electronics-phones'),
    p_client_request_id => tests.id('client_phones')
  )).id,
  tests.id('phones_request'),
  'repeating the client request id returns the original request');
select tests.throws(
  $$ select public.create_buyer_request(
       p_title => 'Wrong child',
       p_description => 'Furniture is not electronics',
       p_category_id => (select id from public.categories where slug = 'electronics'),
       p_expires_at => now() + interval '2 days',
       p_subcategory_id => (select id from public.categories where slug = 'furniture-living')) $$,
  'a subcategory must belong to the chosen category', '23514', 'invalid_category');
select tests.throws(
  $$ select public.create_buyer_request(
       p_title => 'Too late',
       p_description => 'Already over',
       p_category_id => (select id from public.categories where slug = 'electronics'),
       p_expires_at => now() - interval '1 minute') $$,
  'a request must expire in the future', '23514', 'invalid_expires_at');
select tests.throws(
  $$ select public.create_buyer_request(
       p_title => 'Negative',
       p_description => 'Bad budget',
       p_category_id => (select id from public.categories where slug = 'electronics'),
       p_expires_at => now() + interval '2 days',
       p_max_budget_kwd => -1) $$,
  'a budget cannot be negative', '23514', 'invalid_budget');
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and title_en = 'New Find It For Me request'
      and title_ar = 'طلب دَوّر لي جديد'
      and user_id = tests.id('phone_seller')
      and dedupe_key = 'buyer_request:' || tests.id('phones_request')::text
        || ':' || tests.id('phone_seller')::text),
  1,
  'a seller with two phone listings is notified once');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and title_en = 'New Find It For Me request'
      and user_id = tests.id('phone_quiet')),
  1,
  'a reserved phone listing still matches a phone request');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and title_en = 'New Find It For Me request'),
  5,
  'each matching phone seller is notified once');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request' and entity_id = tests.id('phones_request')
      and user_id in (
        tests.id('computer_seller'), tests.id('electronics_seller'),
        tests.id('furniture_seller'), tests.id('expired_seller'),
        tests.id('buyer'), tests.id('stranger'))),
  0,
  'parent, sibling, unrelated, expired, and the buyer are not notified');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request' and entity_id = tests.id('phones_request')
      and user_id = tests.id('deep_seller')),
  0,
  'a nested phone category does not match an exact phone request');
select tests.ok(
  (select title = 'Need a phone' and max_budget_kwd = 90 and condition = 'used'
     and status = 'open' and request_number is not null
   from public.buyer_requests where id = tests.id('phones_request')),
  'the original title, budget, and condition are kept');

-- Parent request: the category itself and every descendant match.
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.set_id('parent_request', (
  public.create_buyer_request(
    p_title => 'Need electronics',
    p_description => 'Anything electronic',
    p_category_id => (select id from public.categories where slug = 'electronics'),
    p_expires_at => now() + interval '5 days',
    p_client_request_id => tests.id('client_parent')
  )
).id);
select tests.eq(
  (select count(*)::integer from public.list_my_buyer_requests()),
  2,
  'the buyer sees both of their requests');
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('parent_request')
      and title_en = 'New Find It For Me request'
      and user_id = tests.id('computer_seller')),
  1,
  'a computer listing matches an electronics request');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('parent_request')
      and title_en = 'New Find It For Me request'
      and user_id = tests.id('electronics_seller')),
  1,
  'a listing in the parent category matches');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('parent_request')
      and title_en = 'New Find It For Me request'
      and user_id = tests.id('phone_seller')),
  1,
  'a child phone listing matches the parent request');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('parent_request')
      and title_en = 'New Find It For Me request'
      and user_id = tests.id('deep_seller')),
  1,
  'a nested phone listing matches the electronics request');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request'
      and entity_id = tests.id('parent_request')
      and title_en = 'New Find It For Me request'
      and user_id in (tests.id('furniture_seller'), tests.id('expired_seller'), tests.id('buyer'))),
  0,
  'unrelated, expired, and the buyer stay out of the parent request');
select tests.eq(
  (select count(*)::integer from public.notifications
    where entity_id = tests.id('parent_request')
      and title_en = 'New Find It For Me request'),
  8,
  'the parent request notifies each matching seller once');

select tests.login(tests.id('phone_seller'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.list_matching_buyer_requests()),
  2,
  'a phone seller sees the phone request and the electronics request');
select tests.eq(
  (public.get_buyer_request(tests.id('phones_request'))).title,
  'Need a phone',
  'a matching seller can open the request');
reset role;

select tests.login(tests.id('computer_seller'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.list_matching_buyer_requests()),
  1,
  'a computer seller does not see the phone-only request');
select tests.throws(
  $$ select public.get_buyer_request(tests.id('phones_request')) $$,
  'a computer seller cannot open the phone request', 'PT404', 'buyer_request_not_found');
reset role;

select tests.login(tests.id('deep_seller'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.list_matching_buyer_requests()),
  1,
  'a nested phone seller sees only the electronics request');
reset role;

select tests.login(tests.id('furniture_seller'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.list_matching_buyer_requests()),
  0,
  'a furniture seller has nothing to answer');
reset role;

select tests.login(tests.id('stranger'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 0,
  'a stranger cannot read requests');
select tests.throws(
  $$ select public.get_buyer_request(tests.id('phones_request')) $$,
  'a stranger cannot open a request by id', 'PT404', 'buyer_request_not_found');
select tests.throws(
  $$ insert into public.buyer_requests (
       buyer_id, title, description, category_id, expires_at)
     values (tests.id('stranger'), 'Nope', 'Nope',
       (select id from public.categories where slug = 'electronics'),
       now() + interval '1 day') $$,
  'a stranger cannot insert a request directly', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 2,
  'an administrator can read every request');
reset role;

select tests.login(tests.id('buyer'));
set role authenticated;
select tests.throws(
  $$ update public.buyer_requests set title = 'Direct edit'
     where id = tests.id('phones_request') $$,
  'the buyer edits through the RPC', '42501');
select public.update_buyer_request(
  tests.id('phones_request'),
  'Need a black phone',
  'Any recent black phone',
  (select id from public.categories where slug = 'electronics'),
  now() + interval '8 days',
  (select id from public.categories where slug = 'electronics-phones'),
  80,
  'used');
reset role;
select tests.eq(
  (select title from public.buyer_requests where id = tests.id('phones_request')),
  'Need a black phone',
  'the buyer can revise an open request');
select tests.eq(
  (select count(*)::integer from public.notifications
    where entity_id = tests.id('phones_request')
      and title_en = 'New Find It For Me request'),
  5,
  'revising a request does not notify sellers again');

-- Offers.
select tests.login(tests.id('phone_seller'));
set role authenticated;
select tests.set_id('phone_offer', (
  public.create_buyer_request_offer(
    p_request_id => tests.id('phones_request'),
    p_price_kwd => 25.5,
    p_message => 'I can deliver',
    p_listing_id => tests.id('phone_live'),
    p_client_offer_id => tests.id('client_offer')
  )
).id);
select tests.eq(
  (public.create_buyer_request_offer(
    p_request_id => tests.id('phones_request'),
    p_price_kwd => 99,
    p_title => 'Should not replace',
    p_client_offer_id => tests.id('client_offer')
  )).id,
  tests.id('phone_offer'),
  'repeating the client offer id returns the original offer');
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('phones_request'), 30, 'Another', 'Second pending') $$,
  'a seller cannot have two pending offers', '23514', 'offer_already_pending');
reset role;
select tests.ok(
  (select price_kwd = 25.5 and status = 'pending' and listing_id = tests.id('phone_live')
     and title = 'Phone A'
   from public.buyer_request_offers where id = tests.id('phone_offer')),
  'the offer keeps the first price and the listing title');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request_offer'
      and entity_type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and user_id = tests.id('buyer')
      and title_en = 'New offer on your request'
      and title_ar = 'عرض جديد على طلبك'),
  1,
  'the buyer is notified once for that offer');
select tests.put_object('buyer-request-images', tests.id('phone_seller')::text || '/offer.jpg');
select tests.login(tests.id('phone_seller'));
set role authenticated;
select tests.set_id('offer_image', (
  public.add_buyer_request_offer_image(
    tests.id('phone_offer'), tests.id('phone_seller')::text || '/offer.jpg', 0)
).id);
reset role;

select tests.login(tests.id('phone_quiet'));
set role authenticated;
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('phones_request'), 15, 'Reserved set', 'Cannot attach',
       null, tests.id('quiet_listing')) $$,
  'a reserved listing cannot be attached', '23514', 'invalid_listing');
select tests.set_id('quiet_offer', (
  public.create_buyer_request_offer(
    tests.id('phones_request'), 18, 'Loose handset', 'No listing attached')
).id);
reset role;

select tests.login(tests.id('phone_seller_2'));
set role authenticated;
select tests.set_id('phone_2_offer', (
  public.create_buyer_request_offer(
    tests.id('phones_request'), 22, 'Second handset', 'Ready today')
).id);
reset role;

select tests.login(tests.id('phone_seller_3'));
set role authenticated;
select tests.set_id('phone_3_offer', (
  public.create_buyer_request_offer(
    tests.id('phones_request'), 19, 'Third handset', 'Can withdraw')
).id);
reset role;

select tests.login(tests.id('furniture_seller'));
set role authenticated;
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('phones_request'), 10, 'Sofa instead', 'Wrong category') $$,
  'an unrelated seller cannot offer', '42501', 'seller_not_eligible');
reset role;

select tests.login(tests.id('computer_seller'));
set role authenticated;
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('phones_request'), 10, 'Laptop instead', 'Wrong subcategory') $$,
  'a sibling category cannot offer on a subcategory request', '42501', 'seller_not_eligible');
reset role;

select tests.login(tests.id('buyer'));
set role authenticated;
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('phones_request'), 10, 'My own', 'No') $$,
  'the buyer cannot offer on their own request', '23514', 'cannot_offer_on_own_request');
select tests.eq(
  (select count(*)::integer from public.list_buyer_request_offers(tests.id('phones_request'))),
  4,
  'the buyer sees every offer');
select tests.eq(
  (public.accept_buyer_request_offer(tests.id('phone_offer'))).status,
  'accepted',
  'the buyer can accept a pending offer');
select tests.eq(
  (public.reject_buyer_request_offer(tests.id('phone_2_offer'))).status,
  'rejected',
  'the buyer can decline a pending offer');
select tests.throws(
  $$ select public.accept_buyer_request_offer(tests.id('phone_2_offer')) $$,
  'a declined offer cannot be accepted', '23514', 'invalid_offer_status');
reset role;

select tests.login(tests.id('phone_seller_3'));
set role authenticated;
select tests.eq(
  (public.withdraw_buyer_request_offer(tests.id('phone_3_offer'))).status,
  'withdrawn',
  'the seller can withdraw a pending offer');
select tests.eq(
  (select count(*)::integer from public.buyer_request_offers
    where request_id = tests.id('phones_request')
      and seller_id <> tests.id('phone_seller_3')),
  0,
  'a seller cannot read the other offers');
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request_offer_status'
      and user_id = tests.id('phone_seller')
      and entity_type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and title_en = 'Your offer was accepted'
      and title_ar = 'تم قبول عرضك'),
  1,
  'accepting an offer notifies that seller');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request_offer_status'
      and user_id = tests.id('phone_seller_2')
      and entity_type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and title_en = 'Your offer was declined'
      and title_ar = 'تم رفض عرضك'),
  1,
  'declining an offer notifies that seller');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'buyer_request_offer_status'
      and user_id = tests.id('buyer')
      and entity_type = 'buyer_request'
      and entity_id = tests.id('phones_request')
      and title_en = 'An offer was withdrawn'
      and title_ar = 'تم سحب عرض'),
  1,
  'withdrawing an offer notifies the buyer');

select tests.login(tests.id('phone_seller'));
set role authenticated;
select tests.throws(
  $$ select public.accept_buyer_request_offer(tests.id('quiet_offer')) $$,
  'the seller cannot accept an offer', 'PT404', 'offer_not_found');
reset role;

-- Closing stops new offers. A pending offer on the parent is told.
select tests.login(tests.id('electronics_seller'));
set role authenticated;
select tests.set_id('parent_offer', (
  public.create_buyer_request_offer(
    tests.id('parent_request'), 40, 'Speaker set', 'From my listing')
).id);
reset role;
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.eq(
  (public.close_buyer_request(tests.id('parent_request'))).status,
  'closed',
  'the buyer can close an open request');
reset role;
select tests.ok(
  (select status = 'closed' and closed_by = tests.id('buyer') and closed_at is not null
   from public.buyer_requests where id = tests.id('parent_request')),
  'closing records who closed the request and when');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('electronics_seller')
      and entity_id = tests.id('parent_request')
      and title_en = 'A Find It For Me request was closed'),
  1,
  'a seller with a pending offer is told that the request closed');

select tests.login(tests.id('computer_seller'));
set role authenticated;
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('parent_request'), 12, 'Too late', 'Closed') $$,
  'a closed request rejects offers', '23514', 'buyer_request_closed');
select tests.eq(
  (select count(*)::integer from public.list_matching_buyer_requests()),
  0,
  'a closed parent request leaves the computer seller with nothing');
reset role;

select tests.login(tests.id('phone_watcher'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.buyer_requests),
  1,
  'a matching seller still sees the open phone request');
reset role;
select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 2,
  'an administrator still sees a closed request');
reset role;

-- Images stay in the uploader folder and follow the request's readers.
select tests.put_object('buyer-request-images', tests.id('buyer')::text || '/shot.jpg');
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.lives(
  $$ insert into storage.objects (bucket_id, name)
     values ('buyer-request-images', tests.id('buyer')::text || '/own.jpg') $$,
  'the buyer can upload into their own folder');
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('buyer-request-images', tests.id('stranger')::text || '/own.jpg') $$,
  'the buyer cannot upload into another person folder', '42501');
select tests.set_id('request_image', (
  public.add_buyer_request_image(
    tests.id('phones_request'), tests.id('buyer')::text || '/shot.jpg', 0)
).id);
reset role;

select tests.login(tests.id('phone_seller'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.buyer_request_images
    where request_id = tests.id('phones_request')),
  1,
  'a matching seller can see the request photo');
select tests.eq(
  (select count(*)::integer from public.buyer_request_offer_images),
  1,
  'a seller can see their own offer photo');
reset role;

select tests.login(tests.id('furniture_seller'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_request_images), 0,
  'an unrelated seller cannot see request photos');
select tests.eq((select count(*)::integer from public.buyer_request_offer_images), 0,
  'an unrelated seller cannot see offer photos');
reset role;

select tests.login(tests.id('buyer'));
set role authenticated;
select public.remove_buyer_request_image(tests.id('request_image'));
reset role;
select tests.ok(
  exists (
    select 1 from private.storage_cleanup_queue
    where bucket_id = 'buyer-request-images'
      and object_name = tests.id('buyer')::text || '/shot.jpg'
  ),
  'removing a photo queues the stored file');

-- Past the deadline, then swept.
reset role;
update public.buyer_requests
set expires_at = now() - interval '1 minute'
where id = tests.id('phones_request');
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.throws(
  $$ select public.accept_buyer_request_offer(tests.id('quiet_offer')) $$,
  'an offer cannot be accepted after the deadline', '23514', 'buyer_request_expired');
reset role;
select tests.eq(private.expire_buyer_requests(), 1, 'the sweeper expires the due request');
select tests.eq(private.expire_buyer_requests(), 0, 'the sweeper is safe to repeat');
select tests.eq(
  (select status from public.buyer_requests where id = tests.id('phones_request')),
  'expired',
  'the phone request is expired');
select tests.ok(
  (select closed_at is not null and closed_by is null
   from public.buyer_requests where id = tests.id('phones_request')),
  'expiry closes the request without naming a person');

select tests.login(tests.id('phone_seller_3'));
set role authenticated;
select tests.throws(
  $$ select public.create_buyer_request_offer(
       tests.id('phones_request'), 21, 'After expiry', 'Too late') $$,
  'an expired request rejects offers', '23514', 'buyer_request_closed');
reset role;

select tests.login(tests.id('phone_watcher'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 0,
  'a matching seller loses the request once it expires');
reset role;
select tests.login(tests.id('phone_seller'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 1,
  'a seller who offered can still read the expired request');
reset role;
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 2,
  'the buyer still sees an expired request');
reset role;
select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.buyer_requests), 2,
  'an administrator still sees an expired request');
reset role;

-- The same client id is idempotent per buyer, not globally.
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.set_id('buyer_shared', (
  public.create_buyer_request(
    p_title => 'Need a tutor',
    p_description => 'Evening lessons',
    p_category_id => (select id from public.categories where slug = 'education'),
    p_expires_at => now() + interval '4 days',
    p_client_request_id => tests.id('shared_client')
  )
).id);
reset role;
select tests.login(tests.id('other_buyer'));
set role authenticated;
select tests.set_id('other_shared', (
  public.create_buyer_request(
    p_title => 'Need a tutor too',
    p_description => 'Morning lessons',
    p_category_id => (select id from public.categories where slug = 'education'),
    p_expires_at => now() + interval '4 days',
    p_client_request_id => tests.id('shared_client')
  )
).id);
reset role;
select tests.ok(
  tests.id('buyer_shared') is distinct from tests.id('other_shared'),
  'two buyers can reuse the same client request id');
select tests.eq(
  (select count(*)::integer from public.notifications
    where entity_id in (tests.id('buyer_shared'), tests.id('other_shared'))
      and type = 'buyer_request'),
  0,
  'a category with no live listings notifies nobody');

select tests.finish();
rollback;
