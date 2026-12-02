-- One-month verification, public license numbers, and review history.
begin;

select tests.set_id('admin', tests.create_user('term-admin@example.com', 'Term Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('ada', tests.create_user('term-ada@example.com', 'Ada Term'));
select tests.set_id('owner', tests.create_user('term-owner@example.com', 'Owner Co'));
update public.profiles set account_type = 'company' where id = tests.id('owner');
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'term-license-co'));

select tests.login(tests.id('owner'));
set role authenticated;
insert into public.company_licenses (company_id, license_number, country_id, expires_on)
values (
  tests.id('co'),
  'LIC-100',
  (select id from public.countries where code = 'KW'),
  current_date + 365
);
reset role;

select tests.eq(
  (select public_license_number from public.companies where id = tests.id('co')),
  'LIC-100',
  'the registered license number is stored for public display');

set role anon;
select tests.eq(
  (select public_license_number from public.companies where id = tests.id('co')),
  'LIC-100',
  'visitors can read the commercial license number');
select tests.throws(
  $$ select storage_path from public.company_documents $$,
  'visitors cannot read license document paths',
  '42501');
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws(
  $$ update public.profiles set verification_expires_at = now() where id = auth.uid() $$,
  'a client cannot change the verification term',
  '42501');
select tests.set_id('req', public.start_verification_request(true));
insert into storage.objects (bucket_id, name, metadata) values
  ('verification-documents', tests.id('ada')::text || '/' || tests.id('req')::text || '/identity.jpg',
   jsonb_build_object('size', 2048, 'mimetype', 'image/jpeg')),
  ('verification-documents', tests.id('ada')::text || '/' || tests.id('req')::text || '/selfie.jpg',
   jsonb_build_object('size', 2048, 'mimetype', 'image/jpeg'));
select public.complete_verification_request(
  tests.id('req'),
  tests.id('ada')::text || '/' || tests.id('req')::text || '/identity.jpg',
  tests.id('ada')::text || '/' || tests.id('req')::text || '/selfie.jpg');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_review_verification_request(tests.id('req'), 'approved', null);
reset role;

select tests.ok(
  (select is_verified
     and verification_expires_at = private.verification_term_end(verification_approved_at)
   from public.profiles where id = tests.id('ada')),
  'approval lasts one calendar month from the approval timestamp');

update public.profiles
set verification_expires_at = now() - interval '1 minute'
where id = tests.id('ada');
select public.expire_due_verifications();
select tests.eq(
  (select is_verified from public.profiles where id = tests.id('ada')),
  false,
  'an elapsed term is no longer valid');
select tests.ok(
  (select revoked_at is null from public.verification_requests where id = tests.id('req')),
  'expiration does not record a revocation');
select tests.eq(
  (select count(*)::integer from public.verification_request_events
    where request_id = tests.id('req') and event_type = 'expired'),
  1,
  'expiration is stored as its own history event');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.set_id('renew', public.start_verification_request(true));
insert into storage.objects (bucket_id, name, metadata) values
  ('verification-documents', tests.id('ada')::text || '/' || tests.id('renew')::text || '/identity.jpg',
   jsonb_build_object('size', 1024, 'mimetype', 'image/jpeg')),
  ('verification-documents', tests.id('ada')::text || '/' || tests.id('renew')::text || '/selfie.jpg',
   jsonb_build_object('size', 1024, 'mimetype', 'image/jpeg'));
select public.complete_verification_request(
  tests.id('renew'),
  tests.id('ada')::text || '/' || tests.id('renew')::text || '/identity.jpg',
  tests.id('ada')::text || '/' || tests.id('renew')::text || '/selfie.jpg');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_review_verification_request(tests.id('renew'), 'approved', null);
select public.admin_archive_verification_request(tests.id('req'));
reset role;

select tests.eq(
  (select is_verified from public.profiles where id = tests.id('ada')),
  true,
  'archiving an old request does not remove current verification');
select tests.eq(
  (select count(*)::integer from public.verification_requests
    where id = tests.id('req') and archived_at is not null and status = 'approved'),
  1,
  'the archived request keeps its original decision');
select tests.eq(
  (select count(*)::integer from public.verification_request_events
    where request_id = tests.id('renew') and event_type = 'renewed'),
  1,
  'a later approval is recorded as a renewal');
select tests.ok(
  (select verification_expires_at > now() from public.profiles where id = tests.id('ada')),
  'renewal starts a new month');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws(
  $$ select public.admin_archive_verification_request(tests.id('renew')) $$,
  'a member cannot archive verification requests',
  '42501');
select tests.throws(
  $$ select public.admin_review_history('', '', '', 20, 0) $$,
  'a member cannot read review history',
  '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from jsonb_array_elements(
    public.admin_verification_queue('', '', 20, 0) -> 'requests'
  ) row where row->>'id' = tests.id('req')::text),
  0,
  'an archived request leaves the active queue');
select tests.ok(
  position('identity' in public.admin_review_history('', '', '', 20, 0)::text) = 0,
  'review history does not include document paths');
reset role;

select tests.login(tests.id('owner'));
set role authenticated;
select tests.throws(
  $$ select public.complete_verification_request(
       public.start_verification_request(true), 'a', 'b') $$,
  'a company cannot submit identity photos without its license',
  '23514',
  'company_license_required');
select tests.set_id('creq', public.start_verification_request(true));
insert into storage.objects (bucket_id, name, metadata) values
  ('verification-documents', tests.id('owner')::text || '/' || tests.id('creq')::text || '/identity.jpg',
   jsonb_build_object('size', 1024, 'mimetype', 'image/jpeg')),
  ('verification-documents', tests.id('owner')::text || '/' || tests.id('creq')::text || '/selfie.jpg',
   jsonb_build_object('size', 1024, 'mimetype', 'image/jpeg')),
  ('verification-documents', tests.id('owner')::text || '/' || tests.id('creq')::text || '/license.pdf',
   jsonb_build_object('size', 1024, 'mimetype', 'application/pdf'));
select public.complete_company_verification_request(
  tests.id('creq'),
  tests.id('owner')::text || '/' || tests.id('creq')::text || '/identity.jpg',
  tests.id('owner')::text || '/' || tests.id('creq')::text || '/selfie.jpg',
  tests.id('owner')::text || '/' || tests.id('creq')::text || '/license.pdf',
  'LIC-100');
select tests.throws(
  $$ select public.complete_company_verification_request(
       tests.id('creq'), 'a', 'b', 'c', 'OTHER') $$,
  'a different license number is rejected',
  '23514',
  'license_mismatch');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_review_verification_request(tests.id('creq'), 'approved', null);
reset role;
select tests.ok(
  (select is_verified and verification_expires_at > now()
   from public.companies where id = tests.id('co')),
  'company verification lasts until the new monthly term');

select tests.finish();
rollback;
