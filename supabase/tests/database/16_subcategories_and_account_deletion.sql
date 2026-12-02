-- Subcategories, listing compatibility, and account deletion.
-- Runs in one transaction and rolls back. It does not touch a remote database.
begin;

select tests.set_id('keeper', tests.create_user('keeper@example.com', 'Keeper'));
select tests.set_id('child', tests.create_user('child@example.com', 'Child'));
select tests.set_id('seller', tests.create_user('seller@example.com', 'Seller'));
select tests.set_id('buyer', tests.create_user('buyer@example.com', 'Buyer'));
select tests.set_id('owner', tests.create_user('owner@example.com', 'Owner'));
select tests.set_id('staff', tests.create_user('staff@example.com', 'Staff'));
select tests.set_id('admin', tests.create_user('admin-lock@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

update auth.users
set encrypted_password = extensions.crypt('pw-correct-1', extensions.gen_salt('bf'))
where id in (
  tests.id('buyer'), tests.id('staff'), tests.id('owner'), tests.id('admin')
);

select tests.set_id('vehicles', (select id from public.categories where slug = 'vehicles'));
select tests.set_id('cars', (select id from public.categories where slug = 'vehicles-cars'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));

-- Catalog ------------------------------------------------------------------------
select tests.eq((select count(*)::integer from public.categories where parent_id is null), 15,
  'the original categories remain top-level, plus Digital Stores');
select tests.eq((select count(*)::integer from public.categories where parent_id is not null), 280,
  'the original subcategories remain, plus the vehicle groups, catalog leaves, and Switch');
select tests.eq((select parent_id from public.categories where slug = 'vehicles-cars'), tests.id('vehicles'),
  'a subcategory points at the existing parent');
select tests.eq((select name_en from public.categories where slug = 'vehicles'), 'Vehicles',
  'the parent category name is unchanged');
select tests.eq(
  (select count(*)::integer from public.category_attributes a
   join public.categories c on c.id = a.category_id
   where c.slug = 'vehicles-cars' and a.is_required),
  (select count(*)::integer from public.category_attributes a
   join public.categories c on c.id = a.category_id
   where c.slug = 'vehicles' and a.is_required),
  'a subcategory keeps the parent required fields');
select tests.ok(exists (
  select 1 from public.category_attributes a
  join public.categories c on c.id = a.category_id
  where c.slug = 'vehicles-cars' and a.key = 'mileage_km' and a.is_required = false
), 'mileage stays optional on a vehicle subcategory');
select tests.eq((
  select count(*)::integer from public.category_attributes a
  join public.categories c on c.id = a.category_id
  where c.slug = 'services-cleaning' and a.is_required
), 0, 'cleaning stays optional and gains no required fields');

select tests.ok(
  not has_function_privilege('anon', 'public.delete_own_account(text)', 'execute')
  and not has_function_privilege('service_role', 'public.delete_own_account(text)', 'execute')
  and has_function_privilege('authenticated', 'public.delete_own_account(text)', 'execute'),
  'only signed-in users can execute account deletion');
select tests.eq((
  select r.rolname from pg_proc p join pg_roles r on r.oid = p.proowner
  where p.oid = 'public.delete_own_account(text)'::regprocedure
), 'postgres', 'account deletion is owned by postgres');
select tests.ok((
  select p.prosecdef and 'search_path=""' = any(p.proconfig)
  from pg_proc p where p.oid = 'public.delete_own_account(text)'::regprocedure
), 'account deletion is security definer with an empty search_path');

-- Existing parent listing and a new subcategory listing ---------------------------
with ins as (
  insert into public.listings (
    owner_id, category_id, country_id, title, description, attributes,
    status, published_at, ranked_at, expires_at
  ) values (
    tests.id('keeper'), tests.id('vehicles'), tests.id('kw'),
    'Parent Camry', 'Existing parent listing',
    '{"make":"Toyota","model":"Camry","year":2019}'::jsonb,
    'active', now(), now(), now() + interval '7 days'
  ) returning id
)
select tests.set_id('parent_listing', id) from ins;
select tests.eq((select category_id from public.listings where id = tests.id('parent_listing')),
  tests.id('vehicles'), 'an existing listing stays on the parent category');

select tests.login(tests.id('child'));
set role authenticated;
with ins as (
  insert into public.listings (
    category_id, country_id, title, attributes, contact_phone, contact_phone_published
  ) values (
    tests.id('cars'), tests.id('kw'), 'Child Camry',
    '{"make":"Toyota","model":"Camry","year":2021}'::jsonb,
    '+96550000011', true
  ) returning id
)
select tests.set_id('child_listing', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('child_listing'), 'image', tests.id('child_listing')::text || '/cover.jpg', 0, 'image/jpeg');
select tests.lives($$ select public.publish_listing(tests.id('child_listing')) $$,
  'a subcategory listing publishes without the optional mileage');
with ins as (
  insert into public.listings (
    category_id, country_id, title, attributes, contact_phone, contact_phone_published
  ) values (
    tests.id('cars'), tests.id('kw'), 'Incomplete car',
    '{"make":"Toyota","model":"Camry"}'::jsonb,
    '+96550000012', true
  ) returning id
)
select tests.set_id('incomplete', id) from ins;
select tests.throws($$ select public.publish_listing(tests.id('incomplete')) $$,
  'a subcategory still requires one image', '23514', 'listing_image_required');
select tests.lives($$
  insert into public.listings (category_id, country_id, title)
  values (tests.id('cars'), tests.id('kw'), 'Draft car')
$$, 'a subcategory draft can omit details');
select set_config('private.account_deletion', 'reassign', true);
select tests.throws($$
  update public.listings set owner_id = tests.id('keeper') where id = tests.id('child_listing')
$$, 'a client cannot reassign a listing with the deletion flag', '42501');
reset role;

set role anon;
select tests.eq((select count(*)::integer from public.categories where slug = 'vehicles-cars'), 1,
  'anonymous visitors can read a subcategory');
select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => tests.id('vehicles')
)), 2, 'a parent search includes the parent listing and the subcategory listing');
select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => tests.id('cars')
)), 1, 'a subcategory search excludes the parent listing');
select tests.throws($$
  insert into public.categories (slug, name_en, name_ar) values ('injected-cat', 'No', 'لا')
$$, 'anonymous visitors cannot create categories', '42501');
select tests.throws($$ select public.delete_own_account('pw-correct-1') $$,
  'anonymous visitors cannot delete an account', '42501');
reset role;

select tests.login(tests.id('child'));
set role authenticated;
select tests.throws($$
  insert into public.categories (slug, name_en, name_ar) values ('injected-cat', 'No', 'لا')
$$, 'signed-in users cannot create categories', '42501');
reset role;

-- Other people's rows ----------------------------------------------------------------
select tests.set_id('seller_listing', tests.create_live_listing(tests.id('seller'), 'Kept bicycle'));
select tests.login(tests.id('buyer'));
set role authenticated;
with c as (select (public.start_conversation(tests.id('seller_listing'))).id)
select tests.set_id('conv', id) from c;
with m as (
  insert into public.messages (conversation_id, body)
  values (tests.id('conv'), 'Is this available?') returning id
)
select tests.set_id('buyer_msg', id) from m;
insert into public.favorites (listing_id) values (tests.id('seller_listing'));
insert into public.follows (followed_user_id) values (tests.id('seller'));
reset role;
select tests.login(tests.id('seller'));
set role authenticated;
with m as (
  insert into public.messages (conversation_id, body)
  values (tests.id('conv'), 'Yes, it is available.') returning id
)
select tests.set_id('seller_msg', id) from m;
reset role;

select tests.login(tests.id('buyer'));
set role authenticated;
select tests.throws($$ select public.delete_own_account('wrong-password') $$,
  'a wrong password does not delete the account', '42501', 'invalid_credentials');
select tests.throws($sql$ select public.delete_own_account($pw$x'; delete from auth.users; --$pw$) $sql$,
  'a password is not executed as SQL', '42501', 'invalid_credentials');
reset role;
select tests.ok(exists (select 1 from auth.users where id = tests.id('buyer')),
  'the account remains after a rejected password');

-- Company owner, administrator, and staff --------------------------------------------
reset role;
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'kept-co'));
insert into public.company_members (company_id, user_id, role, status, joined_at)
values (tests.id('co'), tests.id('staff'), 'employee', 'active', now());
select tests.set_id('staff_listing', tests.create_live_listing(
  tests.id('staff'), 'Company desk', 'miscellaneous', tests.id('co')));

select tests.login(tests.id('owner'));
set role authenticated;
select tests.throws($$ select public.delete_own_account('pw-correct-1') $$,
  'a company owner is refused', '23503', 'owns_company');
reset role;
select tests.ok(exists (
  select 1 from public.companies where id = tests.id('co') and owner_id = tests.id('owner')
), 'the company and its owner stay');
select tests.ok(exists (select 1 from auth.users where id = tests.id('owner')),
  'the owner account stays');

select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws($$ select public.delete_own_account('pw-correct-1') $$,
  'the administrator account is refused', '23514', 'account_is_admin');
reset role;
select tests.ok(exists (select 1 from private.admin_users where user_id = tests.id('admin')),
  'the administrator row stays');

select tests.login(tests.id('staff'));
set role authenticated;
select tests.lives($$ select public.delete_own_account('pw-correct-1') $$,
  'a staff member can delete that account');
reset role;
select tests.ok(not exists (select 1 from auth.users where id = tests.id('staff')),
  'the staff auth user is removed');
select tests.eq((select owner_id from public.listings where id = tests.id('staff_listing')),
  tests.id('owner'), 'the company listing moves to the company owner');
select tests.eq((select company_id from public.listings where id = tests.id('staff_listing')),
  tests.id('co'), 'the company listing stays on the company');
select tests.ok(not exists (
  select 1 from public.company_members where user_id = tests.id('staff')
), 'the staff membership is removed');
select tests.ok(exists (
  select 1 from public.company_members
  where company_id = tests.id('co') and user_id = tests.id('owner') and role = 'owner'
), 'the owner membership stays');

select tests.login(tests.id('buyer'));
set role authenticated;
select tests.lives($$ select public.delete_own_account('pw-correct-1') $$,
  'the signed-in user can delete that account');
reset role;
select tests.ok(not exists (select 1 from auth.users where id = tests.id('buyer')),
  'the auth user is removed');
select tests.ok(not exists (select 1 from public.profiles where id = tests.id('buyer')),
  'the profile cascades');
select tests.ok(exists (select 1 from public.profiles where id = tests.id('seller')),
  'the other profile stays');
select tests.eq((select owner_id from public.listings where id = tests.id('seller_listing')),
  tests.id('seller'), 'the other listing stays');
select tests.eq((select owner_id from public.listings where id = tests.id('parent_listing')),
  tests.id('keeper'), 'the parent-category listing stays');
select tests.eq((select body from public.messages where id = tests.id('buyer_msg')),
  'Is this available?', 'a sent message keeps its text');
select tests.ok((select sender_id is null from public.messages where id = tests.id('buyer_msg')),
  'the sender reference is cleared');
select tests.eq((select sender_id from public.messages where id = tests.id('seller_msg')),
  tests.id('seller'), 'the other person remains the sender');
select tests.ok(exists (
  select 1 from public.conversation_participants
  where conversation_id = tests.id('conv') and user_id = tests.id('seller')
), 'the other participant stays');
select tests.ok(not exists (
  select 1 from public.favorites where user_id = tests.id('buyer')
), 'the deleted account favorites are removed');
select tests.ok(not exists (
  select 1 from public.follows where follower_id = tests.id('buyer')
), 'the deleted account follows are removed');
select tests.ok(to_regclass('public.profiles') is not null, 'profiles was not dropped');

-- Reapplying the inserts must not rewrite or duplicate rows -----------------------------
insert into public.categories (slug, parent_id, name_en, name_ar, sort_order)
select 'vehicles-cars', id, 'Changed', 'تغيّر', 99
from public.categories where slug = 'vehicles'
on conflict (slug) do nothing;
select tests.eq((select name_en from public.categories where slug = 'vehicles-cars'), 'Cars',
  'reapplying a subcategory insert does not rewrite it');
select tests.eq((select count(*)::integer from public.categories where slug = 'vehicles-cars'), 1,
  'a subcategory slug stays unique');
insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, is_required
)
select tests.id('cars'), 'year', 'Changed', 'تغيّر', 'integer', false
on conflict (category_id, key) do nothing;
select tests.ok((
  select is_required from public.category_attributes
  where category_id = tests.id('cars') and key = 'year'
), 'reapplying an attribute insert does not make a required field optional');

select tests.finish();
rollback;
