-- Administrator-started chats stay between the two participants.
-- Live support uses the designated support account and refuses a missing one.
begin;

select tests.set_id('owner_admin', tests.create_user('owner-chat@example.com', 'Owner Admin'));
select tests.set_id('support_admin', tests.create_user('support-chat@example.com', 'Support Admin'));
select tests.set_id('member', tests.create_user('member-chat@example.com', 'Member'));
select tests.set_id('peer', tests.create_user('peer-chat@example.com', 'Peer'));
select tests.set_id('stranger', tests.create_user('stranger-chat@example.com', 'Stranger'));

insert into private.admin_users (user_id, note) values
  (tests.id('owner_admin'), 'owner'),
  (tests.id('support_admin'), 'support');
update private.admin_users
set support_recipient = (user_id = tests.id('support_admin'));

select tests.login(tests.id('member'));
set role authenticated;
select tests.set_id('support_chat', id) from public.start_support_conversation();
select tests.set_id('support_again', id) from public.start_support_conversation();
select tests.eq(
  tests.id('support_chat'),
  tests.id('support_again'),
  'opening support again returns the same conversation');
select tests.eq(
  (select seller_id from public.conversations where id = tests.id('support_chat')),
  tests.id('support_admin'),
  'support opens with the designated official account');
select tests.eq(
  (select buyer_id from public.conversations where id = tests.id('support_chat')),
  tests.id('member'),
  'the signed-in user is the other support participant');
select tests.ok(
  (select listing_id is null from public.conversations where id = tests.id('support_chat')),
  'support does not require a listing');
select tests.ok(
  (select id from public.start_direct_conversation(tests.id('peer'), null)) is not null,
  'ordinary user-to-user conversations still open');
select tests.throws(
  $$ select public.admin_start_direct_conversation(tests.id('peer')) $$,
  'an ordinary user cannot open an administrator conversation',
  '42501');
reset role;

select tests.login(tests.id('owner_admin'));
set role authenticated;
select tests.set_id('admin_chat', id)
from public.admin_start_direct_conversation(tests.id('member'));
select tests.set_id('admin_again', id)
from public.admin_start_direct_conversation(tests.id('member'));
select tests.eq(
  tests.id('admin_chat'),
  tests.id('admin_again'),
  'an administrator reopens the same direct conversation');
select tests.eq(
  (select count(*) from public.conversations where id = tests.id('support_chat')),
  1::bigint,
  'another administrator can read the official support thread');
select tests.ok(
  exists (
    select 1 from public.admin_audit_logs
    where action = 'admin_start_conversation'
      and entity_id = tests.id('admin_chat')
      and admin_id = tests.id('owner_admin')
      and details = jsonb_build_object('target_user_id', tests.id('member'))
  ),
  'the administrator conversation is audited without message text');
reset role;

select tests.login(tests.id('stranger'));
set role authenticated;
select tests.eq(
  (select count(*) from public.conversations where id = tests.id('support_chat')),
  0::bigint,
  'another user cannot read the support conversation');
select tests.eq(
  (select count(*) from public.messages where conversation_id = tests.id('support_chat')),
  0::bigint,
  'another user cannot read support messages');
reset role;

update public.profiles set is_verified = true where id = tests.id('support_admin');
select tests.login(tests.id('member'));
set role authenticated;
select tests.ok(
  exists (
    select 1 from public.administrator_ids() administrator_ids
    where administrator_ids = tests.id('support_admin')
  ),
  'a verified administrator is available for the gray badge');
select tests.ok(
  not exists (
    select 1 from public.administrator_ids() administrator_ids
    where administrator_ids = tests.id('owner_admin')
  ),
  'an unverified administrator is not shown as verified');
reset role;

update public.profiles
set account_type = 'personal',
    country_id = (select id from public.countries order by code limit 1)
where id in (tests.id('support_admin'), tests.id('owner_admin'));
select private.apply_official_support_company();
select tests.eq(
  (select account_type::text from public.profiles where id = tests.id('support_admin')),
  'company',
  'the official support account is represented as a company');
select tests.eq(
  (select account_type::text from public.profiles where id = tests.id('owner_admin')),
  'personal',
  'another administrator stays a personal account');
select tests.ok(
  (select is_verified from public.profiles where id = tests.id('support_admin')),
  'company identity does not change verification');
select tests.ok(
  exists (
    select 1 from public.companies
    where owner_id = tests.id('support_admin')
      and status = 'approved'
      and is_verified is false
      and name_en = 'ALSOOR'
      and name_ar = 'السور'
  ),
  'the official company row is approved and unverified');
select tests.eq(
  (select count(*) from public.companies where owner_id = tests.id('owner_admin')),
  0::bigint,
  'the other administrator does not receive a company');

update public.profiles set account_type = 'company' where id = tests.id('member');
select tests.login(tests.id('member'));
set role authenticated;
select tests.ok(
  not public.current_user_is_admin(),
  'a company account does not become an administrator');
reset role;

update private.admin_users set support_recipient = false;
select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.start_support_conversation() $$,
  'support stays closed when no official account is designated',
  'PT404');
reset role;

select tests.finish();
rollback;
