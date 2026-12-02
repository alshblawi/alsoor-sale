-- Profiles, account lifecycle and the administrator model.
begin;

select tests.set_id('alice', tests.create_user('alice@example.com', 'Alice'));
select tests.set_id('bob', tests.create_user('bob@example.com', 'Bob'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.eq((select display_name from public.profiles where id = tests.id('alice')), 'Alice',
  'sign-up creates a profile from metadata');
select tests.ok(exists (select 1 from public.user_contact_settings where user_id = tests.id('alice'))
  and exists (select 1 from public.user_privacy_settings where user_id = tests.id('alice'))
  and exists (select 1 from public.user_presence where user_id = tests.id('alice')),
  'sign-up creates contact, privacy and presence rows');

-- Signed in as Alice --------------------------------------------------------
select tests.login(tests.id('alice'));
set role authenticated;

select tests.affects($$ update public.profiles set display_name = 'Alice A.' where id = tests.id('alice') $$, 1,
  'users can edit their own profile');
select tests.affects($$ update public.profiles set display_name = 'Hacked' where id = tests.id('bob') $$, 0,
  'users cannot edit other profiles');
select tests.throws($$ update public.profiles set status = 'active' where id = tests.id('alice') $$,
  'users cannot change their own status', '42501');
select tests.throws($$ update public.profiles set is_verified = true where id = tests.id('alice') $$,
  'users cannot verify themselves', '42501');
select tests.throws($$ update public.profiles set rating_avg = 5 where id = tests.id('alice') $$,
  'users cannot set their rating', '42501');
select tests.eq((select count(*)::integer from public.user_contact_settings where user_id = tests.id('bob')), 0,
  'contact details of others are private');
select tests.throws($$ insert into private.admin_users (user_id) values (tests.id('alice')) $$,
  'users cannot make themselves administrator', '42501');
select tests.throws($$ select public.admin_dashboard_stats() $$, 'non-admins cannot call admin RPCs', '42501');
select tests.throws($$ select public.admin_set_user_status(tests.id('bob'), 'banned', 'x') $$,
  'non-admins cannot ban users', '42501');
select tests.eq((select count(*)::integer from public.admin_audit_logs), 0, 'non-admins cannot read the audit log');

select tests.lives($$ select public.request_account_deletion('No longer needed') $$, 'users can request deletion');
select tests.throws($$ select public.request_account_deletion('again') $$,
  'only one open deletion request', '23514', 'deletion_already_requested');
select tests.lives($$ select public.cancel_account_deletion() $$, 'users can cancel deletion');
select tests.lives($$ select public.update_presence(true) $$, 'users update presence');
reset role;

-- Anonymous -----------------------------------------------------------------
select tests.logout();
set role anon;
select tests.ok((select count(*) from public.profiles) >= 3, 'profiles are publicly readable');
select tests.throws($$ select * from public.user_contact_settings $$, 'anon cannot read contact settings', '42501');
select tests.throws($$ select public.get_listing_contact(gen_random_uuid()) $$,
  'anon cannot fetch seller contact details', '42501');
reset role;

-- Administrator: email/password session, verified server-side ---------------
-- Forged claims in the JWT payload must not grant admin rights.
select set_config('request.jwt.claims', json_build_object(
  'sub', tests.id('alice'), 'role', 'authenticated', 'aal', 'aal2',
  'app_metadata', json_build_object('role', 'admin', 'is_admin', true),
  'user_metadata', json_build_object('role', 'admin'))::text, false);
select set_config('request.jwt.claim.sub', tests.id('alice')::text, false);
set role authenticated;
select tests.ok(not private.is_admin(), 'admin-looking JWT claims do not grant admin rights');
select tests.throws($$ select public.admin_dashboard_stats() $$, 'forged claims cannot call admin RPCs', '42501');
reset role;

select tests.logout();
set role anon;
select tests.ok(not private.is_admin(), 'anonymous sessions are never admin');
reset role;

update auth.users set email_confirmed_at = null where id = tests.id('admin');
select tests.login(tests.id('admin'));
set role authenticated;
select tests.ok(not private.is_admin(), 'admin account with an unconfirmed email is not admin');
reset role;
update auth.users set email_confirmed_at = now(), banned_until = now() + interval '1 day' where id = tests.id('admin');
select tests.login(tests.id('admin'));
set role authenticated;
select tests.ok(not private.is_admin(), 'admin account banned in Auth is not admin');
reset role;
update auth.users set banned_until = null where id = tests.id('admin');

-- Standard email/password session (aal1, no MFA factor).
select tests.login(tests.id('admin'));
set role authenticated;
select tests.ok(private.is_admin(), 'admin signed in with email and password is recognised');
select tests.ok((public.admin_dashboard_stats() -> 'users' ->> 'total')::integer >= 3, 'admin dashboard works');
select tests.throws($$ select public.admin_set_user_status(tests.id('admin'), 'banned', 'self') $$,
  'admin cannot sanction themselves', '23514');
select tests.lives($$ select public.admin_set_user_status(tests.id('bob'), 'banned', 'Spam') $$, 'admin bans a user');
select tests.ok((select count(*) from public.admin_audit_logs where entity_id = tests.id('bob')) = 1,
  'admin action is audited');
reset role;

select tests.eq((select status::text from public.profiles where id = tests.id('bob')), 'banned', 'ban applied');
select tests.ok(exists (select 1 from public.user_sanctions where user_id = tests.id('bob') and sanction_type = 'ban'),
  'ban recorded as a sanction');
select tests.throws($$ update public.admin_audit_logs set action = 'x' $$, 'audit log is append-only', '42501');
select tests.throws($$ delete from public.admin_audit_logs $$, 'audit log rows cannot be deleted', '42501');

select tests.login(tests.id('alice'));
set role authenticated;
select tests.eq((select count(*)::integer from public.profiles where id = tests.id('bob')), 0,
  'banned profiles are hidden from others');
reset role;

select tests.login(tests.id('bob'));
set role authenticated;
select tests.eq((select count(*)::integer from public.profiles where id = tests.id('bob')), 1,
  'banned users still see their own profile');
select tests.eq((select count(*)::integer from public.user_sanctions), 1, 'users see their own sanctions');
reset role;

select tests.finish();
rollback;
