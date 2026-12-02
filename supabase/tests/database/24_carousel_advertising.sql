-- Advertising inquiries stay on the support tables, in their own category.
begin;

select tests.set_id('noura', tests.create_user('noura-ads@example.com', 'Noura'));
select tests.set_id('omar', tests.create_user('omar-ads@example.com', 'Omar'));
select tests.set_id('admin', tests.create_user('admin-ads@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.login(tests.id('noura'));
set role authenticated;
select tests.set_id(
  'inquiry',
  public.open_support_ticket(
    'Carousel advertising',
    'Please feature my shop this week.',
    'advertising',
    '11111111-1111-4111-8111-111111111111'
  )
);
select tests.eq(
  public.open_support_ticket(
    'Carousel advertising',
    'Please feature my shop this week.',
    'advertising',
    '11111111-1111-4111-8111-111111111111'
  ),
  tests.id('inquiry'),
  'retrying the same inquiry returns the saved ticket'
);
select tests.eq(
  (select count(*)::integer from public.support_messages where ticket_id = tests.id('inquiry')),
  1,
  'a retried inquiry does not add a second opening message'
);
select tests.eq(
  (select count(*)::integer from public.list_support_tickets()),
  0,
  'technical support hides advertising inquiries'
);
select tests.eq(
  (select count(*)::integer from public.list_support_tickets('', null, 'advertising')),
  1,
  'the advertising inbox shows the inquiry'
);
reset role;
select tests.eq(
  (select count(*)::integer from public.notifications
    where entity_type = 'advertising_inquiry' and entity_id = tests.id('inquiry')),
  1,
  'one admin notification is stored for the opening message'
);
set role authenticated;

select tests.set_id(
  'followup',
  public.send_support_message(
    tests.id('inquiry'),
    'I can start on Monday.',
    '22222222-2222-4222-8222-222222222222'
  )
);
select tests.eq(
  public.send_support_message(
    tests.id('inquiry'),
    'I can start on Monday.',
    '22222222-2222-4222-8222-222222222222'
  ),
  tests.id('followup'),
  'retrying a follow-up returns the saved message'
);
select tests.eq(
  (select count(*)::integer from public.support_messages where ticket_id = tests.id('inquiry')),
  2,
  'the follow-up is stored once'
);
reset role;
select tests.eq(
  (select count(*)::integer from public.notifications
    where entity_type = 'advertising_inquiry' and entity_id = tests.id('inquiry')),
  2,
  'the follow-up notifies admins once'
);
reset role;

select tests.login(tests.id('omar'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.support_tickets),
  0,
  'another account cannot read the inquiry'
);
select tests.throws(
  $$ select public.support_thread(tests.id('inquiry')) $$,
  'another account cannot open the inquiry',
  'PT404'
);
select tests.throws(
  $$ select public.send_support_message(tests.id('inquiry'), 'Hello') $$,
  'another account cannot reply to the inquiry',
  'PT404'
);
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.eq(
  (select count(*)::integer from public.list_support_tickets('', null, 'advertising')),
  1,
  'an administrator sees the advertising inquiry'
);
insert into public.support_messages (ticket_id, body)
values (tests.id('inquiry'), 'Send the artwork and we will schedule it.');
reset role;

select tests.ok(
  exists (
    select 1 from public.notifications
    where user_id = tests.id('noura')
      and entity_type = 'advertising_inquiry'
      and entity_id = tests.id('inquiry')
  ),
  'the requester is notified on the advertising thread'
);

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_update_support_ticket(tests.id('inquiry'), 'closed');
reset role;

select tests.login(tests.id('noura'));
set role authenticated;
select tests.throws(
  $$ select public.send_support_message(tests.id('inquiry'), 'One more note') $$,
  'a closed inquiry does not take a reply',
  '23514'
);
select public.reopen_support_ticket(tests.id('inquiry'));
select tests.eq(
  (select status::text from public.support_tickets where id = tests.id('inquiry')),
  'open',
  'the requester can reopen the inquiry'
);
reset role;

select tests.finish();
rollback;
