-- One listing publication must not fan out creation_burst, and one push
-- event must not be reserved twice for the same device.
begin;

select tests.set_id('seller', tests.create_user('burst-seller@example.com', 'Seller'));
select tests.set_id('quiet', tests.create_user('burst-quiet@example.com', 'Quiet'));
select tests.set_id('admin', tests.create_user('burst-admin@example.com', 'Admin'));
select tests.set_id('second_admin', tests.create_user('burst-admin-2@example.com', 'Second'));
insert into private.admin_users (user_id) values (tests.id('admin')), (tests.id('second_admin'));

select tests.set_id('only', tests.create_live_listing(tests.id('quiet'), 'A single published listing'));
select tests.eq(
  (select count(*)::integer from public.listing_fraud_flags
   where listing_id = tests.id('only') and reason_code = 'creation_burst'),
  0,
  'one listing does not open a creation burst');
select tests.eq(
  (select count(*)::integer from public.notifications where dedupe_key like 'creation_burst:%'),
  0,
  'one listing does not alert administrators');

do $$
declare
  v_index integer;
begin
  for v_index in 1..10 loop
    perform tests.create_live_listing(tests.id('seller'), 'Hourly listing ' || v_index);
  end loop;
end
$$;

select tests.eq(
  (select count(*)::integer from public.listing_fraud_flags where reason_code = 'creation_burst'),
  0,
  'ten listings in an hour are not a burst');

select tests.set_id('eleventh', tests.create_live_listing(tests.id('seller'), 'Hourly listing 11'));
select tests.eq(
  (select count(*)::integer from public.listing_fraud_flags where reason_code = 'creation_burst'),
  1,
  'the eleventh listing opens one creation burst flag');
select tests.eq(
  (select count(*)::integer from public.notifications
   where dedupe_key = 'creation_burst:' || tests.id('seller')::text || ':'
     || to_char(now() at time zone 'utc', 'YYYYMMDDHH24')),
  2,
  'each administrator receives the burst once');
select tests.eq(
  (select count(*)::integer from public.notifications
   where user_id = tests.id('admin') and body_en = 'creation_burst'),
  1,
  'the same administrator does not receive a second copy of the burst');

select tests.set_id('twelfth', tests.create_live_listing(tests.id('seller'), 'Hourly listing 12'));
update public.listings
set title = 'Hourly listing 11 revised',
    description = 'Revised description without adding a listing'
where id = tests.id('eleventh');
update public.listings
set description = 'Revised again'
where id = tests.id('eleventh');

select tests.eq(
  (select count(*)::integer from public.listing_fraud_flags where reason_code = 'creation_burst'),
  1,
  'another listing and repeated edits do not open another burst');
select tests.eq(
  (select count(*)::integer from public.notifications where body_en = 'creation_burst'),
  2,
  'repeated inserts and updates do not alert the burst again');

select tests.set_id('linked', tests.create_live_listing(
  tests.id('quiet'),
  'A different moderation event',
  'miscellaneous',
  null,
  100
));
update public.listings
set description = 'Details at https://example.test/item'
where id = tests.id('linked');
select tests.eq(
  (select count(*)::integer from public.notifications
   where body_en = 'external_link' and dedupe_key like 'fraud_flag:%'),
  2,
  'a different fraud event still alerts every administrator once');

-- Device registration -----------------------------------------------------------
select tests.login(tests.id('admin'));
set role authenticated;
select public.register_push_token(
  'ios-token-phone-1-old', 'ios', '1.0.0', 'ar', 'installation-phone-1',
  'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
);
select public.register_push_token(
  'ios-token-phone-1-new', 'ios', '1.0.0', 'ar', 'installation-phone-1',
  'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
);
select tests.eq(
  (select count(*)::integer from public.push_tokens
   where user_id = tests.id('admin') and revoked_at is null),
  1,
  'refreshing one device replaces its previous token');
select tests.eq(
  (select token from public.push_tokens
   where user_id = tests.id('admin') and revoked_at is null),
  'ios-token-phone-1-new',
  'the active token is the latest one for that device');

select public.register_push_token(
  'ios-token-phone-2', 'ios', '1.0.0', 'ar', 'installation-phone-2',
  'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
);
select tests.eq(
  (select count(*)::integer from public.push_tokens
   where user_id = tests.id('admin') and revoked_at is null),
  2,
  'a second device keeps its own token');

select public.register_push_token('ios-token-legacy-old', 'ios', '1.0.0', 'ar');
select public.register_push_token('ios-token-legacy-new', 'ios', '1.0.0', 'ar');
select tests.eq(
  (select count(*)::integer from public.push_tokens
   where user_id = tests.id('admin') and revoked_at is null and installation_id is null),
  1,
  'legacy registrations without a device id collapse to one token');
select tests.eq(
  (select count(*)::integer from public.push_tokens
   where user_id = tests.id('admin') and revoked_at is null and installation_id is not null),
  2,
  'collapsing legacy tokens does not remove identified devices');
reset role;

insert into public.push_tokens (user_id, token, platform, last_seen_at)
values
  (tests.id('seller'), 'legacy-stale-token-1', 'ios', now() - interval '3 days'),
  (tests.id('seller'), 'legacy-stale-token-2', 'ios', now() - interval '1 day'),
  (tests.id('seller'), 'android-tablet-token', 'android', now());

select tests.login_service();
set role service_role;
select tests.eq(
  (select count(*)::integer from public.list_push_targets(tests.id('seller'))),
  2,
  'dispatch lists one legacy target per platform');
select tests.eq(
  (select token from public.list_push_targets(tests.id('seller')) where platform = 'ios'),
  'legacy-stale-token-2',
  'the legacy target is the newest token');
reset role;

insert into public.notifications (user_id, type, title_en, title_ar, body_en, push_status)
values (
  tests.id('admin'), 'system', 'Suspicious activity needs review',
  'نشاط يحتاج إلى مراجعة', 'creation_burst', 'pending'
);
select tests.set_id('note', id)
from public.notifications
where user_id = tests.id('admin') and body_en = 'creation_burst' and dedupe_key is null;
select tests.set_id('device', id)
from public.push_tokens
where token = 'ios-token-phone-1-new';

select tests.login(tests.id('seller'));
set role authenticated;
select tests.throws(
  $$ select public.reserve_push_delivery(tests.id('note'), tests.id('device')) $$,
  'a member cannot reserve push delivery', '42501', '%permission denied%');
reset role;

select tests.login_service();
set role service_role;
select tests.set_id(
  'delivery_claim',
  substr(public.reserve_push_delivery(tests.id('note'), tests.id('device')), 6)::uuid
);
select tests.ok(tests.id('delivery_claim') is not null, 'the first dispatcher reserves the device');
select tests.eq(
  public.reserve_push_delivery(tests.id('note'), tests.id('device')),
  'busy',
  'a concurrent dispatcher does not reserve the same device');
select tests.eq(
  public.finish_push_delivery(
    tests.id('note'), tests.id('device'), tests.id('delivery_claim'), 'failed'
  ),
  'failed',
  'the reservation owner can record a failure');
select tests.eq(
  public.finish_push_delivery(
    tests.id('note'), tests.id('device'), tests.id('delivery_claim'), 'sent'
  ),
  'lost',
  'a finished reservation cannot be completed again');
select tests.set_id(
  'retry_claim',
  substr(public.reserve_push_delivery(tests.id('note'), tests.id('device')), 6)::uuid
);
select tests.ok(tests.id('retry_claim') is not null, 'a failed delivery can be reserved again');
select public.finish_push_delivery(
  tests.id('note'), tests.id('device'), tests.id('retry_claim'), 'sent'
);
select tests.eq(
  public.reserve_push_delivery(tests.id('note'), tests.id('device')),
  'sent',
  'a successful delivery is not reserved again');
reset role;

select tests.finish();
rollback;
