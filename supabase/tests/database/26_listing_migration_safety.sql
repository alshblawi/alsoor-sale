-- Backfill safety: user-trigger disable, counters, and the UTC day conversion.
-- This file does not connect to a remote database.
begin;

select tests.set_id('seller', tests.create_user('safety-seller@example.com', 'Safety'));
select tests.set_id('safe', tests.create_live_listing(tests.id('seller'), 'Safety lamp'));

select set_config(
  'tests.safe_updated',
  (select updated_at::text from public.listings where id = tests.id('safe')),
  false
);
select set_config(
  'tests.safe_created',
  (select created_at::text from public.listings where id = tests.id('safe')),
  false
);
select set_config(
  'tests.safe_views',
  (select view_count::text from public.listing_stats where listing_id = tests.id('safe')),
  false
);
select set_config(
  'tests.safe_number',
  (select listing_number::text from public.listings where id = tests.id('safe')),
  false
);

-- Constraint checks stay active while user triggers are off. A savepoint
-- rolls the disable back, which is the same rollback a failed migration uses.
savepoint triggers_off;
alter table public.listings disable trigger user;
select tests.throws(
  $$ update public.listings set title = 'x' where id = tests.id('safe') $$,
  'check constraints still reject invalid rows while user triggers are disabled',
  '23514'
);
select tests.throws(
  $$ update public.listings
     set owner_id = '00000000-0000-4000-8000-000000009999'
     where id = tests.id('safe') $$,
  'foreign keys still apply while user triggers are disabled',
  '23503'
);
update public.listings
set title = 'Safety lamp retitled'
where id = tests.id('safe');
select tests.eq(
  (select updated_at::text from public.listings where id = tests.id('safe')),
  current_setting('tests.safe_updated'),
  'a number-style update does not rewrite updated_at while user triggers are off'
);
select tests.eq(
  (select created_at::text from public.listings where id = tests.id('safe')),
  current_setting('tests.safe_created'),
  'created_at stays unchanged while user triggers are off'
);
select tests.eq(
  (select view_count::text from public.listing_stats where listing_id = tests.id('safe')),
  current_setting('tests.safe_views'),
  'view_count stays unchanged while user triggers are off'
);
select tests.eq(
  (select listing_number::text from public.listings where id = tests.id('safe')),
  current_setting('tests.safe_number'),
  'the existing listing number stays unchanged'
);
rollback to savepoint triggers_off;

select tests.ok(
  not exists (
    select 1
    from pg_trigger
    where tgrelid = 'public.listings'::regclass
      and not tgisinternal
      and tgenabled <> 'O'
  ),
  'rolling back the disable leaves every listings user trigger enabled'
);
select tests.ok(
  (select count(*) = 9
   from pg_trigger
   where tgrelid = 'public.listings'::regclass
     and not tgisinternal
     and tgname in (
       'listings_10_client_guard',
       'listings_15_assign_number',
       'listings_20_protect_columns',
       'listings_30_validate',
       'listings_40_updated_at',
       'listings_after_write',
       'listings_after_delete',
       'listings_notify_followers',
       'listings_notify_renewed'
     )),
  'the listings trigger set from the migration history is present'
);

-- now() does not advance inside one transaction, so force a past value while
-- the trigger is off, turn the trigger back on, and confirm the next edit
-- replaces that past value.
alter table public.listings disable trigger user;
update public.listings
set updated_at = timestamptz '2020-01-01 00:00:00+00'
where id = tests.id('safe');
alter table public.listings enable trigger user;
update public.listings
set title = 'Safety lamp retitled'
where id = tests.id('safe');
select tests.ok(
  (select updated_at > timestamptz '2020-01-02 00:00:00+00'
   from public.listings where id = tests.id('safe')),
  'the updated_at trigger works again after it is re-enabled'
);

-- The recorded_at backfill must not touch listing_stats, and a UTC day must
-- not move when the session zone changes.
alter table private.listing_view_dedupe alter column recorded_at drop not null;
insert into private.listing_view_dedupe (listing_id, viewer_key, day, recorded_at)
values (tests.id('safe'), 'view:safety-backfill', date '2026-11-10', null);
set local time zone 'Asia/Kuwait';
update private.listing_view_dedupe
set recorded_at = least(
  now(),
  (((day + 1)::timestamp - interval '1 microsecond') at time zone 'UTC')
)
where viewer_key = 'view:safety-backfill'
  and recorded_at is null;
select tests.eq(
  (select recorded_at from private.listing_view_dedupe where viewer_key = 'view:safety-backfill'),
  timestamptz '2026-11-10 23:59:59.999999+00',
  'a stored calendar day becomes the end of that UTC day in any session zone'
);
select tests.eq(
  (select view_count::text from public.listing_stats where listing_id = tests.id('safe')),
  current_setting('tests.safe_views'),
  'converting old view rows does not change the view total'
);
select tests.ok(
  (select recorded_at <= now()
   from private.listing_view_dedupe
   where viewer_key = 'view:safety-backfill'),
  'a converted view timestamp is not in the future'
);

select tests.finish();
rollback;
