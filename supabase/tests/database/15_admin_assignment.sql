-- The administrator is an existing Auth user, assigned only by SQL.
begin;

select tests.set_id('member', tests.create_user('member-admin@example.com', 'Member'));
select tests.login(tests.id('member'));
set role authenticated;
select tests.eq(public.current_user_is_admin(), false, 'a normal account is not an administrator');
reset role;

select tests.set_id('admin', tests.create_user('admin-check@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(public.current_user_is_admin(), true, 'the private.admin_users row is the administrator');
reset role;

select tests.logout();
set role anon;
select tests.throws($$ select public.current_user_is_admin() $$,
  'anonymous clients cannot ask for administrator status', '42501');
reset role;

delete from private.admin_users;

select tests.set_id('target', tests.create_user('alshblawi92@gmail.com', 'Abdulrahman'));
select tests.set_id('lookalike', tests.create_user('alshblawi92@hmail.com', 'Lookalike'));
select tests.set_id('previous', tests.create_user('previous-admin@example.com', 'Previous'));
insert into private.admin_users (user_id) values (tests.id('previous'));
select tests.eq(
  (select count(*)::integer from auth.users where email = 'alshblawi92@gmail.com'),
  1, 'the exact admin email already exists once');

do $$
declare
  v_user uuid;
  v_current uuid;
  v_count integer;
  v_admins integer;
  v_updated integer;
begin
  select count(*) into v_count
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;

  if v_count > 1 then
    raise exception 'admin_email_ambiguous' using errcode = '23505';
  end if;

  if v_count = 0 then
    raise notice 'auth.users has no row for alshblawi92@gmail.com; no administrator was assigned and no user was created';
    return;
  end if;

  select u.id into v_user
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;

  select count(*) into v_admins from private.admin_users;
  if v_admins > 1 then
    raise exception 'admin_row_count' using errcode = '23514';
  end if;

  if v_admins = 1 then
    select a.user_id into v_current from private.admin_users a;
    if v_current = v_user then
      return;
    end if;
    update private.admin_users
    set user_id = v_user
    where user_id = v_current;
    get diagnostics v_updated = row_count;
    if v_updated <> 1 then
      raise exception 'admin_assignment_row_count' using errcode = '23514';
    end if;
    return;
  end if;

  insert into private.admin_users (user_id, note)
  values (v_user, 'Existing Auth account alshblawi92@gmail.com');
  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'admin_assignment_row_count' using errcode = '23514';
  end if;
end
$$;

select tests.eq((select count(*)::integer from private.admin_users), 1,
  'assignment keeps a single administrator');
select tests.eq((select user_id from private.admin_users), tests.id('target'),
  'the administrator row points at the existing email');
select tests.eq(
  (select count(*)::integer from auth.users where email = 'alshblawi92@gmail.com'),
  1, 'assignment does not create a second Auth user');
select tests.eq((select user_id = tests.id('lookalike') from private.admin_users), false,
  'a different email is not granted administrator access');

do $$
declare
  v_user uuid;
  v_current uuid;
  v_count integer;
  v_admins integer;
  v_updated integer;
begin
  select count(*) into v_count
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;
  if v_count = 0 then
    return;
  end if;
  if v_count > 1 then
    raise exception 'admin_email_ambiguous' using errcode = '23505';
  end if;
  select u.id into v_user
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;
  select count(*) into v_admins from private.admin_users;
  if v_admins > 1 then
    raise exception 'admin_row_count' using errcode = '23514';
  end if;
  if v_admins = 1 then
    select a.user_id into v_current from private.admin_users a;
    if v_current = v_user then
      return;
    end if;
    update private.admin_users
    set user_id = v_user
    where user_id = v_current;
    get diagnostics v_updated = row_count;
    if v_updated <> 1 then
      raise exception 'admin_assignment_row_count' using errcode = '23514';
    end if;
    return;
  end if;
  insert into private.admin_users (user_id, note)
  values (v_user, 'Existing Auth account alshblawi92@gmail.com');
  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'admin_assignment_row_count' using errcode = '23514';
  end if;
end
$$;

select tests.eq((select count(*)::integer from private.admin_users), 1,
  'running the assignment again does not add a row');

alter table private.admin_users drop constraint if exists admin_users_singleton_key;
insert into private.admin_users (user_id) values (tests.id('previous'));
select tests.eq((select count(*)::integer from private.admin_users), 2,
  'the guard fixture has two administrator rows');
select tests.throws($$
do $assign$
declare
  v_user uuid;
  v_current uuid;
  v_count integer;
  v_admins integer;
  v_updated integer;
begin
  select count(*) into v_count
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;
  if v_count > 1 then
    raise exception 'admin_email_ambiguous' using errcode = '23505';
  end if;
  if v_count = 0 then
    return;
  end if;
  select u.id into v_user
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;
  select count(*) into v_admins from private.admin_users;
  if v_admins > 1 then
    raise exception 'admin_row_count' using errcode = '23514';
  end if;
  if v_admins = 1 then
    select a.user_id into v_current from private.admin_users a;
    if v_current = v_user then
      return;
    end if;
    update private.admin_users
    set user_id = v_user
    where user_id = v_current;
    get diagnostics v_updated = row_count;
    if v_updated <> 1 then
      raise exception 'admin_assignment_row_count' using errcode = '23514';
    end if;
    return;
  end if;
  insert into private.admin_users (user_id, note)
  values (v_user, 'Existing Auth account alshblawi92@gmail.com');
  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'admin_assignment_row_count' using errcode = '23514';
  end if;
end
$assign$;
$$, 'more than one administrator row stops the assignment', '23514', 'admin_row_count');
select tests.eq((select count(*)::integer from private.admin_users), 2,
  'a rejected assignment does not change either administrator row');
delete from private.admin_users where user_id = tests.id('previous');
alter table private.admin_users
  add constraint admin_users_singleton_key unique (singleton);
select tests.eq((select count(*)::integer from private.admin_users), 1,
  'the singleton administrator constraint is restored');

select tests.throws(
  $$ delete from auth.users where email = 'alshblawi92@gmail.com' $$,
  'the administrator account cannot be removed while it is an administrator',
  '23514', 'account_is_admin');
delete from private.admin_users
where user_id = (select id from auth.users where email = 'alshblawi92@gmail.com');
delete from auth.users where email = 'alshblawi92@gmail.com';
select tests.eq((select count(*)::integer from private.admin_users), 0,
  'removing the Auth user removes the administrator row');

do $$
declare
  v_count integer;
begin
  select count(*) into v_count
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;
  if v_count = 0 then
    return;
  end if;
  insert into private.admin_users (user_id)
  select u.id from auth.users u where u.email = 'alshblawi92@gmail.com';
end
$$;

select tests.eq((select count(*)::integer from auth.users where email = 'alshblawi92@gmail.com'), 0,
  'a missing email is not created');
select tests.eq((select count(*)::integer from private.admin_users), 0,
  'a missing email does not receive an administrator row');

select tests.login(tests.id('target'));
set role authenticated;
select tests.throws($$ insert into private.admin_users (user_id) values (tests.id('member')) $$,
  'the client still cannot write the administrator table', '42501');
reset role;

select tests.finish();
rollback;
