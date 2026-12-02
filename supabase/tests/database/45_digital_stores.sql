-- Digital stores: one store per owner, private dashboards, and unpaid requests.
begin;

select tests.set_id('owner', tests.create_user('store-owner@example.com', 'Owner'));
select tests.set_id('buyer', tests.create_user('store-buyer@example.com', 'Buyer'));
select tests.set_id('other', tests.create_user('store-other@example.com', 'Other'));
select tests.set_id('second', tests.create_user('store-second@example.com', 'Second'));
select tests.set_id('admin', tests.create_user('store-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.login(tests.id('owner'));
set role authenticated;
select tests.throws(
  $$ select * from public.admin_provision_digital_store(tests.id('owner'), 'North Shop', '') $$,
  'owners cannot provision a store', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.set_id('store', store_id), tests.eq(created, true, 'the first provision creates the store')
from public.admin_provision_digital_store(tests.id('owner'), 'North Shop', 'A digital storefront');
select tests.eq(
  (select created from public.admin_provision_digital_store(tests.id('owner'), 'North Shop', '')),
  false,
  'a second provision returns the same store');
select tests.eq(
  (select count(*)::integer from public.digital_stores where owner_id = tests.id('owner')),
  1,
  'an owner has one store');
select tests.lives(
  $$ select public.admin_assign_store_owner(tests.id('store'), tests.id('owner')) $$,
  'assigning the current owner leaves the store in place');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.set_id('other_store', store_id)
from public.admin_provision_digital_store(tests.id('second'), 'Second Shop', '');
select tests.throws(
  $$ select public.admin_assign_store_owner(tests.id('store'), tests.id('second')) $$,
  'an account cannot own two stores', '23505');
reset role;

select tests.logout();
set role anon;
select tests.eq(
  (select name from public.digital_stores where id = tests.id('store')),
  'North Shop',
  'an active store is public');
reset role;

select tests.login(tests.id('other'));
set role authenticated;
select tests.affects(
  $$ update public.digital_stores set name = 'Taken' where id = tests.id('store') $$,
  0,
  'another account cannot edit the store');
select tests.eq(
  (select count(*)::integer from public.store_orders where store_id = tests.id('store')),
  0,
  'another account cannot read the store orders');
reset role;

select tests.login(tests.id('owner'));
set role authenticated;
select tests.lives(
  $$ update public.digital_stores set description = 'Ready', is_open = true where id = tests.id('store') $$,
  'the owner edits branding fields');
select tests.throws(
  $$ update public.digital_stores set status = 'suspended' where id = tests.id('store') $$,
  'the owner cannot change the privileged status', '42501');
with ins as (
  insert into public.store_products (store_id, title, description, price_fils, stock_qty)
  values (tests.id('store'), 'Field notes', 'A digital notebook', 2500, 4)
  returning id
)
select tests.set_id('product', id) from ins;
with ins as (
  insert into public.store_offers (store_id, template, title, percent_off, ends_at)
  values (tests.id('store'), 'limited_time', 'Launch', 20, now() + interval '2 days')
  returning id
)
select tests.set_id('offer', id) from ins;
insert into public.store_offer_products (offer_id, product_id)
values (tests.id('offer'), tests.id('product'));
insert into public.store_offers (store_id, template, title, percent_off, starts_at, ends_at)
values (
  tests.id('store'), 'seasonal', 'Last season', 50,
  now() - interval '10 days', now() - interval '1 day'
);
reset role;

select tests.login(tests.id('buyer'));
set role authenticated;
select tests.set_id('order_row', (result ->> 'id')::uuid)
from (
  select public.place_store_order(
    tests.id('product'), null, 2, 'Please hold it', 'order-key-001'
  ) as result
) placed;
select tests.eq(
  (select unit_price_fils from public.store_orders where id = tests.id('order_row')),
  2000,
  'the server applies the live percentage and ignores the expired offer');
select tests.eq(
  (select stock_qty from public.store_products where id = tests.id('product')),
  2,
  'stock falls by the requested quantity');
select tests.eq(
  (select payment_collected from public.store_orders where id = tests.id('order_row')),
  false,
  'the request does not record a payment');
select tests.eq(
  (select (public.place_store_order(tests.id('product'), null, 2, '', 'order-key-001') ->> 'created')::boolean),
  false,
  'the same request key does not create a second order');
select tests.eq(
  (select stock_qty from public.store_products where id = tests.id('product')),
  2,
  'a repeated request does not take the stock twice');
select tests.throws(
  $$ select public.set_store_order_status(tests.id('order_row'), 'confirmed') $$,
  'the buyer cannot confirm the order', '42501');
reset role;

select tests.login(tests.id('other'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.store_orders where id = tests.id('order_row')),
  0,
  'a stranger cannot read the order');
select tests.throws(
  $$ select public.store_dashboard_summary(tests.id('store')) $$,
  'a stranger cannot open the dashboard', '42501');
reset role;

select tests.login(tests.id('owner'));
set role authenticated;
select tests.eq(
  (select (public.store_dashboard_summary(tests.id('store')) ->> 'pending')::integer),
  1,
  'the owner sees the pending request');
select tests.eq(
  (select (public.store_dashboard_summary(tests.id('store')) ->> 'payment_collected')::boolean),
  false,
  'the summary never claims payment was collected');
select tests.lives(
  $$ select public.set_store_order_status(tests.id('order_row'), 'confirmed') $$,
  'the owner confirms the request');
select tests.lives(
  $$ select public.set_store_order_status(tests.id('order_row'), 'completed') $$,
  'the owner completes the request');
select tests.throws(
  $$ select public.set_store_order_status(tests.id('order_row'), 'pending') $$,
  'a completed request cannot return to pending', '23514');
select tests.eq(
  (select (public.store_dashboard_summary(tests.id('store')) ->> 'completed_request_fils')::integer),
  4000,
  'completed value is the saved request total, not a payment');
select tests.lives(
  $$ select public.owner_bulk_store_products(array[tests.id('product')], 'archive') $$,
  'the owner archives the product');
reset role;

select tests.logout();
set role anon;
select tests.eq(
  (select count(*)::integer from public.store_products where id = tests.id('product')),
  0,
  'an archived product leaves the public storefront');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives(
  $$ select public.admin_set_store_status(tests.id('other_store'), 'suspended') $$,
  'an administrator suspends a store');
reset role;
select tests.logout();
set role anon;
select tests.eq(
  (select count(*)::integer from public.digital_stores where id = tests.id('other_store')),
  0,
  'a suspended store is not public');
reset role;

select tests.login(tests.id('second'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.store_orders where store_id = tests.id('store')),
  0,
  'another store owner cannot read these orders');
select tests.eq(
  (select id from public.digital_stores where id = tests.id('other_store')),
  tests.id('other_store'),
  'the owner can still open a suspended store');
reset role;

select tests.finish();
rollback;
