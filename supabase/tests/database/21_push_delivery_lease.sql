-- Push claims stay pending until the dispatcher settles them.
begin;

select tests.set_id('ada', tests.create_user('ada-push@example.com', 'Ada'));
insert into public.notifications (
  user_id, type, title_en, title_ar, push_status, created_at
) values (
  tests.id('ada'), 'system', 'Older', 'أقدم', 'pending', now() - interval '2 minutes'
);
select tests.set_id('older', id) from public.notifications where title_en = 'Older';

select tests.login(tests.id('ada'));
set role authenticated;
select tests.throws(
  $$ select * from public.claim_push_notifications(1) $$,
  'a signed-in user cannot claim push notifications', '42501', '%permission denied%');
select tests.throws(
  $$ select public.complete_push_notification(tests.id('older'), gen_random_uuid(), 'sent') $$,
  'a signed-in user cannot settle a push notification', '42501', '%permission denied%');
reset role;
select tests.logout();
select tests.throws(
  $$ select * from public.claim_push_notifications(1) $$,
  'a database owner without the service role cannot claim', '42501', 'forbidden');
select tests.login_service();
set role service_role;
select tests.set_id('token', claim_token)
from public.claim_push_notifications(1)
where id = tests.id('older');
reset role;

select tests.eq(
  (select push_status::text from public.notifications where id = tests.id('older')),
  'pending',
  'claiming a notification does not mark it sent');
select tests.eq(
  (select push_attempt_count from public.notifications where id = tests.id('older')),
  1,
  'a claim counts one attempt');
select tests.ok(
  (select push_lease_until > now() and push_claim_token = tests.id('token')
   from public.notifications where id = tests.id('older')),
  'a claim holds a lease and token');

select tests.login_service();
set role service_role;
select tests.eq(
  (select count(*)::integer from public.claim_push_notifications(10) where id = tests.id('older')),
  0,
  'an active lease is not claimed twice');
select tests.eq(
  public.complete_push_notification(tests.id('older'), tests.id('token'), 'sent'),
  'sent',
  'the claim owner can record FCM acceptance');
select tests.eq(
  public.complete_push_notification(tests.id('older'), tests.id('token'), 'sent'),
  'lost',
  'a second acceptance does not change the row again');
reset role;
select tests.eq(
  (select push_status::text from public.notifications where id = tests.id('older')),
  'sent',
  'acceptance is stored only after the dispatcher settles it');

insert into public.notifications (
  user_id, type, title_en, title_ar, push_status, created_at
) values (
  tests.id('ada'), 'system', 'Newer', 'أحدث', 'pending', now() - interval '1 minute'
);
select tests.set_id('newer', id) from public.notifications where title_en = 'Newer';

select tests.login_service();
set role service_role;
select tests.set_id('newer_token', claim_token)
from public.claim_push_notifications(10)
where id = tests.id('newer');
select tests.eq(
  public.complete_push_notification(tests.id('newer'), tests.id('newer_token'), 'retry'),
  'retry',
  'a transient failure keeps the notification pending');
select tests.eq(
  (select count(*)::integer from public.claim_push_notifications(10) where id = tests.id('newer')),
  0,
  'the retry backoff is not claimed immediately');
reset role;
select tests.eq(
  (select push_status::text from public.notifications where id = tests.id('newer')),
  'pending',
  'a retry does not mark the notification failed');

update public.notifications
set push_lease_until = now() - interval '1 minute',
    push_attempt_count = 4,
    push_claim_token = null
where id = tests.id('newer');
select tests.login_service();
set role service_role;
select tests.set_id('final_token', claim_token)
from public.claim_push_notifications(10)
where id = tests.id('newer');
select tests.eq(
  public.complete_push_notification(tests.id('newer'), tests.id('final_token'), 'retry'),
  'failed',
  'the fifth transient failure is stored as failed');
reset role;
select tests.eq(
  (select push_status::text from public.notifications where id = tests.id('newer')),
  'failed',
  'an exhausted notification is not claimed again');

select tests.finish();
rollback;
