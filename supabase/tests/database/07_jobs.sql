-- Job postings, applicant privacy and employer access.
begin;

select tests.set_id('emma', tests.create_user('emma@example.com', 'Emma'));
select tests.set_id('adam', tests.create_user('adam@example.com', 'Adam'));
select tests.set_id('olga', tests.create_user('olga@example.com', 'Olga'));
select tests.set_id('job', tests.create_live_listing(tests.id('emma'), 'Sales associate', 'jobs', null, null));
select tests.set_id('not_job', tests.create_live_listing(tests.id('emma'), 'Desk lamp', 'furniture'));

select tests.login(tests.id('olga'));
set role authenticated;
select tests.throws($$ insert into public.job_postings (listing_id, employment_type) values (tests.id('job'), 'full_time') $$,
  'only the employer can add job details', '42501');
reset role;

select tests.login(tests.id('emma'));
set role authenticated;
select tests.throws($$ insert into public.job_postings (listing_id, employment_type) values (tests.id('not_job'), 'full_time') $$,
  'job details require a jobs listing', '23514', 'listing_not_in_jobs_category');
with p as (insert into public.job_postings (listing_id, employment_type, salary_min_kwd, salary_max_kwd)
           values (tests.id('job'), 'full_time', 400, 600) returning id)
select tests.set_id('posting', id) from p;
select tests.throws($$ insert into public.job_applications (job_posting_id) values (tests.id('posting')) $$,
  'employers cannot apply to their own job', '23514', 'cannot_apply_to_own_job');
reset role;

-- Applicant profile and CV ------------------------------------------------------------
select tests.login(tests.id('adam'));
set role authenticated;
insert into public.applicant_profiles (full_name, headline, skills) values ('Adam A.', 'Retail', array['sales']);
select tests.lives($$ insert into storage.objects (bucket_id, name) values ('cv-files', tests.id('adam') || '/cv.pdf') $$,
  'applicants upload CVs to their folder');
with c as (insert into public.applicant_cvs (storage_path, file_name, mime_type, size_bytes, is_default)
           values (tests.id('adam') || '/cv.pdf', 'cv.pdf', 'application/pdf', 2048, true) returning id)
select tests.set_id('cv', id) from c;
reset role;

select tests.login(tests.id('olga'));
set role authenticated;
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('cv-files', tests.id('adam') || '/fake.pdf') $$,
  'users cannot upload into another user''s CV folder', '42501');
reset role;

select tests.login(tests.id('emma'));
set role authenticated;
select tests.eq((select count(*)::integer from public.applicant_profiles where user_id = tests.id('adam')), 0,
  'employers cannot browse applicant profiles');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'cv-files'), 0,
  'employers cannot read CVs before an application');
reset role;

-- Application ---------------------------------------------------------------------------
select tests.login(tests.id('adam'));
set role authenticated;
with a as (insert into public.job_applications (job_posting_id, cv_id, cover_letter)
           values (tests.id('posting'), tests.id('cv'), 'I would love to join.') returning id)
select tests.set_id('application', id) from a;
select tests.throws($$ insert into public.job_applications (job_posting_id) values (tests.id('posting')) $$,
  'duplicate applications are rejected', '23505');
select tests.throws($$ select public.update_job_application_status(tests.id('application'), 'hired') $$,
  'applicants cannot change their status', 'PT404');
select tests.throws($$ update public.job_applications set status = 'hired' where id = tests.id('application') $$,
  'applications cannot be updated directly', '42501');
reset role;

select tests.login(tests.id('olga'));
set role authenticated;
select tests.eq((select count(*)::integer from public.job_applications), 0, 'other users cannot see applications');
select tests.eq((select count(*)::integer from public.applicant_profiles where user_id = tests.id('adam')), 0,
  'other users cannot see applicant profiles');
reset role;

select tests.login(tests.id('emma'));
set role authenticated;
select tests.eq((select count(*)::integer from public.job_applications where listing_id = tests.id('job')), 1,
  'employer sees applications to their job');
select tests.eq((select count(*)::integer from public.applicant_profiles where user_id = tests.id('adam')), 1,
  'employer sees the applicant profile');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'cv-files'), 1,
  'employer can download the attached CV');
select tests.lives($$ select public.update_job_application_status(tests.id('application'), 'shortlisted', 'See you Sunday') $$,
  'employer updates the application status');
reset role;

select tests.eq((select count(*)::integer from public.job_application_events where application_id = tests.id('application')), 2,
  'status history is recorded');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('adam') and type = 'job_application_status'),
  'applicant is notified');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('emma') and type = 'job_application_received'),
  'employer is notified of new applications');
select tests.eq((select application_count from public.job_postings where id = tests.id('posting')), 1,
  'application count maintained');

select tests.login(tests.id('adam'));
set role authenticated;
select tests.lives($$ select public.withdraw_job_application(tests.id('application')) $$, 'applicant withdraws');
reset role;
select tests.login(tests.id('emma'));
set role authenticated;
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'cv-files'), 0,
  'employers lose CV access after withdrawal');
reset role;

select tests.finish();
rollback;
