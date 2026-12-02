-- Official stories, follower-count privacy, and approval wording.
begin;

select tests.set_id('ada', tests.create_user('ada-story@example.com', 'Ada'));
select tests.set_id('member', tests.create_user('member-story@example.com', 'Member'));
select tests.set_id('other', tests.create_user('other-story@example.com', 'Other'));
select tests.set_id('owner_admin', tests.create_user('owner-story@example.com', 'Owner Admin'));
select tests.set_id('support_admin', tests.create_user('support-story@example.com', 'Support Admin'));
insert into private.admin_users (user_id, note) values
  (tests.id('owner_admin'), 'owner'),
  (tests.id('support_admin'), 'support');
update private.admin_users
set support_recipient = (user_id = tests.id('support_admin'));
select tests.set_id('co', tests.create_approved_company(tests.id('ada'), 'story-co'));

select tests.login(tests.id('owner_admin'));
set role authenticated;
select public.admin_set_profile_verification(tests.id('ada'), true);
select public.admin_set_profile_verification(tests.id('ada'), true);
select public.admin_set_company_verification(tests.id('co'), true);
select public.admin_set_company_verification(tests.id('co'), true);
select public.admin_set_profile_verification(tests.id('support_admin'), true);
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada')
      and type = 'account_status'
      and title_en = 'Congratulations, your account has been verified'
      and title_ar = 'مبروك، تم توثيق حسابك'),
  1,
  'approving an individual sends the congratulatory wording once');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada')
      and type = 'company_status'
      and title_en = 'Congratulations, your account has been verified'
      and title_ar = 'مبروك، تم توثيق حسابك'),
  1,
  'approving a company uses the same congratulatory wording once');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada')
      and title_en = 'Your verification was removed'),
  0,
  'an approval does not send the removal notice');

select tests.login(tests.id('owner_admin'));
set role authenticated;
select public.admin_set_profile_verification(tests.id('ada'), false);
select public.admin_set_profile_verification(tests.id('ada'), false);
select public.admin_set_profile_verification(tests.id('ada'), true);
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada')
      and type = 'account_status'
      and title_en = 'Congratulations, your account has been verified'),
  2,
  'a later approval after removal sends one new congratulation');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('ada')
      and title_en = 'Your verification was removed'
      and title_ar = 'تمت إزالة التوثيق'),
  1,
  'removal keeps its existing wording and is not repeated');
select tests.eq(
  (select count(*)::integer from public.notifications
    where title_en = 'Congratulations, your account has been verified'
      and coalesce(data->>'verified', '') <> 'true'),
  0,
  'congratulatory notices are only stored for an approval');

select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.publish_official_story('text', 'Nope', null) $$,
  'an ordinary user cannot publish a story',
  '42501');
select tests.throws(
  $$ select public.official_story_viewer_count(gen_random_uuid()) $$,
  'an ordinary user cannot read a viewer count',
  '42501');
select tests.throws(
  $$ select public.official_follower_count(tests.id('support_admin')) $$,
  'an ordinary user cannot read the official follower count',
  '42501');
reset role;

select tests.eq(public.is_official_account(tests.id('support_admin')), true,
  'the designated support account is the official account');
select tests.eq(public.official_account_id(), tests.id('support_admin'),
  'the official account id is the designated support account');

select tests.login(tests.id('member'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('support_admin'));
reset role;

select tests.eq(
  (select follower_count from public.profiles where id = tests.id('support_admin')),
  0,
  'the official follower total is not stored on the public profile');
select tests.login(tests.id('owner_admin'));
set role authenticated;
select tests.eq(public.official_follower_count(tests.id('support_admin')), 1,
  'an administrator can read the official follower total');
select tests.set_id('text_story', public.publish_official_story('text', 'Hello from ALSOOR', null));
select tests.set_id('image_story', public.publish_official_story('image', null, 'stories/photo.jpg'));
select tests.throws(
  $$ select public.publish_official_story('image', null, 'private/secret.jpg') $$,
  'a story image path must stay inside the story folder',
  '23514');
reset role;

select tests.login(tests.id('support_admin'));
set role authenticated;
select tests.throws(
  $$ select public.publish_official_story('video', null, 'stories/long.mp4', 60001) $$,
  'a story video cannot exceed 60 seconds',
  '23514');
select tests.throws(
  $$ select public.publish_official_story('video', null, 'stories/missing.mp4', null) $$,
  'a story video requires a duration',
  '23514');
select tests.lives(
  $$ select public.publish_official_story('video', null, 'stories/clip.mp4', 15000) $$,
  'the other administrator can publish an official video story');
reset role;

select tests.login(tests.id('member'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.official_stories),
  3,
  'active stories are visible to a signed-in member');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('member')
      and type = 'system'
      and entity_type = 'official_story'
      and title_en = 'New story on ALSOOR'
      and title_ar = 'قصة جديدة في السور'
      and body_en = 'Don''t miss our new story! Open ALSOOR and watch it now.'
      and body_ar = 'لا تفوّت مشاهدة قصتنا الجديدة! افتح تطبيق السور وشاهدها الآن.'
      and push_status = 'pending'),
  3,
  'an active member receives one notice for each published story');
select public.record_official_story_view(tests.id('text_story'));
select public.record_official_story_view(tests.id('text_story'));
insert into public.official_story_likes (story_id) values (tests.id('text_story'));
reset role;

select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('owner_admin')
      and entity_id = tests.id('text_story')),
  0,
  'the publisher does not receive a notice for their own story');

select tests.login(tests.id('other'));
set role authenticated;
select tests.eq((select count(*)::integer from public.official_story_views), 0,
  'another person cannot read story view records');
select tests.eq((select count(*)::integer from public.official_story_likes), 0,
  'another person cannot read story likes');
select tests.eq(
  (select count(*)::integer from public.notifications
    where user_id = tests.id('other')
      and entity_type = 'official_story'
      and title_ar = 'قصة جديدة في السور'),
  3,
  'an active user is notified even without following the official account');
select tests.throws(
  $$ select public.delete_official_story(tests.id('text_story')) $$,
  'an ordinary user cannot delete a story',
  '42501');
reset role;

select tests.login(tests.id('owner_admin'));
set role authenticated;
select tests.eq(public.official_story_viewer_count(tests.id('text_story')), 1,
  'a repeated view is counted once for the administrator');
reset role;

create temporary table story_notice_before as
select count(*)::integer as total
from public.notifications
where entity_type = 'official_story';

update public.official_stories
set created_at = now() - interval '2 days',
    expires_at = now() - interval '1 hour'
where id = tests.id('text_story');

select tests.eq(
  (select count(*)::integer from public.notifications
    where entity_type = 'official_story'),
  (select total from story_notice_before),
  'editing a story does not send another notice');

select tests.login(tests.id('member'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.official_stories where id = tests.id('text_story')),
  0,
  'an expired story is absent from the public read');
select tests.eq(
  (select count(*)::integer from public.official_story_likes where story_id = tests.id('text_story')),
  1,
  'the member still only sees their own like and not a public total');
reset role;

set role anon;
select tests.eq(
  (select count(*)::integer from public.official_stories where id = tests.id('text_story')),
  0,
  'an anonymous reader cannot open an expired story');
select tests.eq(
  (select count(*)::integer from public.official_stories where expires_at > now()),
  2,
  'anonymous readers still see the remaining active stories');
select tests.throws(
  $$ insert into public.official_stories (official_user_id, created_by, kind, body, expires_at)
     values (tests.id('support_admin'), tests.id('member'), 'text', 'Posted', now() + interval '1 hour') $$,
  'anonymous readers cannot insert a story',
  '42501');
reset role;

select tests.ok(to_regclass('public.posts') is null, 'there is no posts table');
select tests.ok(to_regclass('public.official_posts') is null, 'there is no official posts table');

select tests.finish();
rollback;
