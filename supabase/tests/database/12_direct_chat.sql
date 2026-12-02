-- Direct user chats and company chats opened without a listing.
-- Company access follows view_chats / reply_chats. A participant row does
-- not grant access, and removing a member drops it immediately.
begin;

select tests.set_id('ada', tests.create_user('ada@example.com', 'Ada'));
select tests.set_id('nora', tests.create_user('nora@example.com', 'Nora'));
select tests.set_id('owner', tests.create_user('owner@example.com', 'Owner'));
select tests.set_id('agent', tests.create_user('agent@example.com', 'Agent'));
select tests.set_id('reader', tests.create_user('reader@example.com', 'Reader'));
select tests.set_id('clerk', tests.create_user('clerk@example.com', 'Clerk'));
select tests.set_id('outsider', tests.create_user('outsider@example.com', 'Outsider'));
select tests.set_id('buyer2', tests.create_user('buyer2@example.com', 'Buyer Two'));
select tests.set_id('later', tests.create_user('later@example.com', 'Later'));
select tests.set_id('co', tests.create_approved_company(tests.id('owner'), 'direct-co'));
insert into public.company_members (company_id, user_id, role, permissions, status, joined_at) values
  (tests.id('co'), tests.id('agent'), 'employee', array['view_chats', 'reply_chats']::public.company_permission[], 'active', now()),
  (tests.id('co'), tests.id('reader'), 'employee', array['view_chats']::public.company_permission[], 'active', now()),
  (tests.id('co'), tests.id('clerk'), 'employee', array['create_listings']::public.company_permission[], 'active', now());
update public.user_contact_settings set allow_chat = false where user_id = tests.id('owner');

-- User to user ------------------------------------------------------------------------
select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws($$ select public.start_direct_conversation(tests.id('ada'), null) $$,
  'a user cannot message themselves', '23514', 'cannot_message_self');
select tests.throws($$ select public.start_direct_conversation(null, null) $$,
  'a direct chat needs one target', '23514', 'chat_target_required');
select tests.throws($$ select public.start_direct_conversation(tests.id('nora'), tests.id('co')) $$,
  'a direct chat cannot target a user and a company', '23514', 'chat_target_required');
with c as (select (public.start_direct_conversation(tests.id('nora'), null)).id)
select tests.set_id('pair', id) from c;
select tests.eq((public.start_direct_conversation(tests.id('nora'), null)).id, tests.id('pair'),
  'opening the same user again returns the same conversation');
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'Hello Nora');
reset role;

select tests.eq((select count(*)::integer from public.conversation_participants where conversation_id = tests.id('pair')), 2,
  'a user chat records both people');
select tests.eq((
  select count(*)::integer from public.conversations
  where listing_id is null and company_id is null
    and buyer_id = tests.id('ada') and seller_id = tests.id('nora')
), 1, 'the first opener stays the buyer');

select tests.login(tests.id('nora'));
set role authenticated;
select tests.eq((public.start_direct_conversation(tests.id('ada'), null)).id, tests.id('pair'),
  'the other person opens the same conversation');
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('pair')), 1,
  'the other person reads the user chat');
insert into public.messages (conversation_id, body) values (tests.id('pair'), 'Hello Ada');
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('pair')), 2,
  'the first person reads the reply');
reset role;

select tests.login(tests.id('outsider'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('pair')), 0,
  'an outsider cannot read a user chat');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('pair'), 'nope') $$,
  'an outsider cannot post in a user chat', '42501');
reset role;

update public.profiles set status = 'banned' where id = tests.id('later');
select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws($$ select public.start_direct_conversation(tests.id('later'), null) $$,
  'a banned user cannot be messaged', '23514', 'user_not_available');
reset role;
update public.profiles set status = 'active' where id = tests.id('later');

update public.user_contact_settings set allow_chat = false where user_id = tests.id('later');
select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws($$ select public.start_direct_conversation(tests.id('later'), null) $$,
  'chat disabled by the recipient is refused', '23514', 'seller_chat_disabled');
reset role;

select tests.login(tests.id('nora'));
set role authenticated;
insert into public.user_blocks (blocked_id) values (tests.id('ada'));
select tests.throws($$ select public.start_direct_conversation(tests.id('ada'), null) $$,
  'a block prevents reopening the user chat', '42501', 'user_blocked');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('pair'), 'blocked') $$,
  'a blocked pair cannot send', '42501', 'user_blocked');
select tests.affects($$ delete from public.user_blocks where blocked_id = tests.id('ada') $$, 1,
  'the block can be removed');
select tests.lives($$ insert into public.messages (conversation_id, body) values (tests.id('pair'), 'unblocked') $$,
  'messages work again after the block is removed');
reset role;

-- Company chat ------------------------------------------------------------------------
select tests.login(tests.id('ada'));
set role authenticated;
with c as (select (public.start_direct_conversation(null, tests.id('co'))).id)
select tests.set_id('co_conv', id) from c;
select tests.eq((public.start_direct_conversation(null, tests.id('co'))).id, tests.id('co_conv'),
  'opening the same company again returns the same conversation');
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'Hello company');
reset role;

select tests.eq((select seller_id from public.conversations where id = tests.id('co_conv')), tests.id('owner'),
  'the company conversation records the owner as seller');
select tests.eq((select company_id from public.conversations where id = tests.id('co_conv')), tests.id('co'),
  'the company conversation keeps the company');
select tests.eq((select count(*)::integer from public.conversation_participants where conversation_id = tests.id('co_conv')), 1,
  'starting a company chat records only the buyer');
select tests.eq((select user_id from public.conversation_participants where conversation_id = tests.id('co_conv')), tests.id('ada'),
  'the recorded participant is the buyer');
select tests.eq((select count(*)::integer from public.notifications
  where type = 'chat_message' and entity_id = tests.id('co_conv') and user_id = tests.id('owner')), 1,
  'the owner is notified of a company message');
select tests.eq((select count(*)::integer from public.notifications
  where type = 'chat_message' and entity_id = tests.id('co_conv') and user_id = tests.id('agent')), 1,
  'staff who can view chats are notified');
select tests.eq((select count(*)::integer from public.notifications
  where type = 'chat_message' and entity_id = tests.id('co_conv') and user_id = tests.id('reader')), 1,
  'a read-only member is notified');
select tests.eq((select count(*)::integer from public.notifications
  where type = 'chat_message' and entity_id = tests.id('co_conv') and user_id = tests.id('clerk')), 0,
  'staff without view_chats are not notified');

select tests.login(tests.id('owner'));
set role authenticated;
select tests.throws($$ select public.start_direct_conversation(null, tests.id('co')) $$,
  'the owner cannot open a chat with their own company', '23514', 'cannot_message_self');
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 1,
  'the owner reads the company chat before having a participant row');
select tests.eq((select count(*)::integer from public.list_my_conversations() where conversation_id = tests.id('co_conv')), 1,
  'the owner inbox includes the company chat');
insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'Owner reply');
reset role;

select tests.eq((select role::text from public.conversation_participants
  where conversation_id = tests.id('co_conv') and user_id = tests.id('owner')), 'seller',
  'replying records the owner on demand');

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 2,
  'the buyer reads the owner reply');
reset role;

select tests.login(tests.id('reader'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 2,
  'staff with view_chats read the company chat');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'reader') $$,
  'view_chats does not allow a reply', '42501');
reset role;

select tests.login(tests.id('agent'));
set role authenticated;
select tests.throws($$ select public.start_direct_conversation(null, tests.id('co')) $$,
  'staff cannot open a chat with their own company', '23514', 'cannot_message_self');
select tests.lives($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'Agent reply') $$,
  'staff with reply_chats answer');
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 3,
  'the buyer reads the staff reply');
reset role;

select tests.login(tests.id('clerk'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'staff without view_chats cannot read the company chat');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'clerk') $$,
  'staff without reply_chats cannot answer', '42501');
reset role;

insert into public.conversation_participants (conversation_id, user_id, role)
values (tests.id('co_conv'), tests.id('clerk'), 'seller');
select tests.login(tests.id('clerk'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'a participant row does not grant read access');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'still no') $$,
  'a participant row does not grant reply access', '42501');
reset role;

select tests.login(tests.id('outsider'));
set role authenticated;
select tests.eq((select count(*)::integer from public.conversations where id = tests.id('co_conv')), 0,
  'an outsider cannot see the company conversation');
reset role;

select tests.login(tests.id('buyer2'));
set role authenticated;
with c as (select (public.start_direct_conversation(null, tests.id('co'))).id)
select tests.set_id('co_conv_2', id) from c;
select tests.ok(tests.id('co_conv_2') <> tests.id('co_conv'),
  'another buyer gets a separate company conversation');
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'another buyer cannot read the first company conversation');
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
insert into public.user_blocks (blocked_id) values (tests.id('owner'));
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'blocked owner') $$,
  'the buyer cannot message a blocked company owner', '42501', 'user_blocked');
select tests.throws($$ select public.start_direct_conversation(null, tests.id('co')) $$,
  'a block prevents reopening the company chat', '42501', 'user_blocked');
reset role;
select tests.login(tests.id('owner'));
set role authenticated;
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'blocked buyer') $$,
  'the owner cannot reply to someone who blocked them', '42501', 'user_blocked');
reset role;
select tests.login(tests.id('agent'));
set role authenticated;
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'staff still replies') $$,
  'a block with the company owner stops every participant, including other staff', '42501', 'user_blocked');
reset role;
select tests.login(tests.id('ada'));
set role authenticated;
select tests.affects($$ delete from public.user_blocks where blocked_id = tests.id('owner') $$, 1,
  'the buyer can remove the company block');
select tests.lives($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'back') $$,
  'the buyer can message the company after unblocking');
reset role;

update public.company_members set status = 'removed' where user_id = tests.id('agent');
select tests.login(tests.id('agent'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'removed staff lose access even after replying');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'former') $$,
  'removed staff cannot reply', '42501');
reset role;

insert into public.company_members (company_id, user_id, role, permissions, status, joined_at) values
  (tests.id('co'), tests.id('later'), 'employee', array['view_chats', 'reply_chats']::public.company_permission[], 'active', now());
select tests.login(tests.id('later'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 4,
  'staff added later can read the existing company chat');
select tests.lives($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'joined later') $$,
  'staff added later can reply');
reset role;

update public.company_members
set role = 'employee', permissions = array['create_listings']::public.company_permission[]
where company_id = tests.id('co') and user_id = tests.id('owner');
select tests.login(tests.id('owner'));
set role authenticated;
select tests.eq((select count(*)::integer from public.messages where conversation_id = tests.id('co_conv')), 0,
  'the recorded seller loses access when chat permission is removed');
select tests.throws($$ insert into public.messages (conversation_id, body) values (tests.id('co_conv'), 'former owner') $$,
  'seller_id does not keep reply access', '42501');
reset role;

update public.companies set status = 'suspended' where id = tests.id('co');
select tests.login(tests.id('outsider'));
set role authenticated;
select tests.throws($$ select public.start_direct_conversation(null, tests.id('co')) $$,
  'a suspended company cannot be messaged', '23514', 'company_not_available');
reset role;

select tests.finish();
rollback;
