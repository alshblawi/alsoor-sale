-- Store positions are administrator-only and shift the other stores.
begin;

select tests.set_id('owner', tests.create_user('order-owner@example.com', 'Owner'));
select tests.set_id('second', tests.create_user('order-second@example.com', 'Second'));
select tests.set_id('third', tests.create_user('order-third@example.com', 'Third'));
select tests.set_id('member', tests.create_user('order-member@example.com', 'Member'));
select tests.set_id('admin', tests.create_user('order-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.login(tests.id('admin'));
set role authenticated;
select tests.set_id('first', store_id)
from public.admin_provision_digital_store(tests.id('owner'), 'Zebra', '');
select tests.set_id('middle', store_id)
from public.admin_provision_digital_store(tests.id('second'), 'Amber', '');
select tests.set_id('last', store_id)
from public.admin_provision_digital_store(tests.id('third'), 'متجر', '');
reset role;

select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_store_position(tests.id('last'), 1) $$,
  'a store owner or member cannot change store order',
  '42501'
);
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_store_position(tests.id('last'), 0) $$,
  'a position below 1 is rejected'
);
select tests.throws(
  $$ select public.admin_set_store_position(tests.id('last'), 100000) $$,
  'a position past the store count is rejected'
);

select set_config(
  'test.store_target',
  (
    select (ranked.pos - 2)::text
    from (
      select id, row_number() over (order by display_order, id) as pos
      from public.digital_stores
    ) ranked
    where ranked.id = tests.id('last')
  ),
  true
);

select tests.lives(
  format(
    'select public.admin_set_store_position(%L::uuid, %s)',
    tests.id('last')::text,
    current_setting('test.store_target')
  ),
  'an administrator can move a store upward'
);

select tests.eq(
  (
    select ranked.pos
    from (
      select id, row_number() over (order by display_order, id) as pos
      from public.digital_stores
    ) ranked
    where ranked.id = tests.id('last')
  ),
  current_setting('test.store_target')::integer,
  'the moved store occupies the requested position'
);
select tests.eq(
  (select count(*)::integer from (
     select display_order from public.digital_stores group by display_order having count(*) > 1
   ) dupes),
  0,
  'positions stay unique'
);
select tests.eq(
  (select count(*)::integer from public.digital_stores where name = 'Zebra'),
  1,
  'reordering does not rename or duplicate a store'
);
select tests.eq(
  (select owner_id from public.digital_stores where id = tests.id('first')),
  tests.id('owner'),
  'reordering does not change ownership'
);
reset role;

select tests.finish();
rollback;
