-- Public directory reads must survive the URL check used by the row policy.
-- Runs in one transaction and rolls back.
begin;

set role anon;
select tests.eq(
  (select count(*)::integer from public.digital_stores where status = 'active' and store_type = 'internal'),
  0,
  'anonymous visitors do not receive internal stores'
);
select tests.eq(
  (select count(*)::integer from public.digital_stores where status = 'suspended'),
  0,
  'anonymous visitors do not receive hidden stores'
);
reset role;

select tests.set_id('member', tests.create_user('directory-member@example.com', 'Member'));
select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ update public.digital_stores set name = 'changed' $$,
  'a member cannot edit stores',
  '42501'
);
reset role;

select tests.finish();
rollback;
