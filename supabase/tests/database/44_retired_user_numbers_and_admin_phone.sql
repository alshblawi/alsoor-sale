-- Deleted user numbers stay retired, and only an administrator reads a profile phone.
begin;

select tests.set_id('kept', tests.create_user('kept-number@example.com', 'Kept'));
select tests.set_id('gone', tests.create_user('gone-number@example.com', 'Gone'));
select tests.set_id('member', tests.create_user('member-phone@example.com', 'Member'));
select tests.set_id('admin', tests.create_user('admin-phone@example.com', 'Admin'));
insert into private.admin_users (user_id, support_recipient)
values (tests.id('admin'), true);
update public.profiles
set is_verified = true
where id = tests.id('admin');

select tests.ok(
  (select user_number from public.profiles where id = tests.id('kept'))
    is distinct from
  (select user_number from public.profiles where id = tests.id('gone')),
  'existing accounts keep distinct numbers'
);

select tests.ok(
  (select count(*) from public.profiles where user_number is null) = 0,
  'every profile has a user number'
);

update public.user_contact_settings
set phone = '+96551112233'
where user_id = tests.id('kept');

select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.admin_profile_phone(tests.id('kept')) $$,
  'a member cannot read another profile phone',
  '42501'
);
select tests.eq(
  (select count(*)::integer from public.user_contact_settings where user_id = tests.id('kept')),
  0,
  'the contact table stays hidden from another member'
);
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(
  public.admin_profile_phone(tests.id('kept')),
  '+96551112233',
  'an administrator reads the saved profile phone'
);
select tests.eq(
  public.admin_profile_phone(tests.id('gone')),
  null,
  'a profile without a phone returns null'
);
reset role;

do $$
declare
  v_retired bigint;
  v_kept bigint;
begin
  select user_number into v_retired from public.profiles where id = tests.id('gone');
  select user_number into v_kept from public.profiles where id = tests.id('kept');
  delete from auth.users where id = tests.id('gone');
  if (select user_number from public.profiles where id = tests.id('kept')) is distinct from v_kept then
    raise exception 'a deletion changed another user number';
  end if;
  if not exists (
    select 1 from private.retired_user_numbers where user_number = v_retired
  ) then
    raise exception 'the deleted number was not retired';
  end if;
  perform tests.create_user('next-number@example.com', 'Next');
  if exists (
    select 1 from public.profiles where user_number = v_retired
  ) then
    raise exception 'a deleted user number was reused';
  end if;
end
$$;

select tests.finish();
rollback;
