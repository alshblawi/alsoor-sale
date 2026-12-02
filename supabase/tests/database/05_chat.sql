-- Chat privacy, blocking, deletion windows, receipts, attachments.
begin;

select tests.set_id('sam', tests.create_user('sam@example.com', 'Sam'));
select tests.set_id('bea', tests.create_user('bea@example.com', 'Bea'));
select tests.set_id('oscar', tests.create_user('oscar@example.com', 'Oscar'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('listing', tests.create_live_listing(tests.id('sam'), 'Mountain bike'));

-- Bea starts a conversation ---------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
with c as (select (public.start_conversation(tests.id('listing'))).id)
select tests.set_id('conv', id) from c;
select tests.eq((public.start_conversation(tests.id('listing'))).id, tests.id('conv'),
  'starting again returns the same conversation');
select tests.lives($$ select public.set_conversation_mute(tests.id('conv'), 'infinity') $$, 'buyer mutes the chat');
with m as (insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Hello, is it available?') returning id)
select tests.set_id('m1', id) from m;
select tests.throws($$ insert into public.messages (conversation_id, kind, body) values (tests.id('conv'), 'system', 'x') $$,
  'clients cannot send system messages', '42501');
reset role;

select tests.login(tests.id('sam'));
set role authenticated;
select tests.throws($$ select public.start_conversation(tests.id('listing')) $$,
  'sellers cannot message their own listing', '23514', 'cannot_message_own_listing');
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('conv')), 1,
  'seller reads the conversation');
insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Yes, still available.');
select tests.ok(exists (select 1 from public.notifications where type = 'chat_message' and user_id = tests.id('sam')),
  'seller was notified of the message');
select tests.lives($$ select public.mark_conversation_read(tests.id('conv')) $$, 'seller marks the chat read');
select tests.ok(exists (select 1 from public.search_messages('availab', tests.id('conv'))), 'message search works');
reset role;

select tests.eq((select count(*)::integer from public.notifications where type = 'chat_message' and user_id = tests.id('bea')), 0,
  'muted participants are not notified');

-- Outsiders -------------------------------------------------------------------------
select tests.login(tests.id('oscar'));
set role authenticated;
select tests.eq((select count(*)::integer from public.conversations where id = tests.id('conv')), 0,
  'outsiders cannot see the conversation');
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('conv')), 0,
  'outsiders cannot read messages');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Intrusion') $$,
  'outsiders cannot post into the conversation', '42501');
select tests.eq((select count(*)::integer from public.search_messages('available')), 0,
  'message search only covers own conversations');
select tests.throws($$ select public.mark_conversation_read(tests.id('conv')) $$, 'outsiders cannot mark read', 'PT404');
select tests.eq((select count(*)::integer from public.get_user_presence(array[tests.id('sam')])), 0,
  'presence is hidden from users without a conversation');
reset role;

-- Receipts and presence ---------------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
select tests.ok((select last_read_at is not null from public.get_conversation_receipts(tests.id('conv'))),
  'buyer sees the seller read receipt');
select tests.eq((select count(*)::integer from public.get_user_presence(array[tests.id('sam')])), 1,
  'conversation partners see presence');
update public.user_privacy_settings set send_read_receipts = false where user_id = tests.id('bea');
select tests.ok((select last_read_at is null from public.get_conversation_receipts(tests.id('conv'))),
  'read receipts are reciprocal');
reset role;
-- now() is frozen inside the test transaction; move Bea's read marker back.
update public.conversation_participants set last_read_at = now() - interval '1 minute'
where conversation_id = tests.id('conv') and user_id = tests.id('bea');
select tests.login(tests.id('bea'));
set role authenticated;
select tests.eq((select unread_count from public.list_my_conversations()), 1, 'inbox shows unread count');
reset role;

-- Blocking ------------------------------------------------------------------------------
select tests.login(tests.id('sam'));
set role authenticated;
insert into public.user_blocks (blocked_id) values (tests.id('bea'));
reset role;
select tests.login(tests.id('bea'));
set role authenticated;
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Are you there?') $$,
  'blocked users cannot message', '42501', 'user_blocked');
select tests.eq((select count(*)::integer from public.user_blocks), 0, 'users cannot see who blocked them');
reset role;
select tests.login(tests.id('sam'));
set role authenticated;
select tests.affects($$ delete from public.user_blocks where blocked_id = tests.id('bea') $$, 1, 'users can unblock');
reset role;

-- Delete for everyone (24h) and per-user deletion -------------------------------------------
select tests.login(tests.id('sam'));
set role authenticated;
select tests.throws($$ select public.delete_message_for_everyone(tests.id('m1')) $$,
  'only the sender can delete a message', 'PT404');
reset role;

select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives($$ select public.delete_message_for_everyone(tests.id('m1')) $$, 'sender deletes within 24 hours');
reset role;
select tests.ok((select deleted_at is not null and body is null from public.messages where id = tests.id('m1')),
  'message content is erased for both parties');

select tests.login(tests.id('bea'));
set role authenticated;
with m as (insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Old message') returning id)
select tests.set_id('old', id) from m;
reset role;
update public.messages set created_at = now() - interval '25 hours' where id = tests.id('old');
select tests.login(tests.id('bea'));
set role authenticated;
select tests.throws($$ select public.delete_message_for_everyone(tests.id('old')) $$,
  'messages older than 24 hours cannot be deleted for everyone', '23514', 'delete_window_expired');
select tests.lives($$ select public.delete_conversation_for_me(tests.id('conv')) $$, 'buyer deletes the chat for herself');
reset role;
-- Separate "earlier" history from "later" messages despite the frozen now().
update public.messages set created_at = created_at - interval '1 hour' where conversation_id = tests.id('conv');
update public.conversation_participants set cleared_at = now() - interval '1 second'
where conversation_id = tests.id('conv') and user_id = tests.id('bea');
select tests.login(tests.id('bea'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('conv')), 0,
  'history is hidden for the user who deleted it');
reset role;
select tests.login(tests.id('sam'));
set role authenticated;
select tests.ok((select count(*) from public.messages where conversation_id = tests.id('conv')) >= 2,
  'the other participant keeps the history');
reset role;

-- Attachments --------------------------------------------------------------------------
select tests.login(tests.id('bea'));
set role authenticated;
select tests.lives($$ insert into storage.objects (bucket_id, name)
                      values ('chat-attachments', tests.id('conv') || '/' || tests.id('bea') || '/photo.jpg') $$,
  'participants upload chat attachments');
with m as (insert into public.messages (conversation_id, kind) values (tests.id('conv'), 'image') returning id)
select tests.set_id('img', id) from m;
select tests.lives($$ insert into public.message_attachments (message_id, kind, storage_path, mime_type)
                      values (tests.id('img'), 'image', tests.id('conv') || '/' || tests.id('bea') || '/photo.jpg', 'image/jpeg') $$,
  'sender attaches the uploaded file');
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('conv')), 1,
  'new messages appear after deleting the chat for me');
reset role;

select tests.login(tests.id('sam'));
set role authenticated;
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'chat-attachments'), 1,
  'the other participant can download the attachment');
select tests.throws($$ insert into public.message_attachments (message_id, kind, storage_path, mime_type)
                      values (tests.id('img'), 'image', tests.id('conv') || '/' || tests.id('sam') || '/x.jpg', 'image/jpeg') $$,
  'only the sender can attach to a message', '42501');
reset role;

select tests.login(tests.id('oscar'));
set role authenticated;
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'chat-attachments'), 0,
  'outsiders cannot read chat attachments');
select tests.throws($$ insert into storage.objects (bucket_id, name)
                       values ('chat-attachments', tests.id('conv') || '/' || tests.id('oscar') || '/x.jpg') $$,
  'outsiders cannot upload into a conversation', '42501');
select tests.throws($$ insert into storage.objects (bucket_id, name)
                       values ('chat-attachments', tests.id('conv') || '/' || tests.id('bea') || '/spoof.jpg') $$,
  'users cannot upload into another user''s folder', '42501');
reset role;

select tests.login(tests.id('bea'));
set role authenticated;
select public.delete_message_for_everyone(tests.id('img'));
reset role;
select tests.login(tests.id('sam'));
set role authenticated;
select tests.eq((select count(*)::integer from storage.objects where bucket_id = 'chat-attachments'), 0,
  'attachments of deleted messages are no longer readable');
reset role;
select tests.ok(exists (select 1 from private.storage_cleanup_queue where bucket_id = 'chat-attachments'),
  'deleted attachments are queued for storage cleanup');

-- Administrator access only after a report -------------------------------------------------
select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('conv')), 0,
  'admin cannot read unreported private chats');
reset role;
select tests.login(tests.id('sam'));
set role authenticated;
insert into public.reports (target_type, conversation_id, reason, details)
values ('conversation', tests.id('conv'), 'harassment', 'Abusive messages');
reset role;
select tests.login(tests.id('admin'));
set role authenticated;
select tests.ok((select count(*) from public.messages where conversation_id = tests.id('conv')) > 0,
  'admin can review a reported conversation');
reset role;

-- Company conversations: access follows permissions -------------------------------------------
select tests.set_id('owner', tests.create_user('owner@example.com', 'Owner'));
select tests.set_id('agent', tests.create_user('agent@example.com', 'Agent'));
select tests.set_id('clerk', tests.create_user('clerk@example.com', 'Clerk'));
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'chat-co'));
insert into public.company_members (company_id, user_id, role, permissions, status, joined_at) values
  (tests.id('co'), tests.id('agent'), 'employee', array['view_chats', 'reply_chats']::public.company_permission[], 'active', now()),
  (tests.id('co'), tests.id('clerk'), 'employee', array['create_listings']::public.company_permission[], 'active', now());
select tests.set_id('co_listing', tests.create_live_listing(tests.id('clerk'), 'Company sofa', 'furniture', tests.id('co')));

select tests.login(tests.id('bea'));
set role authenticated;
with c as (select (public.start_conversation(tests.id('co_listing'))).id)
select tests.set_id('co_conv', id) from c;
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'Is the sofa available?');
reset role;

select tests.login(tests.id('agent'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 1,
  'staff with view_chats read company conversations');
select tests.lives($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'Yes it is.') $$,
  'staff with reply_chats answer');
reset role;

select tests.login(tests.id('clerk'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'staff without view_chats cannot read, even as the poster');
reset role;

update public.company_members set status = 'removed' where user_id = tests.id('agent');
select tests.login(tests.id('agent'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'former employees lose chat access');
reset role;

select tests.finish();
rollback;
