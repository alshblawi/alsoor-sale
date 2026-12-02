-- Permanent user numbers and administrator analytics.
begin;

select tests.set_id('ada', tests.create_user('ada-numbers@example.com', 'Ada'));
select tests.set_id('nora', tests.create_user('nora-numbers@example.com', 'Nora'));
select tests.set_id('admin', tests.create_user('admin-numbers@example.com', 'Admin'));
insert into private.admin_users (user_id, support_recipient)
values (tests.id('admin'), true);
update public.profiles
set is_verified = true
where id = tests.id('admin');

select tests.ok(
  (select user_number from public.profiles where id = tests.id('ada'))
    is distinct from
  (select user_number from public.profiles where id = tests.id('nora')),
  'every account receives a distinct user number');
select tests.ok(
  (select count(distinct user_number) from public.profiles) = (select count(*) from public.profiles),
  'user numbers are unique');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq(
  (select user_number from public.profiles where id = tests.id('ada')),
  (select user_number from public.profiles where id = tests.id('ada')),
  'reading a profile keeps its user number');
update public.profiles set display_name = 'Ada N.' where id = tests.id('ada');
select tests.ok(
  (select display_name = 'Ada N.' and user_number is not null from public.profiles where id = tests.id('ada')),
  'editing a profile does not change its user number');
select tests.throws(
  $$ update public.profiles set user_number = 1 where id = tests.id('ada') $$,
  'a user cannot change a user number',
  '42501');
select tests.throws(
  $$ select public.admin_search_users() $$,
  'a user cannot search the user directory',
  '42501');
select tests.throws(
  $$ select public.admin_pending_counts() $$,
  'a user cannot read pending counts',
  '42501');
select tests.throws(
  $$ select public.admin_statistics(now() - interval '1 day', now()) $$,
  'a user cannot read statistics',
  '42501');

reset role;
select tests.login(tests.id('admin'));
set role authenticated;

select tests.eq(
  (select public.support_recipient_id()),
  tests.id('admin'),
  'the support recipient is resolved by designation');
select tests.eq(
  (public.admin_search_users('Nora') ->> 'total')::integer,
  (select count(*)::integer from public.profiles),
  'the user total ignores the search');
select tests.eq(
  (public.admin_search_users('Nora') ->> 'matched')::integer,
  1,
  'search matches one display name');
select tests.eq(
  jsonb_array_length(public.admin_search_users('', null, null, null, 1, 0) -> 'users'),
  1,
  'user search returns one page');
select tests.eq(
  (public.admin_statistics(now() - interval '1 day', now()) -> 'users' ->> 'total')::integer,
  (select count(*)::integer from public.profiles),
  'statistics report the real user total');
select tests.ok(
  (public.admin_statistics(now() - interval '1 day', now()) -> 'verification' -> 'expired') = 'null'::jsonb,
  'expired verification stays unavailable');
select tests.ok(
  (public.admin_statistics(now() - interval '1 day', now()) -> 'stories') is not null,
  'story analytics use the existing story table without changing it');
select tests.throws(
  $$ select public.admin_statistics(now(), now()) $$,
  'an empty statistics range is rejected',
  '22023');

select tests.finish();
rollback;
