-- Store type is admin-only. Switching type keeps products and orders.
begin;

select tests.set_id('owner', tests.create_user('type-owner@example.com', 'Owner'));
select tests.set_id('buyer', tests.create_user('type-buyer@example.com', 'Buyer'));
select tests.set_id('admin', tests.create_user('type-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.login(tests.id('admin'));
set role authenticated;
select tests.set_id('store', store_id)
from public.admin_provision_digital_store(tests.id('owner'), 'Typed Shop', '');
select tests.eq(
  (select store_type from public.digital_stores where id = tests.id('store')),
  'internal',
  'a new store is internal');

select tests.login(tests.id('owner'));
select tests.throws(
  $$ update public.digital_stores set store_type = 'external' where id = tests.id('store') $$,
  'an owner cannot change the store type', '42501');
select tests.throws(
  $$ update public.digital_stores set external_website_url = 'javascript:alert(1)' where id = tests.id('store') $$,
  'an unsafe website is rejected', '23514');
select tests.lives(
  $$ update public.digital_stores set external_website_url = 'https://shop.example/path' where id = tests.id('store') $$,
  'an owner can save a public https website');

select tests.login(tests.id('admin'));
select tests.throws(
  $$ select public.admin_set_store_type(tests.id('store'), 'external', 'http://shop.example') $$,
  'an active external store needs https', '23514');
select tests.lives(
  $$ select public.admin_set_store_type(tests.id('store'), 'external', 'https://shop.example/path') $$,
  'an administrator can switch a store to an external website');
select tests.eq(
  (select store_type from public.digital_stores where id = tests.id('store')),
  'external',
  'the store type is external');

insert into public.store_products (store_id, title, description, price_fils, stock_qty)
values (tests.id('store'), 'Kept', '', 1000, 2);
select tests.lives(
  $$ select public.admin_set_store_type(tests.id('store'), 'internal', null) $$,
  'switching back to internal keeps the catalog');
select tests.eq(
  (select count(*)::integer from public.store_products where store_id = tests.id('store') and title = 'Kept'),
  1,
  'the product row is still there');
select tests.eq(
  (select external_website_url from public.digital_stores where id = tests.id('store')),
  'https://shop.example/path',
  'the saved website remains when the store returns internal');

reset role;
rollback;
