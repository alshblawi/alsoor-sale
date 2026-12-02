-- Homepage headline can be read by visitors and changed only by an administrator.
begin;

select tests.set_id('owner', tests.create_user('headline-owner@example.com', 'Headline Owner'));
select tests.set_id('admin', tests.create_user('headline-admin@example.com', 'Headline Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.eq(
  (select headline_en from public.homepage_copy),
  'Buy and Sell Across the Gulf',
  'the homepage starts with the current English headline');
select tests.eq(
  (select headline_ar from public.homepage_copy),
  'بيع واشتري في دول الخليج',
  'the homepage starts with the current Arabic headline');

select tests.login(tests.id('owner'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_homepage_copy('Owned', 'ملك') $$,
  'a normal account cannot edit the homepage headline',
  '42501');
select tests.throws(
  $$ update public.homepage_copy set headline_en = 'Owned' $$,
  'a direct update cannot change the homepage headline',
  '42501');
reset role;

select tests.logout();
set role anon;
select tests.eq(
  (select headline_en from public.homepage_copy),
  'Buy and Sell Across the Gulf',
  'a signed-out visitor can read the homepage headline');
select tests.throws(
  $$ select public.admin_set_homepage_copy('Anon', 'زائر') $$,
  'a signed-out visitor cannot edit the homepage headline',
  '42501',
  'permission denied for function admin_set_homepage_copy');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_homepage_copy('  Sell across Kuwait  ', '  بيع في الكويت  ');
reset role;

select tests.eq(
  (select headline_en from public.homepage_copy),
  'Sell across Kuwait',
  'an administrator saves the English headline');
select tests.eq(
  (select headline_ar from public.homepage_copy),
  'بيع في الكويت',
  'an administrator saves the Arabic headline');
select tests.eq(
  (select count(*)::integer from public.homepage_copy),
  1,
  'saving the headline does not create a second row');
select tests.ok(
  exists (
    select 1 from public.admin_audit_logs
    where action = 'homepage_copy_updated'
      and admin_id = tests.id('admin')
  ),
  'the headline change is audited');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_homepage_copy('', 'بيع') $$,
  'a blank headline is rejected',
  '23514',
  'invalid_homepage_copy');
reset role;

rollback;
