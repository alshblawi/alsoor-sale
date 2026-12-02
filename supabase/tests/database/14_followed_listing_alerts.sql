-- Follower alerts fire when a listing becomes publicly active, once each.
begin;

select tests.set_id('sam', tests.create_user('sam-alert@example.com', 'Sam'));
select tests.set_id('bea', tests.create_user('bea-alert@example.com', 'Bea'));
select tests.set_id('ada', tests.create_user('ada-alert@example.com', 'Ada'));
select tests.set_id('oscar', tests.create_user('oscar-alert@example.com', 'Oscar'));
select tests.set_id('blocked', tests.create_user('blocked-alert@example.com', 'Blocked'));
select tests.set_id('quiet', tests.create_user('quiet-alert@example.com', 'Quiet'));
select tests.set_id('banned', tests.create_user('banned-alert@example.com', 'Banned'));
select tests.set_id('electronics', (select id from public.categories where slug = 'electronics'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));

select tests.login(tests.id('bea'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('sam'));
reset role;
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('bea'));
reset role;
select tests.login(tests.id('bea'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('ada'));
reset role;
select tests.login(tests.id('blocked'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('sam'));
reset role;
select tests.login(tests.id('sam'));
set role authenticated;
insert into public.user_blocks (blocked_id) values (tests.id('blocked'));
reset role;
select tests.login(tests.id('quiet'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('sam'));
insert into public.notification_preferences (notification_type, in_app_enabled, push_enabled)
values ('followed_seller_listing', false, false);
reset role;
select tests.login(tests.id('banned'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('sam'));
reset role;
update public.profiles set status = 'banned' where id = tests.id('banned');

select tests.login(tests.id('sam'));
set role authenticated;
with ins as (
  insert into public.listings (category_id, country_id, title, price_kwd, contact_phone, contact_phone_published)
  values (tests.id('electronics'), tests.id('kw'), 'Draft camera', 90, '+96550000001', true)
  returning id
)
select tests.set_id('draft', id) from ins;
select tests.eq(
  (select count(*)::integer from public.notifications where type = 'followed_seller_listing'),
  0, 'a draft does not notify followers');
select tests.affects($$ update public.listings set title = 'Draft camera edited' where id = tests.id('draft') $$, 1,
  'editing a draft succeeds');
select tests.eq(
  (select count(*)::integer from public.notifications where type = 'followed_seller_listing'),
  0, 'editing a draft does not notify followers');
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('draft'), 'image', tests.id('draft')::text || '/cover.jpg', 0, 'image/jpeg');
select public.publish_listing(tests.id('draft'));
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('bea') and type = 'followed_seller_listing'
      and entity_type = 'listing' and entity_id = tests.id('draft')),
  1, 'a follower is notified once when the listing becomes active');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('sam') and type = 'followed_seller_listing'),
  0, 'the seller is not notified about their own listing');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('blocked') and type = 'followed_seller_listing'),
  0, 'a blocked follower is not notified');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('quiet') and type = 'followed_seller_listing'),
  0, 'a follower who turned the alert off is not notified');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('banned') and type = 'followed_seller_listing'),
  0, 'a banned follower is not notified');

select tests.login(tests.id('sam'));
set role authenticated;
select tests.affects($$ update public.listings set title = 'Draft camera published' where id = tests.id('draft') $$, 1,
  'editing an active listing succeeds');
reset role;
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'followed_seller_listing' and entity_id = tests.id('draft')),
  1, 'editing an active listing does not send another alert');
select tests.ok(private.process_event_outbox() >= 0, 'the outbox can run after publish');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('bea') and type = 'followed_seller_listing' and entity_id = tests.id('draft')),
  1, 'the outbox does not duplicate the follower alert');

update public.listings set status = 'suspended' where id = tests.id('draft');
select tests.eq(
  (select count(*)::integer from public.notifications
    where type = 'followed_seller_listing' and entity_id = tests.id('draft')),
  1, 'suspending a listing does not notify followers');

select tests.login(tests.id('oscar'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('sam'));
reset role;
update public.listings set status = 'active' where id = tests.id('draft');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('oscar') and type = 'followed_seller_listing' and entity_id = tests.id('draft')),
  1, 'a new follower is notified when the listing becomes public again');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('bea') and type = 'followed_seller_listing' and entity_id = tests.id('draft')),
  1, 'the original follower is not notified a second time');

-- Mutual follows notify each side about the other person's listing only.
select tests.login(tests.id('bea'));
set role authenticated;
with ins as (
  insert into public.listings (category_id, country_id, title, price_kwd, contact_phone, contact_phone_published)
  values (tests.id('electronics'), tests.id('kw'), 'Bea headphones', 40, '+96550000002', true)
  returning id
)
select tests.set_id('bea_listing', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('bea_listing'), 'image', tests.id('bea_listing')::text || '/cover.jpg', 0, 'image/jpeg');
select public.publish_listing(tests.id('bea_listing'));
reset role;
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada') and entity_id = tests.id('bea_listing')),
  1, 'a mutual follower receives the new listing');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('bea') and entity_id = tests.id('bea_listing')),
  0, 'mutual following does not notify the publisher');

select tests.login(tests.id('ada'));
set role authenticated;
with ins as (
  insert into public.listings (category_id, country_id, title, price_kwd, contact_phone, contact_phone_published)
  values (tests.id('electronics'), tests.id('kw'), 'Ada keyboard', 25, '+96550000003', true)
  returning id
)
select tests.set_id('ada_listing', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('ada_listing'), 'image', tests.id('ada_listing')::text || '/cover.jpg', 0, 'image/jpeg');
select public.publish_listing(tests.id('ada_listing'));
reset role;
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('bea') and entity_id = tests.id('ada_listing')),
  1, 'the other mutual follower receives that listing');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada') and entity_id = tests.id('ada_listing')),
  0, 'the second publisher is not notified');

-- Company listings notify company followers, not personal followers of the owner.
select tests.set_id('owner', tests.create_user('owner-alert@example.com', 'Owner'));
select tests.set_id('company_fan', tests.create_user('fan-alert@example.com', 'Fan'));
select tests.set_id('personal_fan', tests.create_user('personal-alert@example.com', 'Personal'));
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'alert-co'));
select tests.login(tests.id('company_fan'));
set role authenticated;
insert into public.follows (followed_company_id) values (tests.id('co'));
reset role;
select tests.login(tests.id('personal_fan'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('owner'));
reset role;
select tests.login(tests.id('owner'));
set role authenticated;
with ins as (
  insert into public.listings (company_id, category_id, country_id, title, price_kwd, contact_phone, contact_phone_published)
  values (tests.id('co'), tests.id('electronics'), tests.id('kw'), 'Company camera', 120, '+96550000004', true)
  returning id
)
select tests.set_id('co_listing', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('co_listing'), 'image', tests.id('co_listing')::text || '/cover.jpg', 0, 'image/jpeg');
select public.publish_listing(tests.id('co_listing'));
reset role;
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('company_fan') and entity_id = tests.id('co_listing')
      and entity_type = 'listing'),
  1, 'a company follower is notified when the company listing becomes active');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('personal_fan') and entity_id = tests.id('co_listing')),
  0, 'a personal follower is not notified about a company listing');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('owner') and entity_id = tests.id('co_listing')),
  0, 'the company owner is not notified about their own listing');

select tests.ok(
  (select p.prosrc from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname = 'notify') ~ 'in_app_enabled'
  and (select p.prosrc from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname = 'notify') ~* 'on conflict',
  'private.notify honors preferences and skips duplicate keys');
select tests.ok(
  (select p.prosrc from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname = 'notify_listing_followers') !~* 'limit\s+5000',
  'follower alerts are not capped at 5000');
select tests.ok(
  exists (
    select 1 from pg_index i
    join pg_class c on c.oid = i.indexrelid
    where c.relname = 'notifications_dedupe_key'
  ),
  'notification dedupe index is unchanged');

select tests.finish();
rollback;
