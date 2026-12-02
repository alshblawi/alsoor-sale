-- Structural security checks over the catalog.
begin;

select tests.ok(not exists (
  select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity
), 'every public table has RLS enabled');

select tests.ok(not exists (
  select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname in ('public', 'private') and p.prosecdef
    and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) cfg where cfg = 'search_path=""')
), 'every SECURITY DEFINER function pins search_path to empty');

select tests.ok(not exists (
  select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname in ('public', 'private') and p.prosecdef and p.prosrc ilike '%current_user%'
), 'no SECURITY DEFINER function relies on current_user');

select tests.eq(
  (select string_agg(p.proname, ',' order by p.proname)
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')),
  'administrator_ids,expire_listing_pins,get_banners,is_official_account,next_fullscreen_ad,official_account_id,record_banner_event,record_fullscreen_ad_event,record_listing_share,record_listing_view,record_store_product_view,search_car_feed,search_listings,similar_listings,support_recipient_id',
  'anon can execute only the public read RPCs');

select tests.eq(
  (select count(*)::integer
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'private'
     and has_function_privilege('authenticated', p.oid, 'execute')
     and p.proname not in (
       'normalize_search_text', 'try_uuid', 'path_segment', 'listing_search_query', 'is_admin',
       'is_company_member', 'has_company_permission', 'can_manage_listing', 'can_write_listing_media',
       'listing_media_position_check',
       'can_read_conversation', 'can_send_in_conversation', 'message_visible', 'storage_object_deleted',
       'can_view_job_applications', 'can_view_application', 'employer_can_view_applicant',
       'guard_category_image_path', 'can_read_listing_inspection',
       'listing_inspections_cleanup', 'enforce_job_listing_attributes',
       'listing_delete_after', 'listings_pin_and_lifetime',
       'employer_can_read_cv', 'is_ticket_owner', 'can_write_support_attachment',
       'verification_object_owned',
       'can_read_buyer_request', 'can_read_buyer_request_offer',
       'is_store_owner', 'listings_normalize_phone')),
  0, 'authenticated can execute only the allow-listed private helpers');

select tests.ok(not has_function_privilege('authenticated', 'private.expire_listings(integer)', 'execute'),
  'clients cannot run the expiration job');
select tests.ok(not has_function_privilege('authenticated', 'public.service_claim_storage_cleanup(integer)', 'execute'),
  'clients cannot call service-only RPCs');
select tests.ok(has_function_privilege('service_role', 'public.service_claim_storage_cleanup(integer)', 'execute'),
  'service_role can call service-only RPCs');

select tests.ok(
  not has_table_privilege('authenticated', 'private.admin_users', 'select')
  and not has_table_privilege('authenticated', 'private.admin_users', 'insert')
  and not has_table_privilege('anon', 'private.admin_users', 'insert'),
  'admin_users is not readable or writable by clients');
select tests.ok(not exists (
  select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'private' and c.relkind = 'r'
    and (has_table_privilege('authenticated', c.oid, 'select,insert,update,delete')
         or has_table_privilege('anon', c.oid, 'select,insert,update,delete'))
), 'no private table is accessible to client roles');

select tests.ok(not has_table_privilege('authenticated', 'public.admin_audit_logs', 'insert,update,delete'),
  'audit log cannot be written by clients');

select tests.ok(
  not has_column_privilege('authenticated', 'public.listings', 'status', 'update')
  and not has_column_privilege('authenticated', 'public.listings', 'expires_at', 'update')
  and not has_column_privilege('authenticated', 'public.listings', 'owner_id', 'update')
  and not has_column_privilege('authenticated', 'public.listings', 'fraud_status', 'update')
  and not has_column_privilege('authenticated', 'public.listings', 'status', 'insert'),
  'listing workflow columns are not client-writable');
select tests.ok(
  not has_column_privilege('authenticated', 'public.profiles', 'status', 'update')
  and not has_column_privilege('authenticated', 'public.profiles', 'is_verified', 'update')
  and not has_column_privilege('authenticated', 'public.profiles', 'rating_avg', 'update'),
  'profile moderation columns are not client-writable');
select tests.ok(
  not has_column_privilege('authenticated', 'public.companies', 'status', 'update')
  and not has_column_privilege('authenticated', 'public.companies', 'is_verified', 'update')
  and not has_column_privilege('authenticated', 'public.companies', 'license_expires_at', 'update')
  and not has_column_privilege('authenticated', 'public.companies', 'owner_id', 'update'),
  'company approval columns are not client-writable');
select tests.ok(not has_table_privilege('authenticated', 'public.company_members', 'insert,update,delete'),
  'company memberships change only through RPCs');
select tests.ok(not has_column_privilege('authenticated', 'public.support_messages', 'is_staff', 'insert'),
  'clients cannot mark support replies as staff');
select tests.ok(not has_column_privilege('authenticated', 'public.notifications', 'type', 'update')
  and not has_table_privilege('authenticated', 'public.notifications', 'insert'),
  'clients cannot create or rewrite notifications');

select tests.ok(not exists (
  select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname in ('public', 'private')
    and p.prosrc ~* '(insert|update)\s+into\s+private\.admin_users|update\s+private\.admin_users'
), 'no function writes the administrator table');

select tests.ok(not exists (
  select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname in ('public', 'private') and p.prosrc ~ '''aal[0-9]?'''
), 'no function requires an MFA assurance level');
select tests.ok(
  (select prosrc from pg_proc where oid = 'private.is_admin()'::regprocedure) !~* '(app_metadata|user_metadata|raw_)',
  'admin check never reads JWT or user metadata');

-- Administrator rows are granted by the database owner, not by a client.
insert into private.admin_users (user_id) values (tests.create_user('admin1@example.com'));
insert into private.admin_users (user_id) values (tests.create_user('admin2@example.com'));
select tests.eq((select count(*)::integer from private.admin_users), 2,
  'the database owner can grant a second administrator');

select tests.eq(
  (select count(*)::integer from storage.buckets where public and id in
    ('company-documents', 'chat-attachments', 'cv-files', 'support-attachments')),
  0, 'private buckets are not public');
select tests.eq((select count(*)::integer from public.categories where parent_id is null), 15,
  '15 parent categories seeded');
select tests.eq((select string_agg(slug, ',' order by sort_order) from public.categories where parent_id is null),
  'vehicles,real-estate,electronics,contracting,services,camping,sports,animals,fashion-family,gifts,furniture,jobs,education,miscellaneous,digital-stores',
  'parent category slugs are the stable, app-matching set');
select tests.eq((select count(*)::integer from public.countries), 6, '6 GCC countries seeded');

select tests.finish();
rollback;
