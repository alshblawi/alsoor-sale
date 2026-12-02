-- Owner and administrator deletion of a pinned advertisement.
begin;

select tests.set_id('owner', tests.create_user('delete-owner@example.com', 'Delete Owner'));
select tests.set_id('other', tests.create_user('delete-other@example.com', 'Delete Other'));
select tests.set_id('admin', tests.create_user('delete-admin@example.com', 'Delete Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.set_id('target', tests.create_live_listing(
  tests.id('owner'), 'Pinned target', 'miscellaneous', null, 40
));
select tests.set_id('admin_target', tests.create_live_listing(
  tests.id('owner'), 'Pinned admin target', 'miscellaneous', null, 55
));
select tests.set_id('survivor', tests.create_live_listing(
  tests.id('owner'), 'Pinned survivor', 'miscellaneous', null, 70
));

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_listing_pin(tests.id('target'), true);
select public.admin_set_listing_pin(tests.id('admin_target'), true);
select public.admin_set_listing_pin(tests.id('survivor'), true);
select public.admin_moderate_listing(tests.id('survivor'), 'suspend', 'Hold');
select public.admin_moderate_listing(tests.id('survivor'), 'restore', 'Release');
reset role;
select tests.logout();

select tests.ok(
  (select status = 'active' and pinned_at is not null
   from public.listings where id = tests.id('survivor')),
  'suspend and restore still keep the listing and its pin');

select tests.put_object('listing-images', tests.id('target') || '/photo.jpg');
select tests.put_object('listing-images', tests.id('survivor') || '/photo.jpg');
select tests.put_object('listing-videos', tests.id('target') || '/clip.mp4');
select tests.put_object('listing-inspections', tests.id('target') || '/report.pdf');
select tests.put_object('listing-inspections', tests.id('survivor') || '/report.pdf');

insert into public.listing_media (
  listing_id, media_type, storage_path, position, mime_type, duration_seconds
) values
  (tests.id('target'), 'image', tests.id('target') || '/photo.jpg', 0, 'image/jpeg', null),
  (tests.id('survivor'), 'image', tests.id('survivor') || '/photo.jpg', 0, 'image/jpeg', null),
  (tests.id('target'), 'video', tests.id('target') || '/clip.mp4', null, 'video/mp4', 30);

insert into public.listing_inspections (
  listing_id, storage_path, mime_type, size_bytes, original_name
) values
  (tests.id('target'), tests.id('target') || '/report.pdf', 'application/pdf', 120, 'report.pdf'),
  (tests.id('survivor'), tests.id('survivor') || '/report.pdf', 'application/pdf', 120, 'report.pdf');

insert into public.favorites (user_id, listing_id) values
  (tests.id('other'), tests.id('target')),
  (tests.id('other'), tests.id('survivor'));

insert into private.listing_view_dedupe (listing_id, viewer_key, day)
values (tests.id('target'), 'view:delete-test', current_date);

select tests.login(tests.id('other'));
set role authenticated;
select tests.throws(
  $$ select public.delete_advertisement(tests.id('target')) $$,
  'another user cannot delete an advertisement',
  'PT404',
  'listing_not_found');
select tests.throws(
  $$ select public.remove_listing(tests.id('target')) $$,
  'another user cannot remove an advertisement',
  'PT404',
  'listing_not_found');
reset role;

select tests.logout();
set role anon;
select tests.throws(
  $$ select public.delete_advertisement(tests.id('target')) $$,
  'an anonymous visitor cannot delete an advertisement',
  '42501',
  'permission denied for function delete_advertisement');
reset role;

select tests.login(tests.id('owner'));
set role authenticated;
select tests.affects(
  $$ delete from public.listings where id = tests.id('target') $$,
  0,
  'a direct delete still cannot remove a published listing');
select public.remove_listing(tests.id('target'));
reset role;

select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('target')),
  0,
  'the owner delete removes the pinned advertisement row');
select tests.eq(
  (select count(*)::integer from public.listing_media where listing_id = tests.id('target')),
  0,
  'media rows of the deleted advertisement are gone');
select tests.eq(
  (select count(*)::integer from public.listing_inspections where listing_id = tests.id('target')),
  0,
  'the inspection row of the deleted advertisement is gone');
select tests.eq(
  (select count(*)::integer from public.favorites where listing_id = tests.id('target')),
  0,
  'favorites of the deleted advertisement are gone');
select tests.eq(
  (select count(*)::integer from private.listing_view_dedupe where listing_id = tests.id('target')),
  0,
  'view records of the deleted advertisement are gone');
select tests.eq(
  (select count(*)::integer from storage.objects
   where name like tests.id('target') || '/%'),
  0,
  'uploaded files of the deleted advertisement are removed');
select tests.ok(
  exists (
    select 1 from private.storage_cleanup_queue
    where object_name = tests.id('target') || '/photo.jpg'
  ),
  'the deleted photo is queued for storage cleanup');

select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('survivor')),
  1,
  'another advertisement remains');
select tests.ok(
  (select pinned_at is not null from public.listings where id = tests.id('survivor')),
  'another advertisement keeps its pin');
select tests.eq(
  (select count(*)::integer from public.listing_media where listing_id = tests.id('survivor')),
  1,
  'another advertisement keeps its photo');
select tests.eq(
  (select count(*)::integer from public.favorites where listing_id = tests.id('survivor')),
  1,
  'another advertisement keeps its favorite');
select tests.eq(
  (select count(*)::integer from storage.objects
   where name = tests.id('survivor') || '/photo.jpg'),
  1,
  'another advertisement keeps its uploaded photo');
select tests.eq(
  (select count(*)::integer from storage.objects
   where name = tests.id('survivor') || '/report.pdf'),
  1,
  'another advertisement keeps its inspection file');

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_moderate_listing(
  tests.id('admin_target'), 'remove', 'Removed pinned advertisement');
reset role;

select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('admin_target')),
  0,
  'an administrator delete removes a pinned advertisement');
select tests.ok(
  exists (
    select 1 from public.notifications
    where user_id = tests.id('owner')
      and type = 'listing_moderated'
      and entity_id = tests.id('admin_target')
  ),
  'the owner is notified when an administrator deletes the advertisement');
select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('survivor')),
  1,
  'administrator delete does not remove a different advertisement');
select tests.ok(
  (select pinned_at is not null and status = 'active'
   from public.listings where id = tests.id('survivor')),
  'the surviving pin and status stay as they were');

rollback;
