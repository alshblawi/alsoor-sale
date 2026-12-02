-- Reaction notices, admin review alerts, and business-rule settings.
begin;

select tests.set_id('sam', tests.create_user('sam-desk@example.com', 'Sam'));
select tests.set_id('bea', tests.create_user('bea-desk@example.com', 'Bea'));
select tests.set_id('admin', tests.create_user('admin-desk@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('bike', tests.create_live_listing(tests.id('sam'), 'Desk bike'));

select tests.login(tests.id('bea'));
set role authenticated;
insert into public.listing_reactions (listing_id, reaction)
values (tests.id('bike'), 'up');
select tests.throws(
  $$ update public.listing_reactions set reaction = 'up'
     where listing_id = tests.id('bike') and user_id = tests.id('bea') $$,
  'a like cannot be edited',
  '42501');
reset role;

select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('sam') and type = 'listing_reaction'), 1,
  'a permanent like notifies the owner once');
select tests.login(tests.id('bea'));
set role authenticated;
select tests.throws(
  $$ update public.listing_reactions set reaction = 'down'
     where listing_id = tests.id('bike') and user_id = tests.id('bea') $$,
  'a like cannot become a dislike',
  '42501');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('sam') and type = 'listing_reaction'), 1,
  'a rejected change does not notify the owner again');
select tests.eq((select reaction_up_count from public.listing_stats where listing_id = tests.id('bike')), 1::bigint,
  'a rejected change leaves one up count');
select tests.eq((select reaction_down_count from public.listing_stats where listing_id = tests.id('bike')), 0::bigint,
  'a rejected change leaves the down count empty');
select tests.eq((select count(*)::integer from public.reviews), 0,
  'a reaction does not create a seller review');

select tests.login(tests.id('bea'));
set role authenticated;
insert into public.reports (target_type, listing_id, reason)
values ('listing', tests.id('bike'), 'spam');
reset role;

select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('admin') and type = 'report_update'), 1,
  'a report notifies the administrator');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('sam') and type = 'report_update'), 0,
  'the listing owner does not receive the admin report notice');

select tests.login(tests.id('bea'));
set role authenticated;
select tests.throws(
  $$ select public.admin_publish_announcement('Hello', 'مرحبا', null, null, null) $$,
  'a member cannot publish an announcement', '42501', 'admin_required');
select tests.throws(
  $$ select public.admin_set_app_setting('listing_duration_days', 10) $$,
  'a member cannot change a business rule', '42501', 'admin_required');
select tests.throws(
  $$ select public.admin_set_job_application_status(
       '00000000-0000-0000-0000-000000000000'::uuid, 'shortlisted', null) $$,
  'a member cannot change an application', '42501', 'admin_required');
select tests.throws(
  $$ select public.admin_set_case_status(
       '00000000-0000-0000-0000-000000000000'::uuid, 'closed', null) $$,
  'a member cannot change a moderation case', '42501', 'admin_required');
select tests.eq((select count(*)::integer from public.app_settings), 0,
  'a member cannot read the business rules');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.app_settings), 3,
  'the administrator reads the business rules');
select public.admin_set_app_setting('listing_duration_days', 10);
select tests.eq(
  public.admin_publish_announcement('Hello', 'مرحبا', 'Body', 'نص', null),
  3,
  'an announcement reaches every active account');
reset role;

select tests.eq(private.listing_duration(), interval '10 days',
  'listing duration follows the saved setting');
select tests.eq((select count(*)::integer from private.admin_users), 1,
  'publishing an announcement does not add an administrator');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_app_setting('listing_duration_days', 0) $$,
  'a business rule rejects a value outside its range', '23514', 'invalid_setting');
reset role;
select tests.eq(private.listing_duration(), interval '10 days',
  'an invalid business rule does not replace the saved setting');
select tests.login_service();
set role service_role;
select tests.throws(
  $$ update public.app_settings set value = 1 where key = 'listing_duration_days' $$,
  'the service role cannot rewrite business rules directly', '42501');
reset role;

select tests.login(tests.id('bea'));
set role authenticated;
with ins as (
  insert into public.companies (slug, name_en, country_id, phone, email)
  values ('desk-motors', 'Desk Motors', (select id from public.countries where code = 'KW'), '+96550000003', 'desk@example.com')
  returning id
)
select tests.set_id('company', id) from ins;
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('admin') and dedupe_key like 'company_pending:' || tests.id('company')::text || '%'), 1,
  'a new company notifies the administrator once');
update public.companies set status = 'rejected' where id = tests.id('company');
update public.companies set status = 'pending' where id = tests.id('company');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('admin') and dedupe_key like 'company_pending:' || tests.id('company')::text || '%'), 2,
  'a company returning to review notifies the administrator again');

select tests.set_id('job', tests.create_live_listing(tests.id('sam'), 'Desk role', 'jobs'));
insert into public.job_postings (listing_id, employment_type)
values (tests.id('job'), 'full_time');
select tests.login(tests.id('bea'));
set role authenticated;
with ins as (
  insert into public.job_applications (job_posting_id)
  values ((select id from public.job_postings where listing_id = tests.id('job')))
  returning id
)
select tests.set_id('application', id) from ins;
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_job_application_status(tests.id('application'), 'shortlisted', null);
select public.admin_set_job_application_status(tests.id('application'), 'shortlisted', null);
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('bea') and type = 'job_application_status'), 1,
  'repeating an application status does not notify again');
select tests.eq((select count(*)::integer from public.job_application_events
  where application_id = tests.id('application')), 2,
  'repeating an application status does not add another history row');
select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_job_application_status(tests.id('application'), 'rejected', null);
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('bea') and type = 'job_application_status'), 2,
  'a later application status notifies the applicant');
select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_job_application_status(tests.id('application'), 'shortlisted', null) $$,
  'a rejected application cannot be reopened', '23514', 'invalid_status_transition');
select tests.throws(
  $$ select public.admin_set_job_application_status(tests.id('application'), 'withdrawn', null) $$,
  'an administrator cannot withdraw an application', '23514', 'invalid_status_transition');

select tests.set_id('case', (select id from public.moderation_cases
  where target_type = 'listing' and target_id = tests.id('bike') and status = 'open'));
select public.admin_set_case_status(tests.id('case'), 'closed', 'Done');
select public.admin_set_case_status(tests.id('case'), 'closed', null);
select tests.eq((select resolution from public.moderation_cases where id = tests.id('case')), 'Done',
  'closing a case again keeps its resolution');
select tests.ok((select closed_at is not null from public.moderation_cases where id = tests.id('case')),
  'closing a case records when it closed');
select tests.throws(
  $$ select public.admin_set_case_status(tests.id('case'), 'action_taken', null) $$,
  'a closed case cannot jump to action taken', '23514', 'invalid_status_transition');
select public.admin_set_case_status(tests.id('case'), 'investigating', null);
select tests.eq((select resolution from public.moderation_cases where id = tests.id('case')), 'Done',
  'reopening a case keeps its resolution');
select tests.ok((select closed_at is null from public.moderation_cases where id = tests.id('case')),
  'reopening a case clears its closed time');
reset role;

select tests.finish();
rollback;
