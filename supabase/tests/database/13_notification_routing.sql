-- Chat and support notification routing. Company recipients follow the
-- live owner and view_chats, not the seller recorded when the chat opened.
begin;

select tests.set_id('ada', tests.create_user('ada@example.com', 'Ada'));
select tests.set_id('nora', tests.create_user('nora@example.com', 'Nora'));
select tests.set_id('owner', tests.create_user('owner@example.com', 'Owner'));
select tests.set_id('agent', tests.create_user('agent@example.com', 'Agent'));
select tests.set_id('reader', tests.create_user('reader@example.com', 'Reader'));
select tests.set_id('clerk', tests.create_user('clerk@example.com', 'Clerk'));
select tests.set_id('later', tests.create_user('later@example.com', 'Later'));
select tests.set_id('bea', tests.create_user('bea@example.com', 'Bea'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
select tests.set_id('outsider', tests.create_user('outsider@example.com', 'Outsider'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'notice-co'));
insert into public.company_members (company_id, user_id, role, permissions, status, joined_at) values
  (tests.id('co'), tests.id('agent'), 'employee', array['view_chats', 'reply_chats']::public.company_permission[], 'active', now()),
  (tests.id('co'), tests.id('reader'), 'employee', array['view_chats']::public.company_permission[], 'active', now()),
  (tests.id('co'), tests.id('clerk'), 'employee', array['create_listings']::public.company_permission[], 'active', now()),
  (tests.id('co'), tests.id('later'), 'employee', array['create_listings']::public.company_permission[], 'active', now());

-- Direct user chat ----------------------------------------------------------------------
select tests.login(tests.id('ada'));
set role authenticated;
with c as (select (public.start_direct_conversation(tests.id('nora'), null)).id)
select tests.set_id('pair', id) from c;
with m as (insert into public.messages (conversation_id, body) values (tests.id('pair'), 'one') returning id)
select tests.set_id('m1', id) from m;
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'two');
reset role;

select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('nora') and type = 'chat_message' and entity_id = tests.id('pair')), 2,
  'each direct message notifies the other person');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('ada') and type = 'chat_message' and entity_id = tests.id('pair')), 0,
  'the sender is not notified of a direct message');
select tests.eq((select count(*)::integer from public.notifications where dedupe_key = 'chat:' || tests.id('m1')::text), 1,
  'a direct message produces one notification');
select tests.eq((select count(distinct dedupe_key)::integer from public.notifications
  where user_id = tests.id('nora') and entity_id = tests.id('pair')), 2,
  'messages in the same minute are not collapsed');

select tests.login(tests.id('nora'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'reply');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('ada') and type = 'chat_message' and entity_id = tests.id('pair')), 1,
  'a reply notifies the other person');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('nora') and type = 'chat_message' and entity_id = tests.id('pair')), 2,
  'a reply does not notify its sender');

update public.conversation_participants set muted_until = 'infinity'
where conversation_id = tests.id('pair') and user_id = tests.id('nora');
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'while muted');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('nora') and entity_id = tests.id('pair')), 2,
  'a muted direct chat is not notified');

insert into public.messages (conversation_id, sender_id, kind, body)
values (tests.id('pair'), null, 'system', 'Server note');
select tests.eq((select count(*)::integer from public.notifications where entity_id = tests.id('pair')), 3,
  'a system message creates no notification');

insert into public.notification_preferences (user_id, notification_type, in_app_enabled, push_enabled)
values (tests.id('nora'), 'chat_message', false, false);
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'preferences off');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('nora') and entity_id = tests.id('pair')), 2,
  'a fully disabled chat preference creates no notification');

update public.conversation_participants set muted_until = null
where conversation_id = tests.id('pair') and user_id = tests.id('nora');
update public.notification_preferences
set in_app_enabled = true, push_enabled = false
where user_id = tests.id('nora') and notification_type = 'chat_message';
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'push off');
reset role;
select tests.eq((select push_status::text from public.notifications
  where user_id = tests.id('nora') and body_en = 'push off'), 'skipped',
  'disabled push is stored as skipped');

-- Company chat --------------------------------------------------------------------------
select tests.login(tests.id('ada'));
set role authenticated;
with c as (select (public.start_direct_conversation(null, tests.id('co'))).id)
select tests.set_id('co_conv', id) from c;
with m as (insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'hello') returning id)
select tests.set_id('cm1', id) from m;
reset role;

select tests.eq((select count(*)::integer from public.notifications
  where dedupe_key = 'chat:' || tests.id('cm1')::text and user_id = tests.id('owner')), 1,
  'the current owner is notified once');
select tests.eq((select count(*)::integer from public.notifications
  where dedupe_key = 'chat:' || tests.id('cm1')::text and user_id = tests.id('agent')), 1,
  'staff with view_chats are notified once');
select tests.eq((select count(*)::integer from public.notifications
  where dedupe_key = 'chat:' || tests.id('cm1')::text and user_id = tests.id('reader')), 1,
  'another view_chats member is notified once');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('clerk')), 0,
  'staff without view_chats are not notified');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('later')), 0,
  'a member without view_chats is not notified');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('ada')), 0,
  'the buyer is not notified of their own company message');

select tests.login(tests.id('owner'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'owner reply');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('ada')), 1,
  'a company reply notifies the buyer');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('owner')), 1,
  'a company reply does not notify the owner who sent it');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('agent')), 1,
  'a company reply does not notify the rest of the staff');

select tests.login(tests.id('reader'));
set role authenticated;
select public.mark_conversation_read(tests.id('co_conv'));
reset role;
update public.conversation_participants set muted_until = 'infinity'
where conversation_id = tests.id('co_conv') and user_id = tests.id('reader');
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'while staff muted');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('reader')), 1,
  'a muted staff member is not notified');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('owner')), 2,
  'the owner is still notified when another member is muted');

update public.company_members set status = 'removed' where user_id = tests.id('agent');
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'after removal');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('agent')), 2,
  'removed staff receive no later company notification');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('owner')), 3,
  'the owner is notified after a colleague is removed');

update public.conversation_participants set muted_until = null
where conversation_id = tests.id('co_conv') and user_id = tests.id('reader');
update public.company_members
set role = 'employee', permissions = array['create_listings']::public.company_permission[]
where company_id = tests.id('co') and user_id = tests.id('owner');
update public.company_members
set role = 'owner', permissions = enum_range(null::public.company_permission)
where company_id = tests.id('co') and user_id = tests.id('later');
update public.companies set owner_id = tests.id('later') where id = tests.id('co');
select tests.eq((select seller_id from public.conversations where id = tests.id('co_conv')), tests.id('owner'),
  'the conversation still records the original seller');

select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'new owner');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('owner')), 3,
  'the previous owner is not notified after losing chat access');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('later')), 1,
  'the new owner is notified');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('reader')), 2,
  'remaining view_chats staff are notified for the new owner');
select tests.eq((select count(*)::integer from public.notifications
  where dedupe_key like 'chat:%' and user_id = tests.id('later') and entity_id = tests.id('co_conv')), 1,
  'the new owner is not notified twice');

update public.profiles set status = 'banned' where id = tests.id('reader');
select tests.login(tests.id('ada'));
set role authenticated;
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'reader banned');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('reader')), 2,
  'a banned member is not notified');
select tests.eq((select count(*)::integer from public.notifications
  where entity_id = tests.id('co_conv') and user_id = tests.id('later')), 2,
  'the current owner is notified while a member is banned');
update public.profiles set status = 'active' where id = tests.id('reader');

-- Support -------------------------------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
with t as (insert into public.support_tickets (subject, category) values ('Need help', 'account') returning id)
select tests.set_id('ticket', id) from t;
with m as (insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'First') returning id)
select tests.set_id('sm1', id) from m;
insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'Second');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('admin') and type = 'support_reply' and entity_id = tests.id('ticket')), 2,
  'each user message notifies the admin');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('bea') and type = 'support_reply' and entity_id = tests.id('ticket')), 0,
  'a user message does not notify its author');
select tests.eq((select count(*)::integer from public.notifications where dedupe_key = 'support:' || tests.id('sm1')::text), 1,
  'a support message produces one notification');

select tests.login(tests.id('admin'));
set role authenticated;
insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'We can help');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('bea') and type = 'support_reply' and entity_id = tests.id('ticket')), 1,
  'a staff reply notifies the ticket owner');
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('admin') and type = 'support_reply' and entity_id = tests.id('ticket')), 2,
  'a staff reply does not notify the admin who sent it');

insert into public.notification_preferences (user_id, notification_type, in_app_enabled, push_enabled)
values (tests.id('bea'), 'support_reply', false, false);
select tests.login(tests.id('admin'));
set role authenticated;
insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'Another reply');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('bea') and entity_id = tests.id('ticket')), 1,
  'a disabled support preference creates no notification');

insert into public.notification_preferences (user_id, notification_type, in_app_enabled, push_enabled)
values (tests.id('admin'), 'support_reply', false, false);
select tests.login(tests.id('bea'));
set role authenticated;
insert into public.support_messages (ticket_id, body) values (tests.id('ticket'), 'Third');
reset role;
select tests.eq((select count(*)::integer from public.notifications
  where user_id = tests.id('admin') and entity_id = tests.id('ticket')), 2,
  'a disabled admin preference creates no support notification');

-- Realtime publication does not widen RLS ----------------------------------------------
select tests.eq((select count(*)::integer from pg_publication_tables
  where pubname = 'supabase_realtime' and schemaname = 'public'
    and tablename in (
      'messages', 'conversations', 'conversation_participants', 'notifications',
      'follows', 'support_messages', 'support_tickets')), 7,
  'realtime publishes chat, notifications, follows, and support');

select tests.login(tests.id('ada'));
set role authenticated;
insert into public.follows (followed_user_id) values (tests.id('nora'));
reset role;
select tests.login(tests.id('outsider'));
set role authenticated;
select tests.eq((select count(*)::integer from public.support_messages), 0,
  'published support replies stay private');
select tests.eq((select count(*)::integer from public.notifications), 0,
  'published notifications stay private');
select tests.eq((select count(*)::integer from public.follows), 0,
  'published follows stay private');
reset role;
select tests.logout();
set role anon;
select tests.throws($$ select count(*) from public.notifications $$,
  'anonymous clients cannot read published notifications', '42501');
select tests.throws($$ select count(*) from public.support_messages $$,
  'anonymous clients cannot read published support replies', '42501');
reset role;

select tests.finish();
rollback;
