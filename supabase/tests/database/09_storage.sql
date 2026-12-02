-- Storage bucket policies.
begin;

select tests.set_id('alice', tests.create_user('alice@example.com', 'Alice'));
select tests.set_id('bob', tests.create_user('bob@example.com', 'Bob'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('listing', tests.create_live_listing(tests.id('alice'), 'Garden chairs', 'furniture'));
select tests.set_id('co', tests.create_approved_company(tests.id('alice'), 'alice-co'));

select tests.login(tests.id('alice'));
set role authenticated;
select tests.lives($$ insert into storage.objects (bucket_id, name) values ('avatars', tests.id('alice') || '/me.jpg') $$,
  'users upload their avatar');
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('avatars', tests.id('bob') || '/me.jpg') $$,
  'users cannot upload another user''s avatar', '42501');
select tests.lives($$ insert into storage.objects (bucket_id, name) values ('avatars', 'companies/' || tests.id('co') || '/logo.png') $$,
  'company managers upload the logo');
select tests.lives($$ insert into storage.objects (bucket_id, name) values ('listing-images', tests.id('listing') || '/1.jpg') $$,
  'sellers upload listing images');
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('listing-images', 'not-a-uuid/1.jpg') $$,
  'listing image paths must reference a listing', '42501');
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('banner-images', 'home/banner.jpg') $$,
  'only the admin uploads banners', '42501');
select tests.lives($$ insert into storage.objects (bucket_id, name) values ('company-documents', tests.id('co') || '/cr.pdf') $$,
  'company managers upload verification documents');
select tests.affects($$ delete from storage.objects where bucket_id = 'company-documents' $$, 0,
  'verification documents cannot be deleted by the company');
reset role;

select tests.login(tests.id('bob'));
set role authenticated;
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('listing-images', tests.id('listing') || '/2.jpg') $$,
  'other users cannot upload listing images', '42501');
select tests.affects($$ delete from storage.objects where bucket_id = 'listing-images' $$, 0,
  'other users cannot delete listing images');
select tests.affects($$ delete from storage.objects where bucket_id = 'avatars' $$, 0,
  'other users cannot delete avatars');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'company-documents'), 0,
  'company documents are private');
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('company-documents', tests.id('co') || '/fake.pdf') $$,
  'outsiders cannot upload company documents', '42501');
reset role;

select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from storage.objects where bucket_id in ('avatars', 'listing-images')), 3,
  'public media is readable anonymously');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'company-documents'), 0,
  'anon cannot read private buckets');
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('avatars', 'anon/x.jpg') $$,
  'anon cannot upload', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives($$ insert into storage.objects (bucket_id, name) values ('banner-images', 'home/banner.jpg') $$,
  'admin uploads banners');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'company-documents'), 1,
  'admin reviews company documents');
reset role;

-- Suspended listings cannot receive new media
update public.listings set status = 'suspended' where id = tests.id('listing');
select tests.login(tests.id('alice'));
set role authenticated;
select tests.throws($$ insert into storage.objects (bucket_id, name) values ('listing-images', tests.id('listing') || '/3.jpg') $$,
  'suspended listings cannot receive uploads', '42501');
reset role;

select tests.finish();
rollback;
