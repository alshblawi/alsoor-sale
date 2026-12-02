-- Reports stay private, blocks close both directions, and a second block is safe.
begin;

select tests.set_id('ada', tests.create_user('ada-block@example.com', 'Ada'));
select tests.set_id('noura', tests.create_user('noura-block@example.com', 'Noura'));
select tests.set_id('admin', tests.create_user('admin-block@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('listing', tests.create_live_listing(tests.id('ada'), 'Reported bicycle'));

select tests.login(tests.id('noura'));
set role authenticated;
with c as (select (public.start_conversation(tests.id('listing'))).id)
select tests.set_id('conv', id) from c;
insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Is this still available?');

insert into public.reports (target_type, listing_id, reason, details)
values ('listing', tests.id('listing'), 'fraud', 'The photo does not match.');
select tests.ok(
  exists (
    select 1 from public.reports r
    where r.reporter_id = tests.id('noura')
      and r.listing_id = tests.id('listing')
      and r.reason = 'fraud'
      and r.details = 'The photo does not match.'
      and r.case_id is not null
      and r.created_at is not null
  ),
  'a listing report stores the reporter, reason, details, and case'
);
insert into public.reports (target_type, reported_user_id, reason)
values ('user', tests.id('ada'), 'harassment');
select tests.lives($$ select public.block_user(tests.id('ada')) $$, 'noura blocks ada');
select tests.lives($$ select public.block_user(tests.id('ada')) $$, 'blocking again does nothing');
select tests.throws($$ select public.block_user(tests.id('noura')) $$,
  'a user cannot block themselves', '23514', 'cannot_block_self');
select tests.eq(
  (select messaging_closed from public.conversation_block_state(tests.id('ada'))),
  true,
  'the blocker sees messaging as closed'
);
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.eq((select count(*)::integer from public.reports), 0,
  'the reported user cannot read the reports');
select tests.eq((select count(*)::integer from public.user_blocks), 0,
  'the blocked user cannot see the block');
select tests.affects(
  $$ delete from public.user_blocks where blocked_id = tests.id('ada') $$,
  0,
  'the blocked user cannot remove the other block'
);
select tests.throws(
  $$ update public.reports set status = 'dismissed' $$,
  'a user cannot change reports', '42501'
);
select tests.throws(
  $$ insert into public.messages (conversation_id, body) values (tests.id('conv'), 'reply') $$,
  'an existing conversation rejects the blocked sender', '42501', 'user_blocked'
);
select tests.throws(
  $$ select public.start_direct_conversation(tests.id('noura'), null) $$,
  'a block prevents a new conversation', '42501', 'user_blocked'
);
select tests.eq(
  (select blocked_by_me from public.conversation_block_state(tests.id('noura'))),
  false,
  'ada did not create the block'
);
select tests.eq(
  (select messaging_closed from public.conversation_block_state(tests.id('noura'))),
  true,
  'ada still cannot message while noura''s block is active'
);
reset role;

select tests.login(tests.id('noura'));
set role authenticated;
select tests.throws(
  $$ insert into public.messages (conversation_id, body) values (tests.id('conv'), 'another') $$,
  'the blocker also cannot send', '42501', 'user_blocked'
);
select tests.affects(
  $$ delete from public.user_blocks where blocked_id = tests.id('ada') $$,
  1,
  'unblocking removes only noura''s block'
);
reset role;

select tests.login(tests.id('ada'));
set role authenticated;
select tests.lives(
  $$ insert into public.messages (conversation_id, body) values (tests.id('conv'), 'Thanks') $$,
  'messages work again after the only block is removed'
);
select tests.lives($$ select public.block_user(tests.id('noura')) $$, 'ada blocks noura');
reset role;

select tests.login(tests.id('noura'));
set role authenticated;
select tests.lives($$ select public.block_user(tests.id('ada')) $$, 'noura blocks ada as well');
select tests.affects(
  $$ delete from public.user_blocks where blocked_id = tests.id('ada') $$,
  1,
  'noura can remove only her own block'
);
select tests.throws(
  $$ insert into public.messages (conversation_id, body) values (tests.id('conv'), 'still closed') $$,
  'ada''s remaining block keeps messaging closed', '42501', 'user_blocked'
);
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq((select count(*)::integer from public.reports), 2,
  'an administrator can read both reports');
select tests.ok(
  exists (
    select 1 from public.moderation_cases mc
    where mc.target_type = 'listing' and mc.target_id = tests.id('listing') and mc.report_count >= 1
  ),
  'the administrator can review the moderation case'
);
reset role;

select tests.finish();
rollback;
