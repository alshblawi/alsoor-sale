-- Visitors may receive one live campaign. Only an administrator can
-- create one, and a higher priority wins.
begin;

select tests.set_id('member', tests.create_user('fullscreen-member@example.com', 'Member'));
select tests.set_id('admin', tests.create_user('fullscreen-admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.ok(
  has_function_privilege('anon', 'public.next_fullscreen_ad(uuid[])', 'execute'),
  'a visitor can ask for one full-screen ad'
);
select tests.ok(
  has_function_privilege('anon', 'public.record_fullscreen_ad_event(uuid, text)', 'execute'),
  'a visitor can record an impression or a click'
);

select tests.login(tests.id('member'));
set role authenticated;
do $$
begin
  insert into public.fullscreen_ads (title, image_path, starts_at, ends_at)
  values ('Member campaign', 'member.jpg', now(), now() + interval '1 day');
  raise exception 'member created a campaign';
exception
  when insufficient_privilege then
    null;
end
$$;
select tests.ok(true, 'a member cannot create a campaign');

reset role;
select tests.login(tests.id('admin'));
set role authenticated;
select tests.ok(private.is_admin(), 'the administrator session is recognized');
insert into public.fullscreen_ads (
  title, image_path, destination_url, starts_at, ends_at, priority, frequency
)
values
  ('Low', 'low.jpg', null, now() - interval '1 hour', now() + interval '1 day', 1, 'session'),
  ('High', 'high.jpg', 'https://alsoor.app', now() - interval '1 hour', now() + interval '1 day', 9, 'daily');

reset role;
select tests.login(tests.id('member'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.fullscreen_ads),
  0,
  'a member cannot read campaigns'
);
select tests.eq(
  (select count(*)::integer from public.fullscreen_ad_daily_stats),
  0,
  'a member cannot read ad statistics'
);
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('fullscreen-ads', 'member.jpg') $$,
  'a member cannot upload a full-screen ad image',
  '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives(
  $$ insert into storage.objects (bucket_id, name)
     values ('fullscreen-ads', 'high.jpg') $$,
  'an administrator can upload a full-screen ad image');
reset role;

set role anon;
select tests.ok(
  (select image_path from public.next_fullscreen_ad('{}')) = 'high.jpg',
  'the higher priority campaign is the one shown'
);
select tests.eq(
  (select count(*)::integer from storage.objects where bucket_id = 'fullscreen-ads'),
  1,
  'visitors can read a full-screen ad image'
);
select tests.throws(
  $$ insert into storage.objects (bucket_id, name)
     values ('fullscreen-ads', 'anon.jpg') $$,
  'a visitor cannot upload a full-screen ad image',
  '42501');
reset role;

select tests.finish();
rollback;
