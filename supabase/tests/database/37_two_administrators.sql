-- Two administrators share every admin check. Official support notices go to one.
begin;

select tests.set_id('owner_admin', tests.create_user('owner-admin@example.com', 'Owner Admin'));
select tests.set_id('support_admin', tests.create_user('support-admin@example.com', 'Support Admin'));
select tests.set_id('member', tests.create_user('member-admin@example.com', 'Member'));
insert into private.admin_users (user_id, note) values
  (tests.id('owner_admin'), 'existing'),
  (tests.id('support_admin'), 'support');
update private.admin_users
set support_recipient = (user_id = tests.id('support_admin'));

select tests.login(tests.id('owner_admin'));
set role authenticated;
select tests.ok(public.current_user_is_admin(),
  'the existing administrator still passes the server admin check');
select tests.throws(
  $$ insert into private.admin_users (user_id) values (tests.id('member')) $$,
  'a signed-in user cannot grant administrator access',
  '42501');
reset role;

select tests.login(tests.id('support_admin'));
set role authenticated;
select tests.ok(public.current_user_is_admin(),
  'the support administrator passes the same server admin check');
reset role;

select tests.login(tests.id('member'));
set role authenticated;
select tests.ok(not public.current_user_is_admin(),
  'an ordinary account is not an administrator');
with t as (
  insert into public.support_tickets (subject, category)
  values ('Need help', 'account')
  returning id
)
select tests.set_id('ticket', id) from t;
insert into public.support_messages (ticket_id, body)
values (tests.id('ticket'), 'Please help');
reset role;

select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('support_admin')
    and type = 'support_reply'
    and entity_id = tests.id('ticket')), 1,
  'official support goes to the designated administrator');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('owner_admin')
    and type = 'support_reply'
    and entity_id = tests.id('ticket')), 0,
  'the other administrator is not notified of the support conversation');

select tests.login(tests.id('owner_admin'));
set role authenticated;
select tests.ok(
  (select count(*) > 0 from public.list_support_tickets(null, null, null)),
  'the other administrator can still open the support inbox');
reset role;
select tests.login(tests.id('support_admin'));
set role authenticated;
select tests.ok(
  (select count(*) > 0 from public.list_support_tickets(null, null, null)),
  'the support administrator can open the support inbox');
reset role;

-- The production assignment is idempotent and does not create accounts.
select tests.set_id('kept', tests.create_user('alshblawi92@gmail.com', 'Kept'));
select tests.set_id('desk', tests.create_user('alsoor@info.com', 'Desk'));
update public.profiles set is_verified = false, status = 'active'
where id in (tests.id('kept'), tests.id('desk'));

do $$
declare
  v_existing uuid;
  v_support uuid;
  v_existing_count integer;
  v_support_count integer;
begin
  select count(*) into v_existing_count
  from auth.users
  where email = 'alshblawi92@gmail.com' and deleted_at is null;
  select count(*) into v_support_count
  from auth.users
  where email = 'alsoor@info.com' and deleted_at is null;
  if v_existing_count <> 1 or v_support_count <> 1 then
    raise exception 'fixture_accounts_missing';
  end if;
  select id into v_existing from auth.users
  where email = 'alshblawi92@gmail.com' and deleted_at is null;
  select id into v_support from auth.users
  where email = 'alsoor@info.com' and deleted_at is null;
  insert into private.admin_users (user_id, note)
  values (v_existing, 'Existing Auth account alshblawi92@gmail.com')
  on conflict (user_id) do nothing;
  insert into private.admin_users (user_id, note)
  values (v_support, 'Existing Auth account alsoor@info.com')
  on conflict (user_id) do nothing;
  update private.admin_users set support_recipient = (user_id = v_support);
  update private.admin_users set support_recipient = (user_id = v_support);
end
$$;

select tests.eq((select count(*)::integer from auth.users
  where email = 'alshblawi92@gmail.com'), 1,
  'the existing account is not duplicated');
select tests.eq((select count(*)::integer from auth.users
  where email = 'alsoor@info.com'), 1,
  'the support account is not duplicated');
select tests.eq((select count(*)::integer from private.admin_users
  where user_id in (tests.id('kept'), tests.id('desk'))), 2,
  'both existing accounts are administrators');
select tests.eq((select user_id from private.admin_users where support_recipient),
  tests.id('desk'),
  'only alsoor@info.com receives official support');
select tests.ok(
  (select is_verified = false and status = 'active' from public.profiles
    where id = tests.id('kept')),
  'the existing profile and verification status stay unchanged');
select tests.ok(
  (select is_verified = false and status = 'active' from public.profiles
    where id = tests.id('desk')),
  'the support profile and verification status stay unchanged');

select tests.finish();
rollback;
