-- Category image permissions. Local validation only.
begin;

select tests.set_id('seller', tests.create_user('category-images@example.com', 'Seller'));
select tests.set_id('admin', tests.create_user('category-images-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('vehicles', (select id from public.categories where slug = 'vehicles' and parent_id is null));
select tests.set_id('cars', (select id from public.categories where slug = 'vehicles-cars'));
select set_config('tests.listings_before', (select count(*)::text from public.listings), true);
select set_config('tests.vehicle_name', (select name_en from public.categories where id = tests.id('vehicles')), true);

select tests.eq((select image_path from public.categories where id = tests.id('vehicles')), null,
  'existing categories start without a remote image');
select tests.ok((select b.public from storage.buckets b where b.id = 'category-images'),
  'published category images are readable by URL');
select tests.eq((select file_size_limit from storage.buckets where id = 'category-images'), 5242880::bigint,
  'category images are limited to 5 MB');
select tests.ok((
  select allowed_mime_types @> array['image/jpeg', 'image/png', 'image/webp']
  from storage.buckets where id = 'category-images'
), 'jpg, png, and webp are accepted');

select tests.login(tests.id('seller'));
set role authenticated;
select tests.throws($$
  update public.categories
     set image_path = tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg'
   where id = tests.id('vehicles')
$$, 'a non-admin cannot change a category image path', '42501');
select tests.throws($$
  insert into private.category_image_write_tokens (category_id) values (tests.id('vehicles'))
$$, 'a non-admin cannot authorize an image write', '42501');
select tests.throws($$
  select public.admin_set_category_image(
    tests.id('vehicles'),
    tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'a non-admin cannot call the image RPC', '42501');
select tests.throws($$
  insert into storage.objects (bucket_id, name)
  values ('category-images', tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'a non-admin cannot upload a category image', '42501');
select tests.affects($$
  delete from storage.objects where bucket_id = 'category-images'
$$, 0, 'a non-admin cannot delete a category image');
reset role;

select tests.logout();
set role anon;
select tests.throws($$
  select public.admin_set_category_image(
    tests.id('vehicles'),
    tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'anon cannot call the image RPC', '42501');
select tests.throws($$
  insert into storage.objects (bucket_id, name)
  values ('category-images', tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'anon cannot upload a category image', '42501');
select tests.throws($$
  update public.categories set name_en = 'Changed' where id = tests.id('vehicles')
$$, 'anon cannot modify a category', '42501');
select tests.eq((select image_path from public.categories where id = tests.id('vehicles')), null,
  'anonymous visitors can read the image column');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.throws($$
  update public.categories
     set image_path = tests.id('vehicles')::text || '/bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb.jpg'
   where id = tests.id('vehicles')
$$, 'an admin cannot set the image path with a normal update', '42501');
select tests.lives($$
  update public.categories set is_active = is_active where id = tests.id('vehicles')
$$, 'hiding or restoring a category still works');
select tests.throws($$
  select public.admin_set_category_image(tests.id('vehicles'), 'vehicles/photo.jpg')
$$, 'a path must be a versioned object under the category id', '22023');
select tests.throws($$
  select public.admin_set_category_image(
    tests.id('vehicles'),
    tests.id('cars')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'a path for another category is rejected', '22023');
select tests.throws($$
  select public.admin_set_category_image(
    tests.id('vehicles'),
    'x''; delete from public.listings; --')
$$, 'a path cannot carry SQL', '22023');
select tests.throws($$
  insert into private.category_image_write_tokens (category_id) values (tests.id('vehicles'))
$$, 'an administrator cannot insert the write token directly', '42501');
select tests.lives($$
  select public.admin_set_category_image(
    tests.id('vehicles'),
    tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'an admin can store a category image path');
select tests.eq((select image_path from public.categories where id = tests.id('vehicles')),
  tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg',
  'the path is saved on the category');
select tests.eq((select name_en from public.categories where id = tests.id('vehicles')),
  current_setting('tests.vehicle_name'), 'the category name is unchanged');
select tests.eq((select slug from public.categories where id = tests.id('vehicles')), 'vehicles',
  'the category slug is unchanged');
select tests.eq((select parent_id from public.categories where id = tests.id('cars')), tests.id('vehicles'),
  'the subcategory parent is unchanged');
select tests.throws($$
  update public.categories
     set image_path = tests.id('cars')::text || '/dddddddd-dddd-dddd-dddd-dddddddddddd.jpg'
   where id = tests.id('vehicles')
     and set_config('private.category_image_write', 'allow', true) = 'allow'
$$, 'a session setting cannot bypass the image guard', '42501');
select tests.eq((select image_path from public.categories where id = tests.id('vehicles')),
  tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg',
  'the rejected bypass leaves the saved path in place');
select tests.lives($$
  select public.admin_set_category_image(
    tests.id('cars'),
    tests.id('cars')::text || '/cccccccc-cccc-cccc-cccc-cccccccccccc.png')
$$, 'an admin can set an image on a subcategory');
select tests.lives($$
  insert into storage.objects (bucket_id, name)
  values ('category-images', tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg')
$$, 'an admin can upload the object');
select tests.throws($$
  insert into storage.objects (bucket_id, name)
  values ('category-images', 'not-a-category/photo.jpg')
$$, 'category image object names must be versioned paths', '42501');
select tests.affects($$
  update storage.objects
     set name = tests.id('vehicles')::text || '/ffffffff-ffff-ffff-ffff-ffffffffffff.jpg'
   where bucket_id = 'category-images'
     and name = tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg'
$$, 0, 'a referenced category image cannot be renamed');
select tests.affects($$
  delete from storage.objects
   where bucket_id = 'category-images'
     and name = tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg'
$$, 0, 'an image still referenced by a category cannot be deleted');
reset role;
select tests.eq((select count(*)::integer from private.category_image_write_tokens), 0,
  'the write token does not remain after the function returns');
set role service_role;
select tests.throws($$
  update public.categories
     set image_path = tests.id('vehicles')::text || '/eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee.jpg'
   where id = tests.id('vehicles')
$$, 'the service role cannot set an image path directly', '42501');
reset role;

select tests.logout();
set role anon;
select tests.eq((
  select count(*)::integer from storage.objects
   where bucket_id = 'category-images'
     and name = tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg'
), 1, 'anonymous visitors can read a published category image');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives($$
  select public.admin_set_category_image(tests.id('vehicles'), null)
$$, 'an admin can restore the bundled image');
select tests.eq((select image_path from public.categories where id = tests.id('vehicles')), null,
  'restoring clears the remote path');
select tests.affects($$
  delete from storage.objects
   where bucket_id = 'category-images'
     and name = tests.id('vehicles')::text || '/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg'
$$, 1, 'an unreferenced category image can be deleted');
select tests.eq((select name_en from public.categories where id = tests.id('cars')),
  (select name_en from public.categories where slug = 'vehicles-cars'),
  'the subcategory name stays in place');
reset role;

select tests.eq((select count(*)::text from public.listings), current_setting('tests.listings_before'),
  'category images do not change listings');
select set_config('tests.cars_path',
  (select coalesce(image_path, '') from public.categories where id = tests.id('cars')), true);

\ir ../../migrations/20261111080000_category_images.sql

select tests.eq((select coalesce(image_path, '') from public.categories where id = tests.id('cars')),
  current_setting('tests.cars_path'), 'reapplying the migration keeps the saved path');
select tests.eq((select count(*)::text from public.listings), current_setting('tests.listings_before'),
  'reapplying the migration does not change listings');
select tests.eq((select name_en from public.categories where id = tests.id('vehicles')),
  current_setting('tests.vehicle_name'), 'reapplying the migration does not rename a category');
select tests.ok(not has_function_privilege('anon', 'public.admin_set_category_image(uuid, text)', 'execute'),
  'anon cannot execute the image RPC');
select tests.ok(has_function_privilege('authenticated', 'public.admin_set_category_image(uuid, text)', 'execute'),
  'signed-in users can reach the RPC, which still checks the admin role');
select tests.ok((select relrowsecurity from pg_class where oid = 'public.categories'::regclass),
  'category row security stays enabled');
select tests.ok((select relrowsecurity from pg_class where oid = 'private.category_image_write_tokens'::regclass),
  'the write-token table has row security');
select tests.ok(
  not has_table_privilege('authenticated', 'private.category_image_write_tokens', 'select,insert,update,delete')
  and not has_table_privilege('anon', 'private.category_image_write_tokens', 'select,insert,update,delete'),
  'clients cannot use the write-token table');
select tests.ok(
  not has_column_privilege('authenticated', 'public.categories', 'image_path', 'update')
  and not has_column_privilege('authenticated', 'public.categories', 'image_path', 'insert')
  and not has_column_privilege('anon', 'public.categories', 'image_path', 'update'),
  'clients have no privilege to write the image column');
select tests.ok(not has_function_privilege('service_role', 'public.admin_set_category_image(uuid, text)', 'execute'),
  'the service role cannot call the image RPC');
select tests.eq((select count(*) from pg_policies where schemaname = 'storage' and tablename = 'objects' and policyname = '4sale category images update'), 0::bigint,
  'category image objects have no update policy');

select tests.finish();
rollback;
