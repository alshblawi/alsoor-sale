-- Verification requests, private documents, and the 30-day retention rule.
begin;

create temp table retention_marks (
  name text primary key,
  total integer
);
insert into retention_marks (name, total)
select 'categories', count(*)::integer from public.categories;

select tests.set_id('admin', tests.create_user('verify-admin@example.com', 'Verifier'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('ada', tests.create_user('ada-verify@example.com', 'Ada'));
select tests.set_id('nora', tests.create_user('nora-verify@example.com', 'Nora'));
select tests.set_id('vera', tests.create_user('vera-verify@example.com', 'Vera'));
select tests.set_id('reva', tests.create_user('reva-verify@example.com', 'Reva'));
select tests.set_id('pend', tests.create_user('pend-verify@example.com', 'Pend'));
select tests.set_id('redo', tests.create_user('redo-verify@example.com', 'Redo'));
select tests.set_id('bob', tests.create_user('bob-verify@example.com', 'Bob'));
select tests.set_id('raw', tests.create_user('raw-verify@example.com', 'Raw'));
select tests.set_id('control', tests.create_user('control-verify@example.com', 'Control'));
update auth.users set email_confirmed_at = null where id = tests.id('raw');

select tests.eq(
  (select public from storage.buckets where id = 'verification-documents'),
  false,
  'verification documents use a private bucket');
select tests.eq(
  (select file_size_limit from storage.buckets where id = 'verification-documents'),
  8388608::bigint,
  'verification photographs are limited to 8 MB');
select tests.ok(
  not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'verification_requests'
      and column_name ilike '%phone%'
  ),
  'verification does not ask for or store a phone number');
select tests.ok(
  (select count(*) = 1 from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname = 'start_verification_request'
      and pronargs = 1),
  'starting a request takes consent and nothing else');

select tests.login(tests.id('raw'));
set role authenticated;
select tests.throws(
  $$ select public.start_verification_request(true) $$,
  'an unconfirmed email cannot request verification',
  '42501',
  'email_unconfirmed');
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws(
  $$ select public.start_verification_request(false) $$,
  'consent is required before a request starts',
  '23514',
  'consent_required');
reset role;

create function pg_temp.prepare_request(p_user uuid)
returns uuid
language plpgsql
as $$
declare
  v_id uuid;
  v_identity text;
  v_selfie text;
begin
  perform tests.login(p_user);
  execute 'set role authenticated';
  v_id := public.start_verification_request(true);
  v_identity := p_user::text || '/' || v_id::text || '/identity.jpg';
  v_selfie := p_user::text || '/' || v_id::text || '/selfie.jpg';
  insert into storage.objects (bucket_id, name, metadata) values
    ('verification-documents', v_identity, jsonb_build_object('size', 2048, 'mimetype', 'image/jpeg')),
    ('verification-documents', v_selfie, jsonb_build_object('size', 2048, 'mimetype', 'image/jpeg'));
  perform public.complete_verification_request(v_id, v_identity, v_selfie);
  execute 'reset role';
  return v_id;
end
$$;

select tests.set_id('rejected', pg_temp.prepare_request(tests.id('ada')));
select tests.set_id('recent', pg_temp.prepare_request(tests.id('nora')));
select tests.set_id('verified', pg_temp.prepare_request(tests.id('vera')));
select tests.set_id('revoked', pg_temp.prepare_request(tests.id('reva')));
select tests.set_id('pending', pg_temp.prepare_request(tests.id('pend')));
select tests.set_id('resubmit', pg_temp.prepare_request(tests.id('redo')));

select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws(
  $$ select public.start_verification_request(true) $$,
  'a submitted request blocks a second pending request',
  '23505',
  'duplicate_pending_request');
select tests.throws(
  $$ update public.verification_requests set status = 'approved' where user_id = auth.uid() $$,
  'an applicant cannot approve their own request',
  '42501');
select tests.throws(
  $$ update public.profiles set is_verified = true where id = auth.uid() $$,
  'an applicant cannot grant the verification badge',
  '42501');
select tests.throws(
  $$ select public.admin_review_verification_request(tests.id('rejected'), 'approved', null) $$,
  'an applicant cannot review requests',
  '42501',
  'admin_required');
select tests.throws(
  $$ select public.purge_verification_documents() $$,
  'an applicant cannot purge documents',
  '42501',
  'admin_required');
reset role;

select tests.login(tests.id('bob'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'verification-documents'),
  0,
  'another applicant cannot read verification documents');
select tests.affects(
  $$ delete from storage.objects where bucket_id = 'verification-documents' $$,
  0,
  'another applicant cannot delete verification documents');
reset role;

set role anon;
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'verification-documents'),
  0,
  'anonymous visitors cannot read verification documents');
select tests.throws(
  $$ select count(*) from public.verification_requests $$,
  'anonymous visitors cannot read verification requests',
  '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'verification-documents'),
  12,
  'an administrator can review the stored photographs');
select public.admin_review_verification_request(
  tests.id('rejected'), 'rejected', 'The document does not match.');
select public.admin_review_verification_request(
  tests.id('recent'), 'rejected', 'The selfie is too dark.');
select public.admin_review_verification_request(
  tests.id('verified'), 'approved', null);
select public.admin_review_verification_request(
  tests.id('revoked'), 'approved', null);
select public.admin_review_verification_request(
  tests.id('resubmit'), 'resubmission_required', 'Please retake the selfie.');
select public.admin_set_profile_verification(tests.id('reva'), false);
reset role;

select tests.eq(
  (select is_verified from public.profiles where id = tests.id('vera')),
  true,
  'approval still uses the existing verification badge');
select tests.eq(
  (select is_verified from public.profiles where id = tests.id('reva')),
  false,
  'revocation still removes the existing verification badge');
select tests.eq(
  (select is_verified from public.profiles where id = tests.id('control')),
  false,
  'an unrelated account is not marked verified');
select tests.ok(
  (select revoked_at is not null from public.verification_requests where id = tests.id('revoked')),
  'revocation records its own timestamp');
select tests.eq(
  (select status::text from public.verification_requests where id = tests.id('pending')),
  'pending',
  'an unreviewed submission stays pending');
select tests.eq(
  (select status::text from public.verification_requests where id = tests.id('resubmit')),
  'resubmission_required',
  'a request for new photographs is not a rejection');

update public.verification_requests
set decided_at = now() - interval '29 days',
    submitted_at = now() - interval '90 days'
where id = tests.id('rejected');
update public.verification_requests
set decided_at = now() - interval '1 day',
    submitted_at = now() - interval '90 days'
where id = tests.id('recent');
update public.verification_requests
set decided_at = now() - interval '400 days'
where id = tests.id('verified');
update public.verification_requests
set revoked_at = now() - interval '10 days',
    decided_at = now() - interval '400 days'
where id = tests.id('revoked');
update public.verification_requests
set submitted_at = now() - interval '90 days'
where id = tests.id('pending');
update public.verification_requests
set decided_at = now() - interval '40 days',
    submitted_at = now() - interval '90 days'
where id = tests.id('resubmit');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(
  public.purge_verification_documents(),
  0,
  'documents inside the 30-day decision window stay stored');
reset role;

select tests.eq(
  (select count(*)::integer from public.verification_requests
    where identity_path is null or selfie_path is null),
  0,
  'no photograph path is cleared before the retention period');

update public.verification_requests
set decided_at = now() - interval '30 days' - interval '1 minute'
where id = tests.id('rejected');
update public.verification_requests
set revoked_at = now() - interval '30 days' - interval '1 minute'
where id = tests.id('revoked');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(
  public.purge_verification_documents(),
  2,
  'only the expired rejection and the expired revocation are cleaned');
select tests.eq(
  public.purge_verification_documents(),
  0,
  'running cleanup again does nothing');
reset role;

select tests.ok(
  (select identity_path is null and selfie_path is null
     and status = 'rejected'
     and decision_reason = 'The document does not match.'
   from public.verification_requests where id = tests.id('rejected')),
  'an expired rejection keeps its decision and loses only the photographs');
select tests.eq(
  (select count(*)::integer from public.verification_request_events
    where request_id = tests.id('rejected') and event_type = 'rejected'),
  1,
  'the rejection audit event is kept');
select tests.eq(
  (select count(*)::integer from public.verification_request_events
    where request_id = tests.id('rejected') and event_type = 'documents_purged'),
  1,
  'document removal is recorded once without removing the decision');
select tests.ok(
  (select identity_path is null and selfie_path is null and status = 'approved'
   from public.verification_requests where id = tests.id('revoked')),
  'an expired revocation keeps the approval record and removes the photographs');
select tests.ok(
  (select identity_path is not null and selfie_path is not null
   from public.verification_requests where id = tests.id('recent')),
  'a rejection decided yesterday keeps its photographs even if it was submitted earlier');
select tests.ok(
  (select identity_path is not null and selfie_path is not null and is_verified
   from public.verification_requests request
   join public.profiles profile on profile.id = request.user_id
   where request.id = tests.id('verified')),
  'a verified account keeps its photographs');
select tests.ok(
  (select identity_path is not null and selfie_path is not null and status = 'pending'
   from public.verification_requests where id = tests.id('pending')),
  'a pending request is not cleaned up');
select tests.ok(
  (select identity_path is not null and selfie_path is not null
     and status = 'resubmission_required'
   from public.verification_requests where id = tests.id('resubmit')),
  'a resubmission request is not treated as a final rejection');
select tests.eq(
  (select count(*)::integer from private.storage_cleanup_queue
    where reason = 'verification_retention'),
  4,
  'only the four expired photographs are queued for private deletion');
select tests.eq(
  (select count(*)::integer from private.storage_cleanup_queue
    where reason = 'verification_retention'
      and (
        object_name like '%/' || tests.id('rejected')::text || '/%'
        or object_name like '%/' || tests.id('revoked')::text || '/%'
      )),
  4,
  'queued deletions name only the expired requests');
select tests.eq(
  (select is_verified from public.profiles where id = tests.id('control')),
  false,
  'cleanup does not change an unrelated account');
select tests.eq(
  (select is_verified from public.profiles where id = tests.id('vera')),
  true,
  'cleanup does not remove a current verification badge');
select tests.eq(
  (select total from retention_marks where name = 'categories'),
  (select count(*)::integer from public.categories),
  'cleanup does not change the category catalog');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.set_id('over', public.start_verification_request(true));
insert into storage.objects (bucket_id, name, metadata) values
  ('verification-documents',
   tests.id('ada')::text || '/' || tests.id('over')::text || '/identity.jpg',
   jsonb_build_object('size', 8388609, 'mimetype', 'image/jpeg')),
  ('verification-documents',
   tests.id('ada')::text || '/' || tests.id('over')::text || '/selfie.jpg',
   jsonb_build_object('size', 2048, 'mimetype', 'image/jpeg'));
select tests.throws(
  $$ select public.complete_verification_request(
       tests.id('over'),
       tests.id('ada')::text || '/' || tests.id('over')::text || '/identity.jpg',
       tests.id('ada')::text || '/' || tests.id('over')::text || '/selfie.jpg') $$,
  'a photograph over 8 MB is rejected on the server',
  '23514',
  'verification_file_rejected');
reset role;

do $$
begin
  if to_regclass('cron.job') is null then
    perform tests.ok(true, 'verification cleanup is not scheduled');
  else
    perform tests.ok(
      not exists (
        select 1 from cron.job
        where command ilike '%purge_verification_documents%'
      ),
      'verification cleanup is not scheduled');
  end if;
end
$$;

select tests.finish();
rollback;
