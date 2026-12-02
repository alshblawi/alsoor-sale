-- Verification, renewal, and announcement audience filters.
begin;

select tests.set_id('ada', tests.create_user('ada-notice@example.com', 'Ada'));
select tests.set_id('nora', tests.create_user('nora-notice@example.com', 'Nora'));
select tests.set_id('owner', tests.create_user('owner-notice@example.com', 'Owner'));
select tests.set_id('admin', tests.create_user('admin-notice@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'notice-co'));
select tests.set_id('bike', tests.create_live_listing(tests.id('ada'), 'Notice bike'));

update public.profiles
set country_id = (select id from public.countries where code = 'KW'),
    account_type = 'personal'
where id = tests.id('ada');
update public.profiles
set country_id = (select id from public.countries where code = 'AE'),
    account_type = 'company'
where id = tests.id('nora');
update public.profiles
set country_id = (select id from public.countries where code = 'KW'),
    account_type = 'company'
where id = tests.id('owner');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_profile_verification(tests.id('nora'), true) $$,
  'a member cannot verify an account', '42501', 'admin_required');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_profile_verification(tests.id('ada'), true);
select public.admin_set_company_verification(tests.id('co'), true);
select tests.throws(
  $$ select public.admin_publish_announcement(
       'Hi', 'مرحبا', null, null, null, '{}', '{guest}', '{}', '{}') $$,
  'an unknown audience is rejected', '23514', 'invalid_announcement');
select tests.eq(
  public.admin_publish_announcement(
    'Kuwait companies', 'شركات الكويت', 'Body', 'نص', null,
    array[(select id from public.countries where code = 'KW')],
    array['company'],
    '{}',
    '{}'
  ),
  1,
  'country and account type apply together');
select tests.eq(
  public.admin_publish_announcement(
    'One person', 'شخص', null, null, null,
    '{}', '{}', array[tests.id('nora')], '{}'
  ),
  1,
  'an announcement can target one person');
select tests.eq(
  public.admin_publish_announcement(
    'One company', 'شركة', null, null, null,
    '{}', '{}', '{}', array[tests.id('co')]
  ),
  1,
  'an announcement can target one company');
reset role;

select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('ada') and type = 'account_status'
    and title_en = 'Congratulations, your account has been verified'), 1,
  'an individual verification decision notifies that person');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('owner') and type = 'company_status'
    and title_en = 'Congratulations, your account has been verified'), 1,
  'a company verification decision notifies the owner');
select tests.eq((select count(*)::integer from public.notifications
  where title_en = 'Kuwait companies' and user_id = tests.id('owner')), 1,
  'the combined filter reaches the Kuwait company account');
select tests.eq((select count(*)::integer from public.notifications
  where title_en = 'Kuwait companies' and user_id = tests.id('ada')), 0,
  'the combined filter skips a personal account in the same country');
select tests.eq((select count(*)::integer from public.notifications
  where title_en = 'One person' and user_id = tests.id('nora')), 1,
  'the selected person receives the announcement');
select tests.eq((select count(*)::integer from public.notifications
  where title_en = 'One person' and user_id = tests.id('ada')), 0,
  'another person does not receive a direct announcement');
select tests.eq((select push_status::text from public.notifications
  where title_en = 'One person'), 'pending',
  'a new announcement stays pending until push delivery');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select push_pending from public.admin_list_announcements(20)
  where title_en = 'One person'), 1,
  'announcement statistics count pending pushes');
select tests.eq((select recipient_count from public.admin_list_announcements(20)
  where title_en = 'One company'), 1,
  'announcement statistics count recipients');
reset role;

update public.listings
set last_renewed_at = now()
where id = tests.id('bike');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('ada') and type = 'listing_renewed'), 1,
  'renewing a listing notifies the seller');
update public.listings
set title = title
where id = tests.id('bike');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('ada') and type = 'listing_renewed'), 1,
  'editing a listing does not send another renewal notice');

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_profile_verification(tests.id('ada'), false);
select public.admin_set_profile_verification(tests.id('ada'), true);
select public.admin_set_profile_verification(tests.id('ada'), false);
select public.admin_set_profile_verification(tests.id('ada'), true);
select public.admin_set_profile_verification(tests.id('ada'), true);
select public.admin_set_profile_verification(tests.id('nora'), false);
select public.admin_set_company_verification(tests.id('co'), false);
select public.admin_set_company_verification(tests.id('co'), true);
select public.admin_set_company_verification(tests.id('co'), false);
select public.admin_set_company_verification(tests.id('co'), true);
select public.admin_set_company_verification(tests.id('co'), true);
reset role;
select tests.eq((select is_verified from public.profiles where id = tests.id('ada')), true,
  'an administrator can verify, revoke, and verify the same account again');
select tests.eq((select is_verified from public.profiles where id = tests.id('nora')), false,
  'removing verification from an unverified account stays unverified');
select tests.eq((select is_verified from public.companies where id = tests.id('co')), true,
  'company verification can be repeated after it is removed');
select tests.ok((select count(*) >= 4 from public.moderation_actions
  where target_id = tests.id('ada')
    and action_type in ('profile_verified', 'profile_unverified')),
  'each profile verification decision stays in the audit history');

select tests.login(tests.id('nora'));
set role authenticated;
select tests.throws(
  $$ select public.admin_list_announcements(5) $$,
  'a member cannot read announcement statistics', '42501', 'admin_required');
reset role;

select tests.finish();
rollback;
