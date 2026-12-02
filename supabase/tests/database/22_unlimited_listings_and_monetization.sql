-- Launch listings are not capped at three. The price catalog stays off
-- unless an administrator changes it. A company label is not approval.
begin;

select tests.set_id('seller', tests.create_user('quota-seller@example.com', 'Seller'));
select tests.set_id('stranger', tests.create_user('quota-stranger@example.com', 'Stranger'));
select tests.set_id('admin', tests.create_user('quota-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('approved', tests.create_approved_company(tests.id('stranger'), 'quota-approved'));

select tests.eq(
  (select value from public.app_settings where key = 'individual_active_listing_limit'),
  0,
  'the individual listing cap is unlimited');
select tests.eq(
  (select count(*)::integer from public.monetization_services
   where enabled = false and price = 0 and currency = 'KWD'),
  7,
  'all seven services stay disabled and free');

select tests.set_id('l1', tests.create_live_listing(tests.id('seller'), 'Quota one'));
select tests.set_id('l2', tests.create_live_listing(tests.id('seller'), 'Quota two'));
select tests.set_id('l3', tests.create_live_listing(tests.id('seller'), 'Quota three'));
select tests.set_id('l4', tests.create_live_listing(tests.id('seller'), 'Quota four'));
select tests.eq(
  (select count(*)::integer from public.listings
   where owner_id = tests.id('seller') and status = 'active'),
  4,
  'an individual can publish beyond three listings');
select tests.create_live_listing(tests.id('stranger'), 'Company one', 'miscellaneous', tests.id('approved'));
select tests.create_live_listing(tests.id('stranger'), 'Company two', 'miscellaneous', tests.id('approved'));
select tests.create_live_listing(tests.id('stranger'), 'Company three', 'miscellaneous', tests.id('approved'));
select tests.create_live_listing(tests.id('stranger'), 'Company four', 'miscellaneous', tests.id('approved'));
select tests.eq(
  (select count(*)::integer from public.listings
   where company_id = tests.id('approved') and status = 'active'),
  4,
  'an approved company can publish beyond three listings');

select tests.login(tests.id('seller'));
set role authenticated;
update public.profiles set account_type = 'company' where id = tests.id('seller');
select tests.eq(
  (select account_type::text from public.profiles where id = tests.id('seller')),
  'company',
  'the account label can record a company choice');
with ins as (
  insert into public.companies (slug, name_en, country_id, phone, email)
  values ('quota-pending', 'Quota Pending', tests.id('kw'), '+96550000004', 'quota@example.com')
  returning id
)
select tests.set_id('pending', id) from ins;
select tests.throws($$
  insert into public.listings (company_id, category_id, country_id, title, description)
  values (tests.id('pending'), tests.id('misc'), tests.id('kw'), 'Pending company ad', 'Still waiting') $$,
  'a company label does not let a pending company publish', '23514', 'company_cannot_publish');
select tests.throws($$
  insert into public.listings (company_id, category_id, country_id, title, description)
  values (tests.id('approved'), tests.id('misc'), tests.id('kw'), 'Borrowed company ad', 'Not a member') $$,
  'a company label does not publish for another company', '42501');
select tests.throws($$
  select public.admin_set_monetization_service('individual_listing', true, 1, 'KWD') $$,
  'a member cannot change service prices', '42501', 'admin_required');
select tests.throws($$
  update public.monetization_services set enabled = true where key = 'individual_listing' $$,
  'a member cannot write the price catalog', '42501');
reset role;

select tests.login_service();
set role service_role;
select tests.throws($$
  update public.monetization_services set enabled = true where key = 'company_listing' $$,
  'the service role cannot rewrite prices directly', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives($$
  select public.admin_set_monetization_service('featured_listing', false, 1.500, 'KWD') $$,
  'an administrator can store a price while the service stays off');
select tests.throws($$
  select public.admin_set_monetization_service('featured_listing', true, 1.2345, 'KWD') $$,
  'a price with extra fractions is rejected', '23514', 'invalid_setting');
reset role;
select tests.eq(
  (select enabled from public.monetization_services where key = 'featured_listing'),
  false,
  'storing a price does not enable the service');
select tests.eq(
  (select price from public.monetization_services where key = 'featured_listing'),
  1.500,
  'the stored price keeps three decimal places');
select tests.ok(
  exists (
    select 1 from public.admin_audit_logs
    where admin_id = tests.id('admin') and action = 'monetization_updated'
  ),
  'a price change is written to the admin audit log');

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_app_setting('individual_active_listing_limit', 2);
reset role;
select tests.throws($$
  select tests.create_live_listing(tests.id('seller'), 'Quota five') $$,
  'an administrator can restore a listing cap without deleting live ads',
  '23514', 'active_listing_limit_reached');
select tests.eq(
  (select count(*)::integer from public.listings
   where owner_id = tests.id('seller') and status = 'active'),
  4,
  'restoring a cap does not remove listings already published');

select tests.finish();
rollback;
