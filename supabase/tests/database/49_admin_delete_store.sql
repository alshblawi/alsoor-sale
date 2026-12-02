-- Permanent store deletion is administrator-only and leaves other stores alone.
begin;

select tests.set_id('owner', tests.create_user('delete-owner@example.com', 'Owner'));
select tests.set_id('buyer', tests.create_user('delete-buyer@example.com', 'Buyer'));
select tests.set_id('member', tests.create_user('delete-member@example.com', 'Member'));
select tests.set_id('admin', tests.create_user('delete-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.login(tests.id('admin'));
set role authenticated;
select tests.set_id('store', store_id)
from public.admin_provision_digital_store(tests.id('owner'), 'Harbor', '');
select tests.set_id('other', store_id)
from public.admin_provision_digital_store(tests.id('buyer'), 'North Shop', '');
reset role;
insert into public.store_products (store_id, title, description, price_fils, stock_qty)
values (tests.id('other'), 'Kept', '', 1000, 1);
insert into public.store_products (store_id, title, description, price_fils, stock_qty)
values (tests.id('store'), 'Gone', '', 500, 1);
insert into public.store_orders (
  store_id, buyer_id, product_id, quantity, unit_price_fils, idempotency_key
)
select tests.id('store'), tests.id('buyer'), id, 1, 500, 'delete-store-order'
from public.store_products
where store_id = tests.id('store') and title = 'Gone';

select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.admin_delete_store(tests.id('store')) $$,
  'an ordinary account cannot delete a store',
  '42501'
);

select tests.login(tests.id('admin'));
select tests.lives(
  $$ select public.admin_delete_store(tests.id('store')) $$,
  'an administrator can delete one store'
);
select tests.eq(
  (select count(*)::integer from public.digital_stores where id = tests.id('store')),
  0,
  'the selected store row is gone'
);
select tests.eq(
  (select count(*)::integer from public.digital_stores where id = tests.id('other')),
  1,
  'another store remains'
);
select tests.eq(
  (select count(*)::integer from public.store_products where title = 'Kept'),
  1,
  'the other store product remains'
);
select tests.eq(
  (select count(*)::integer from public.store_products where title = 'Gone'),
  0,
  'products of the deleted store are removed'
);
select tests.eq(
  (select count(*)::integer from public.store_orders where idempotency_key = 'delete-store-order'),
  0,
  'orders of the deleted store are removed'
);
select tests.eq(
  (select count(*)::integer from public.profiles where id = tests.id('buyer')),
  1,
  'the buyer account remains'
);
select tests.eq(
  (select count(*)::integer from public.store_audit_logs where store_id = tests.id('other')),
  1,
  'the other store audit log remains'
);
select tests.eq(
  (select count(*)::integer from public.store_audit_logs where store_id = tests.id('store')),
  0,
  'the deleted store audit rows are removed'
);
select tests.eq(
  (select count(*)::integer from public.admin_audit_logs
    where action = 'store_deleted' and entity_id = tests.id('store')),
  1,
  'the deletion is recorded in the admin audit log'
);

reset role;
rollback;
