-- Ordinary participants still cannot clear live support.
-- The administrator account that is a participant can hide it for themselves.
begin;

select tests.set_id('support_admin', tests.create_user('clear-support@example.com', 'Support Admin'));
select tests.set_id('member', tests.create_user('clear-member@example.com', 'Member'));
select tests.set_id('peer', tests.create_user('clear-peer@example.com', 'Peer'));

insert into private.admin_users (user_id, note)
values (tests.id('support_admin'), 'support');
update private.admin_users
set support_recipient = (user_id = tests.id('support_admin'));

select tests.login(tests.id('member'));
set role authenticated;
select tests.set_id('support_chat', id) from public.start_support_conversation();
select tests.throws(
  $$ select public.delete_conversation_for_me(tests.id('support_chat')) $$,
  'an ordinary participant cannot clear live support',
  '42501');
reset role;

select tests.login(tests.id('support_admin'));
set role authenticated;
select tests.lives(
  $$ select public.delete_conversation_for_me(tests.id('support_chat')) $$,
  'the administrator hides the conversation from their own inbox');
reset role;

select tests.ok(
  (
    select cleared_at is not null
    from public.conversation_participants
    where conversation_id = tests.id('support_chat')
      and user_id = tests.id('support_admin')
  ),
  'only the administrator participant is marked cleared');
select tests.ok(
  (
    select cleared_at is null
    from public.conversation_participants
    where conversation_id = tests.id('support_chat')
      and user_id = tests.id('member')
  ),
  'the ordinary participant keeps the conversation');

select tests.login(tests.id('peer'));
set role authenticated;
select tests.set_id('direct_chat', id)
from public.start_direct_conversation(tests.id('member'), null);
select tests.lives(
  $$ select public.delete_conversation_for_me(tests.id('direct_chat')) $$,
  'an ordinary user can still hide their own non-support conversation');
reset role;

rollback;
