-- Company registration, approval, permissions, license expiry, transfers.
begin;

select tests.set_id('carol', tests.create_user('carol@example.com', 'Carol'));
select tests.set_id('erin', tests.create_user('erin@example.com', 'Erin'));
select tests.set_id('frank', tests.create_user('frank@example.com', 'Frank'));
select tests.set_id('dave', tests.create_user('dave@example.com', 'Dave'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));

-- Registration ------------------------------------------------------------------
select tests.login(tests.id('carol'));
set role authenticated;
select tests.throws($$ insert into public.companies (slug, name_en, country_id) values ('no-contact', 'No Contact', tests.id('kw')) $$,
  'a company registration needs a phone and email', '23514', 'company_contact_required');
with ins as (insert into public.companies (slug, name_en, name_ar, country_id, phone, email)
             values ('gulf-motors', 'Gulf Motors', 'الخليج للسيارات', tests.id('kw'), '+96550000001', 'gulf@example.com') returning id)
select tests.set_id('co', id) from ins;
select tests.eq((select status::text from public.companies where id = tests.id('co')), 'pending',
  'new companies start pending');
select tests.eq((select role::text from public.company_members where company_id = tests.id('co') and user_id = tests.id('carol')),
  'owner', 'registrant becomes the owner');
select tests.throws($$ update public.companies set status = 'approved' where id = tests.id('co') $$,
  'owners cannot approve their own company', '42501');
select tests.throws($$ update public.companies set is_verified = true where id = tests.id('co') $$,
  'owners cannot grant the verification badge', '42501');
select tests.throws($$
  insert into public.listings (company_id, category_id, country_id, title)
  values (tests.id('co'), tests.id('misc'), tests.id('kw'), 'Pending company ad') $$,
  'pending companies cannot list', '23514', 'company_cannot_publish');
reset role;

select tests.put_object('company-documents', tests.id('co') || '/license.pdf');
select tests.login(tests.id('carol'));
set role authenticated;
with ins as (insert into public.company_documents (company_id, document_type, storage_path, mime_type, size_bytes)
             values (tests.id('co'), 'commercial_license', tests.id('co') || '/license.pdf', 'application/pdf', 1000)
             returning id)
select tests.set_id('doc', id) from ins;
with ins as (insert into public.company_licenses (company_id, license_number, country_id, expires_on, document_id)
             values (tests.id('co'), 'CR-12345', tests.id('kw'), current_date + 365, tests.id('doc')) returning id)
select tests.set_id('lic', id) from ins;
select tests.throws($$ update public.company_licenses set status = 'approved' where id = tests.id('lic') $$,
  'owners cannot approve their own license', '42501');
reset role;

select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from public.companies where id = tests.id('co')), 0,
  'pending companies are not public');
reset role;

select tests.login(tests.id('dave'));
set role authenticated;
select tests.eq((select count(*)::integer from public.company_documents where company_id = tests.id('co')), 0,
  'outsiders cannot see company documents');
select tests.eq((select count(*)::integer from public.company_licenses where company_id = tests.id('co')), 0,
  'outsiders cannot see license details');
select tests.throws($$ select public.admin_review_company(tests.id('co'), 'approve') $$,
  'non-admins cannot approve companies', '42501');
reset role;

-- Admin approval ------------------------------------------------------------------
select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws($$ select public.admin_review_company(tests.id('co'), 'approve') $$,
  'approval requires a verified license', '23514', 'valid_license_required');
select tests.lives($$ select public.admin_review_company_license(tests.id('lic'), true, 'Verified') $$,
  'admin verifies the license');
select tests.lives($$ select public.admin_review_company(tests.id('co'), 'approve') $$, 'admin approves the company');
select tests.lives($$ select public.admin_set_company_verification(tests.id('co'), true) $$, 'admin grants the badge');
reset role;
select tests.ok((select status = 'approved' and is_verified and license_expires_at > now()
                 from public.companies where id = tests.id('co')),
  'company approved with badge and license expiry');

-- Unlimited company listings ----------------------------------------------------------
select tests.login(tests.id('carol'));
set role authenticated;
select tests.lives($$
  with ins as (
    insert into public.listings (
      company_id, category_id, country_id, title, contact_phone, contact_phone_published
    )
    select tests.id('co'), tests.id('misc'), tests.id('kw'), 'Company item ' || g,
           '+9655222000' || g, true
    from generate_series(1, 5) g
    returning id),
  media as (
    insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
    select id, 'image', id::text || '/cover.jpg', 0, 'image/jpeg' from ins
    returning listing_id)
  select public.publish_listing(listing_id) from media $$,
  'approved companies publish more than 3 listings');
select tests.eq((select count(*)::integer from public.listings where company_id = tests.id('co') and status = 'active'), 5,
  'five company listings are live');

insert into public.listings (company_id, category_id, country_id, title)
values (tests.id('co'), tests.id('misc'), tests.id('kw'), 'Company draft');

-- Members and permissions
select tests.lives($$ select public.invite_company_member(tests.id('co'), tests.id('erin'), 'employee',
                                                         array['create_listings']::public.company_permission[]) $$,
  'owner invites an employee');
select tests.lives($$ select public.invite_company_member(tests.id('co'), tests.id('frank'), 'manager',
                                                         array['manage_members', 'edit_listings']::public.company_permission[]) $$,
  'owner invites a manager');
reset role;

select tests.login(tests.id('erin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.listings where company_id = tests.id('co') and status = 'draft'), 0,
  'invited (not yet active) members cannot see company drafts');
select tests.lives($$ select public.respond_company_invitation(tests.id('co'), true) $$, 'employee accepts');
select tests.eq((select count(*)::integer from public.listings where company_id = tests.id('co') and status = 'draft'), 1,
  'active members see company drafts');
select tests.lives($$
  insert into public.listings (company_id, category_id, country_id, title)
  values (tests.id('co'), tests.id('misc'), tests.id('kw'), 'Erin company item') $$,
  'employee with create_listings creates company listings');
select tests.throws($$ select public.update_company_member(
    (select id from public.company_members where user_id = tests.id('erin') and company_id = tests.id('co')),
    'manager', array['manage_members']::public.company_permission[]) $$,
  'employees cannot escalate their own permissions', '42501');
select tests.throws($$ update public.company_members set permissions = array['manage_members']::public.company_permission[]
                       where user_id = tests.id('erin') $$,
  'memberships cannot be edited directly', '42501');
select tests.affects($$ update public.listings set title = 'Changed by Erin'
                       where company_id = tests.id('co') and title = 'Company item 1' $$, 0,
  'employees without edit_listings cannot edit others'' listings');
select tests.throws($$ select public.renew_company_listings(tests.id('co')) $$,
  'employees without renew_listings cannot bulk renew', '42501');
select tests.eq((select count(*)::integer from public.company_activity_logs), 0,
  'employees without view_activity cannot read the activity log');
select tests.throws($$ insert into public.company_activity_logs (company_id, action) values (tests.id('co'), 'fake') $$,
  'activity log cannot be written by clients', '42501');
reset role;

select tests.login(tests.id('frank'));
set role authenticated;
select public.respond_company_invitation(tests.id('co'), true);
select tests.throws($$ select public.update_company_member(
    (select id from public.company_members where user_id = tests.id('erin') and company_id = tests.id('co')),
    'employee', array['manage_company']::public.company_permission[]) $$,
  'managers cannot grant owner-level permissions', '42501', 'owner_permission_required');
select tests.throws($$ select public.remove_company_member(
    (select id from public.company_members where user_id = tests.id('carol') and company_id = tests.id('co'))) $$,
  'the owner cannot be removed', '42501', 'cannot_modify_owner');
select tests.lives($$ select public.update_company_member(
    (select id from public.company_members where user_id = tests.id('erin') and company_id = tests.id('co')),
    'employee', array['create_listings', 'renew_listings']::public.company_permission[]) $$,
  'managers adjust operational permissions');
reset role;

select tests.login(tests.id('carol'));
set role authenticated;
select tests.ok((select count(*) from public.company_activity_logs where company_id = tests.id('co')) >= 5,
  'owner reads the employee activity log');
reset role;

-- License expiry blocks new listings and renewals ----------------------------------------
update public.companies set license_expires_at = now() - interval '1 day' where id = tests.id('co');
select tests.login(tests.id('carol'));
set role authenticated;
select tests.throws($$
  insert into public.listings (company_id, category_id, country_id, title)
  values (tests.id('co'), tests.id('misc'), tests.id('kw'), 'After expiry') $$,
  'expired license blocks new company listings', '23514', 'company_cannot_publish');
select tests.throws($$ select public.renew_company_listings(tests.id('co')) $$,
  'expired license blocks renewals', '23514', 'company_cannot_publish');
reset role;
update public.companies set license_expires_at = now() + interval '1 year' where id = tests.id('co');

-- Bulk renewal
update public.listings set expires_at = now() + interval '1 hour' where company_id = tests.id('co') and status = 'active';
select tests.login(tests.id('erin'));
set role authenticated;
select tests.eq(public.renew_company_listings(tests.id('co')), 0, 'bulk renewal does not start a new term');
reset role;
select tests.eq((select count(*)::integer from public.listings
                 where company_id = tests.id('co') and expires_at = timestamptz '9999-12-31 00:00:00+00'), 5,
  'company listings stay permanent');

-- Ownership transfer ---------------------------------------------------------------
select tests.login(tests.id('erin'));
set role authenticated;
select tests.throws($$ select public.request_company_ownership_transfer(tests.id('co'), tests.id('erin')) $$,
  'only the owner can start a transfer', '42501');
reset role;

select tests.login(tests.id('carol'));
set role authenticated;
with ins as (select (public.request_company_ownership_transfer(tests.id('co'), tests.id('dave'), 'Selling the business')).id)
select tests.set_id('transfer', id) from ins;
select tests.throws($$ select public.request_company_ownership_transfer(tests.id('co'), tests.id('frank')) $$,
  'only one open transfer per company', '23514', 'transfer_already_pending');
reset role;

select tests.login(tests.id('frank'));
set role authenticated;
select tests.throws($$ select public.respond_company_ownership_transfer(tests.id('transfer'), true) $$,
  'only the recipient can accept', 'PT404');
reset role;

select tests.login(tests.id('dave'));
set role authenticated;
select tests.lives($$ select public.respond_company_ownership_transfer(tests.id('transfer'), true) $$,
  'recipient confirms the transfer');
select tests.throws($$ select public.admin_review_company_ownership_transfer(tests.id('transfer'), true) $$,
  'recipient cannot self-approve', '42501');
reset role;
select tests.eq((select owner_id from public.companies where id = tests.id('co')), tests.id('carol'),
  'ownership does not change before admin approval');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives($$ select public.admin_review_company_ownership_transfer(tests.id('transfer'), true, 'Documents checked') $$,
  'admin approves the transfer');
reset role;
select tests.eq((select owner_id from public.companies where id = tests.id('co')), tests.id('dave'), 'ownership transferred');
select tests.eq((select role::text from public.company_members where company_id = tests.id('co') and user_id = tests.id('dave')),
  'owner', 'new owner membership');
select tests.eq((select role::text from public.company_members where company_id = tests.id('co') and user_id = tests.id('carol')),
  'manager', 'previous owner becomes a manager');
select tests.eq((select count(*)::integer from public.company_members
                 where company_id = tests.id('co') and role = 'owner' and status = 'active'), 1,
  'exactly one active owner');

-- Multiple companies per user
select tests.login(tests.id('dave'));
set role authenticated;
select tests.lives($$ insert into public.companies (slug, name_en, country_id, phone, email) values ('dave-trading', 'Dave Trading', tests.id('kw'), '+96550000002', 'dave@example.com') $$,
  'a user can own several companies');
reset role;

select tests.finish();
rollback;
