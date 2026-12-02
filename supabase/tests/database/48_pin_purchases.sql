-- A purchased pin is applied only by the server role, lasts for the paid
-- days, and leaves the listing published when it ends.
begin;

select tests.set_id('seller', tests.create_user('pin-buyer@example.com', 'Pin Buyer'));
select tests.set_id('admin', tests.create_user('pin-buyer-admin@example.com', 'Pin Buyer Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));

select tests.ok(
  not has_function_privilege(
    'authenticated',
    'public.apply_pin_purchase(uuid,uuid,text,text,text,integer)',
    'execute'
  ),
  'a signed-in member cannot apply a pin purchase');
select tests.ok(
  has_function_privilege(
    'service_role',
    'public.apply_pin_purchase(uuid,uuid,text,text,text,integer)',
    'execute'
  ),
  'only the server role can apply a pin purchase');

select tests.login(tests.id('seller'));
set role authenticated;
select tests.eq(auth.uid(), tests.id('seller'), 'the seller session is authenticated');
with ins as (
  insert into public.listings (
    category_id, country_id, title, description, price_kwd
  )
  values (
    tests.id('misc'), tests.id('kw'), 'Draft to pin', 'A draft', 15
  )
  returning id
)
select tests.set_id('draft', id) from ins;
select tests.put_object('listing-images', tests.id('draft')::text || '/cover.jpg');
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('draft'), 'image', tests.id('draft')::text || '/cover.jpg', 0, 'image/jpeg');

select tests.throws(
  $$ update public.listings
     set pinned_at = now(),
         pin_expires_at = now() + interval '7 days'
     where id = tests.id('draft') $$,
  'the owner cannot pin a listing or choose its expiry',
  '42501');

select tests.throws(
  $$ select public.apply_pin_purchase(
       tests.id('seller'), tests.id('draft'),
       'com.alsoor.app.pin.7d', 'tx-member', 'Sandbox', 7) $$,
  'the purchase function rejects a member session',
  '42501');
select tests.throws(
  $$ insert into public.listing_pin_purchases (
       listing_id, owner_id, product_id, transaction_id, environment, days
     ) values (
       tests.id('draft'), tests.id('seller'),
       'com.alsoor.app.pin.7d', 'tx-member-row', 'Sandbox', 7
     ) $$,
  'a member cannot record a pin purchase',
  '42501');
reset role;

set role service_role;
select tests.throws(
  $$ select public.apply_pin_purchase(
       tests.id('seller'), tests.id('draft'),
       'com.alsoor.app.pin.7d', 'tx-apple', 'Sandbox', 7) $$,
  'an Apple purchase cannot pin a listing while payments are paused',
  'P0001');
select tests.throws(
  $$ select public.apply_pin_purchase(
       tests.id('seller'), tests.id('draft'),
       'knet.pin.7d', 'tx-knet', 'KNET', 7) $$,
  'a KNET purchase cannot pin a listing while payments are paused',
  'P0001');
select tests.ok(
  (select status = 'draft' and pinned_at is null and pin_expires_at is null
   from public.listings where id = tests.id('draft')),
  'a refused purchase leaves the draft unpublished and unpinned');
select tests.eq(
  (select count(*)::integer from public.listing_pin_purchases),
  0,
  'a refused purchase writes no purchase row');
reset role;

alter table public.listings disable trigger listings_15_pin_and_lifetime;
update public.listings
set status = 'active',
    published_at = coalesce(published_at, now()),
    ranked_at = now(),
    pinned_at = now() - interval '8 days',
    pin_expires_at = now() - interval '1 minute',
    expires_at = timestamptz '9999-12-31 00:00:00+00',
    delete_after = null
where id = tests.id('draft');
alter table public.listings enable trigger listings_15_pin_and_lifetime;

select public.expire_listing_pins();
select tests.eq(
  (select count(*)::integer from public.listings where id = tests.id('draft')),
  1,
  'expiration does not delete the listing');
select tests.ok(
  (select status = 'active'
     and pinned_at is null
     and pin_expires_at is null
     and delete_after is null
     and expires_at = timestamptz '9999-12-31 00:00:00+00'
   from public.listings where id = tests.id('draft')),
  'an expired paid pin leaves the homepage and keeps the listing permanent');

do $$
declare
  v_scheduled boolean := true;
begin
  if to_regclass('cron.job') is not null then
    execute $q$
      select exists (
        select 1 from cron.job
        where jobname = 'foursale-expire-listing-pins'
          and schedule = '*/5 * * * *'
          and command = 'select private.expire_listing_pins()'
      )
    $q$ into v_scheduled;
  end if;
  perform tests.ok(
    v_scheduled,
    'expired pins are scheduled every five minutes when pg_cron is installed');
end
$$;

alter table public.listings disable trigger listings_15_pin_and_lifetime;
update public.listings
set pinned_at = now() - interval '2 days',
    pin_expires_at = now() - interval '1 minute'
where id = tests.id('draft');
alter table public.listings enable trigger listings_15_pin_and_lifetime;
select tests.ok(
  (private.housekeeping() ->> 'expired_pins')::integer >= 1,
  'daily housekeeping clears expired pins');
select tests.ok(
  (select status = 'active' and pinned_at is null
     and expires_at = timestamptz '9999-12-31 00:00:00+00'
   from public.listings where id = tests.id('draft')),
  'housekeeping does not expire or delete the listing');

select tests.login(tests.id('seller'));
set role authenticated;
select tests.throws(
  $$ select public.admin_set_listing_pin(tests.id('draft'), true) $$,
  'a member cannot pin through the administrator function',
  '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select public.admin_set_listing_pin(tests.id('draft'), true);
select tests.ok(
  (select pinned_at is not null and pin_expires_at is null
     and status = 'active'
     and expires_at = timestamptz '9999-12-31 00:00:00+00'
   from public.listings where id = tests.id('draft')),
  'an administrator pin has no expiry and keeps the listing');
select public.expire_listing_pins();
select tests.ok(
  (select pinned_at is not null from public.listings where id = tests.id('draft')),
  'the expiry job does not remove an administrator pin');
select public.admin_set_listing_pin(tests.id('draft'), false);
select tests.ok(
  (select status = 'active'
     and pinned_at is null
     and pin_expires_at is null
     and expires_at = timestamptz '9999-12-31 00:00:00+00'
   from public.listings where id = tests.id('draft')),
  'an administrator can unpin without expiring the listing');
reset role;

select * from tests.finish();
rollback;
