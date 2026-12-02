-- Reports, appeals, support tickets and notifications.
begin;

select tests.set_id('sam', tests.create_user('sam@example.com', 'Sam'));
select tests.set_id('bea', tests.create_user('bea@example.com', 'Bea'));
select tests.set_id('oscar', tests.create_user('oscar@example.com', 'Oscar'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('listing', tests.create_live_listing(tests.id('sam'), 'Suspicious watch'));

-- Reports -------------------------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives($$ insert into public.reports (target_type, listing_id, reason) values ('listing', tests.id('listing'), 'fraud') $$,
  'users report listings');
select tests.throws($$ insert into public.reports (target_type, listing_id, reason) values ('listing', tests.id('listing'), 'spam') $$,
  'one open report per target and reporter', '23505', 'already_reported');
select tests.throws($$ insert into public.reports (target_type, listing_id, reason, status)
                       values ('listing', tests.id('listing'), 'spam', 'resolved') $$,
  'reporters cannot set report status', '42501');
select tests.throws($$ insert into public.reports (target_type, reported_user_id, reason) values ('user', tests.id('bea'), 'spam') $$,
  'users cannot report themselves', 'PT404');
reset role;

select tests.ok(exists (select 1 from public.moderation_cases where target_type = 'listing' and target_id = tests.id('listing')
                        and report_count = 1),
  'reports open a moderation case');
select tests.ok(exists (select 1 from public.listing_fraud_flags where listing_id = tests.id('listing') and source = 'report'),
  'listing reports feed the fraud score');

select tests.login(tests.id('oscar'));
set role authenticated;
select tests.eq((select count(*)::integer from public.reports), 0, 'reports are private to the reporter');
select tests.eq((select count(*)::integer from public.moderation_cases), 0, 'moderation cases are admin-only');
select tests.throws($$ insert into public.reports (target_type, conversation_id, reason)
                       values ('conversation', gen_random_uuid(), 'harassment') $$,
  'users can only report conversations they belong to', 'PT404');
reset role;

-- Moderation and appeals ---------------------------------------------------------------
select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.reports), 1, 'admin sees reports');
select tests.lives($$ select public.admin_moderate_listing(tests.id('listing'), 'suspend', 'Counterfeit suspected') $$,
  'admin suspends a listing');
reset role;

select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from public.listings where id = tests.id('listing')), 0,
  'suspended listings are hidden');
reset role;

select tests.login(tests.id('sam'));
set role authenticated;
select tests.affects($$ update public.listings set title = 'Edited while suspended' where id = tests.id('listing') $$, 0,
  'suspended listings cannot be edited');
select tests.throws($$ select public.renew_listing(tests.id('listing')) $$,
  'suspended listings cannot be renewed', '23514', 'listing_not_renewable');
with a as (insert into public.appeals (listing_id, message) values (tests.id('listing'), 'This is an original watch with receipt.')
           returning id)
select tests.set_id('appeal', id) from a;
reset role;

select tests.login(tests.id('oscar'));
set role authenticated;
select tests.throws($$ insert into public.appeals (listing_id, message) values (tests.id('listing'), 'Not my listing at all.') $$,
  'only the affected user can appeal', 'PT404');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.lives($$ select public.admin_review_appeal(tests.id('appeal'), true, 'Receipt verified') $$, 'admin accepts the appeal');
select tests.ok(exists (select 1 from public.moderation_actions where target_id = tests.id('listing')),
  'moderation actions are recorded');
reset role;
select tests.eq((select status::text from public.listings where id = tests.id('listing')), 'active',
  'accepted appeal restores the listing');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('sam') and type = 'appeal_update'),
  'appellant is notified');

-- Support -------------------------------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
select tests.throws($$ insert into public.support_tickets (subject, priority) values ('Help', 'urgent') $$,
  'users cannot set ticket priority', '42501');
with t as (insert into public.support_tickets (subject, category) values ('Cannot publish my ad', 'listing') returning id)
select tests.set_id('ticket', id) from t;
select tests.throws($$ insert into public.support_messages (ticket_id, body, is_staff) values (tests.id('ticket'), 'x', true) $$,
  'users cannot post as staff', '42501');
insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'The publish button fails.');
select tests.lives($$ insert into storage.objects (bucket_id, name)
                      values ('support-attachments', tests.id('ticket') || '/' || tests.id('bea') || '/screen.png') $$,
  'ticket owner uploads an attachment');
select tests.throws($$ select public.rate_support_ticket(tests.id('ticket'), 5::smallint) $$,
  'open tickets cannot be rated', '23514', 'ticket_not_ratable');
reset role;

select tests.login(tests.id('oscar'));
set role authenticated;
select tests.eq((select count(*)::integer from public.support_tickets), 0, 'tickets are private');
select tests.eq((select count(*)::integer from public.support_messages), 0, 'ticket replies are private');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'support-attachments'), 0,
  'support attachments are private');
select tests.throws($$ insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'Hi') $$,
  'others cannot reply to a ticket (and learn nothing about it)', 'PT404');
select tests.throws($$ insert into storage.objects (bucket_id, name)
                       values ('support-attachments', tests.id('ticket') || '/' || tests.id('oscar') || '/x.png') $$,
  'others cannot upload to a ticket', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'Please update the app and retry.');
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'support-attachments'), 1,
  'admin reads support attachments');
reset role;
select tests.ok((select is_staff from public.support_messages where ticket_id = tests.id('ticket') and author_id = tests.id('admin')),
  'admin replies are marked as staff');
select tests.eq((select status::text from public.support_tickets where id = tests.id('ticket')), 'pending_user',
  'staff reply waits for the user');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('bea') and type = 'support_reply'),
  'user is notified of the reply');

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_update_support_ticket(tests.id('ticket'), 'resolved');
reset role;
select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives($$ select public.rate_support_ticket(tests.id('ticket'), 5::smallint, 'Quick help') $$,
  'resolved tickets can be rated');
select tests.throws($$ select public.rate_support_ticket(tests.id('ticket'), 1::smallint) $$,
  'tickets are rated once', '23514');

-- Notifications -----------------------------------------------------------------------------
select tests.ok((select count(*) from public.notifications) > 0, 'users read their notifications');
select tests.ok(not exists (select 1 from public.notifications where user_id <> tests.id('bea')),
  'users only see their own notifications');
select tests.throws($$ insert into public.notifications (user_id, type, title_en, title_ar)
                       values (tests.id('bea'), 'system', 'x', 'x') $$,
  'clients cannot create notifications', '42501');
select tests.throws($$ update public.notifications set title_en = 'Changed' $$,
  'clients cannot rewrite notifications', '42501');
select tests.ok(public.mark_all_notifications_read() > 0, 'users mark notifications read');

insert into public.notification_preferences (notification_type, push_enabled) values ('chat_message', false);
select tests.lives($$ select public.register_push_token('device-token-0001', 'ios', '1.0.0', 'ar') $$,
  'users register push tokens');
reset role;

select tests.set_id('pref_note', private.notify(tests.id('bea'), 'chat_message', 'x', 'x'));
select tests.eq((select push_status::text from public.notifications where id = tests.id('pref_note')), 'skipped',
  'push is skipped when disabled for the type');
update public.notification_preferences set in_app_enabled = false where user_id = tests.id('bea');
select tests.ok(private.notify(tests.id('bea'), 'chat_message', 'y', 'y') is null,
  'fully disabled notification types are not created');

select tests.login(tests.id('sam'));
set role authenticated;
select public.register_push_token('device-token-0001', 'android');
select tests.eq((select count(*)::integer from public.push_tokens), 1, 'a re-registered device moves to the new user');
reset role;
select tests.login(tests.id('bea'));
set role authenticated;
select tests.eq((select count(*)::integer from public.push_tokens), 0, 'previous user no longer receives pushes');
reset role;

select tests.finish();
rollback;
