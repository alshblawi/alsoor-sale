-- Leaf samples and attestation grants.
-- Runs in one transaction and rolls back. It does not touch a remote database.
begin;

select tests.set_id('member', tests.create_user('leaf-member@example.com', 'Member'));
select tests.set_id('admin', tests.create_user('leaf-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.eq(
  (select count(*)::integer from private.simulated_leaf('vehicles')),
  0,
  'a parent category is not a generation target'
);
select tests.eq(
  (select slug from private.simulated_leaf('electronics-pc-keyboards')),
  'electronics-pc-keyboards',
  'an active leaf subcategory is a generation target'
);

create temp table member_before as
select count(*)::integer as n
from public.listings
where listing_origin = 'member';

select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.admin_generate_simulated_listings('electronics-pc-keyboards') $$,
  'a member cannot generate samples',
  '42501'
);
select tests.throws(
  $$ select public.issue_signup_attest_challenge(tests.id('member')) $$,
  'a signed-in user cannot issue an attestation challenge',
  '42501'
);
select tests.throws(
  $$ select public.admin_delete_simulated_listings(array[]::uuid[]) $$,
  'a member cannot delete samples',
  '42501'
);
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws(
  $$ select public.admin_generate_simulated_listings('vehicles') $$,
  'sample generation stays disabled for a parent category',
  '42501'
);
select tests.throws(
  $$ select public.admin_generate_simulated_listings('electronics-pc-keyboards') $$,
  'sample generation stays disabled for a leaf category',
  '42501'
);
select tests.eq(
  (select count(*)::integer from public.listings where listing_origin = 'simulated'),
  0,
  'a disabled generator creates no samples'
);
select tests.eq(
  (select n from member_before),
  (select count(*)::integer from public.listings where listing_origin = 'member'),
  'member listings stay unchanged'
);
reset role;

set role service_role;
select tests.set_id(
  'challenge',
  ((public.issue_signup_attest_challenge(tests.id('member')))->>'id')::uuid
);
select tests.eq(
  public.consume_signup_attest_challenge(tests.id('member'), tests.id('challenge')),
  true,
  'a fresh challenge is consumed once'
);
select tests.eq(
  public.consume_signup_attest_challenge(tests.id('member'), tests.id('challenge')),
  false,
  'the same challenge cannot be replayed'
);
select tests.eq(
  public.bind_signup_attest_key(tests.id('member'), 'device-key-1'),
  'bound',
  'the first account binds the attestation key'
);
select tests.eq(
  public.bind_signup_attest_key(tests.id('admin'), 'device-key-1'),
  'other_user',
  'another account cannot reuse the key'
);
reset role;

select tests.finish();
rollback;
