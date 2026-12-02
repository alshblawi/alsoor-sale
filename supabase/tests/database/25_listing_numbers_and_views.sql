-- Listing numbers and rolling 24-hour views.
-- The migration has already been applied by the local runner. This file does
-- not connect to a remote database.
begin;

-- Earlier test files roll back their listings, but nextval is not rolled back.
-- An empty table must not pull the sequence back to 1.
select set_config(
  'tests.seq_next_empty',
  (
    select (case when is_called then last_value + 1 else last_value end)::text
    from public.listing_public_number_seq
  ),
  false
);
select private.sync_listing_public_number_seq();
select tests.eq(
  (
    select case when is_called then last_value + 1 else last_value end
    from public.listing_public_number_seq
  ),
  current_setting('tests.seq_next_empty')::bigint,
  'synchronizing an empty table does not rewind the sequence'
);
select tests.ok(
  current_setting('tests.seq_next_empty')::bigint >= 1,
  'a fresh sequence starts at 1 and only moves forward'
);

select tests.set_id('seller', tests.create_user('numbers-seller@example.com', 'Seller'));
select tests.set_id('buyer', tests.create_user('numbers-buyer@example.com', 'Buyer'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));

select tests.set_id('first', tests.create_live_listing(tests.id('seller'), 'Numbered lamp'));
select tests.set_id('second', tests.create_live_listing(tests.id('seller'), 'Numbered chair'));

select tests.ok(
  (select listing_number from public.listings where id = tests.id('second'))
    = (select listing_number from public.listings where id = tests.id('first')) + 1,
  'new listings receive the next permanent number'
);
select tests.ok(
  (select count(distinct listing_number) = count(*) from public.listings),
  'listing numbers are unique'
);

select set_config(
  'tests.first_created',
  (select created_at::text from public.listings where id = tests.id('first')),
  false
);
select set_config(
  'tests.first_number',
  (select listing_number::text from public.listings where id = tests.id('first')),
  false
);
update public.listings
set title = 'Numbered lamp edited'
where id = tests.id('first');
select tests.eq(
  (select listing_number::text from public.listings where id = tests.id('first')),
  current_setting('tests.first_number'),
  'editing does not change the listing number'
);
select tests.eq(
  (select created_at::text from public.listings where id = tests.id('first')),
  current_setting('tests.first_created'),
  'editing does not change created_at'
);

-- Backfill ordering, on a copy so live rows are not rewritten.
create temporary table number_sample (
  id uuid primary key,
  created_at timestamptz not null,
  listing_number bigint
);
insert into number_sample (id, created_at) values
  ('00000000-0000-4000-8000-000000000003', '2026-03-01 00:00:00+00'),
  ('00000000-0000-4000-8000-000000000001', '2026-01-01 00:00:00+00'),
  ('00000000-0000-4000-8000-000000000002', '2026-01-01 00:00:00+00');
with numbered as (
  select
    id,
    row_number() over (order by created_at asc, id asc) as assigned_number
  from number_sample
)
update number_sample as sample
set listing_number = numbered.assigned_number
from numbered
where sample.id = numbered.id;
select tests.eq(
  (select listing_number from number_sample
    where id = '00000000-0000-4000-8000-000000000001'),
  1::bigint,
  'backfill orders by created_at then id'
);
select tests.eq(
  (select listing_number from number_sample
    where id = '00000000-0000-4000-8000-000000000002'),
  2::bigint,
  'the same timestamp keeps the smaller id first'
);
select tests.eq(
  (select listing_number from number_sample
    where id = '00000000-0000-4000-8000-000000000003'),
  3::bigint,
  'a later publication receives the later number'
);

-- Deleting a listing does not return its number to the sequence.
select set_config(
  'tests.retired_number',
  (select listing_number::text from public.listings where id = tests.id('second')),
  false
);
delete from public.listings where id = tests.id('second');
select set_config(
  'tests.seq_next_after_delete',
  (
    select (case when is_called then last_value + 1 else last_value end)::text
    from public.listing_public_number_seq
  ),
  false
);
select private.sync_listing_public_number_seq();
select tests.eq(
  (
    select case when is_called then last_value + 1 else last_value end
    from public.listing_public_number_seq
  ),
  current_setting('tests.seq_next_after_delete')::bigint,
  'deleting the highest listing does not rewind the sequence'
);
select tests.set_id('third', tests.create_live_listing(tests.id('seller'), 'Numbered table'));
select tests.ok(
  (select listing_number from public.listings where id = tests.id('third'))
    > current_setting('tests.retired_number')::bigint,
  'a deleted listing number is not reused'
);

-- A sequence left behind the stored numbers moves forward once.
-- A sequence already past a deleted number stays there.
select setval('public.listing_public_number_seq', 1, false);
select private.sync_listing_public_number_seq();
select tests.eq(
  (
    select case when is_called then last_value + 1 else last_value end
    from public.listing_public_number_seq
  ),
  (select max(listing_number) + 1 from public.listings),
  'a sequence behind existing numbers advances past the highest'
);
select set_config(
  'tests.ahead_floor',
  ((select max(listing_number) from public.listings) + 1000)::text,
  false
);
select setval(
  'public.listing_public_number_seq',
  current_setting('tests.ahead_floor')::bigint,
  true
);
select private.sync_listing_public_number_seq();
select tests.eq(
  (
    select case when is_called then last_value + 1 else last_value end
    from public.listing_public_number_seq
  ),
  current_setting('tests.ahead_floor')::bigint + 1,
  'a sequence ahead of the remaining listings stays ahead'
);
select tests.set_id(
  'after_ahead',
  tests.create_live_listing(tests.id('seller'), 'Numbered after the high water mark')
);
select tests.eq(
  (select listing_number from public.listings where id = tests.id('after_ahead')),
  current_setting('tests.ahead_floor')::bigint + 1,
  'the next listing keeps the sequence high-water mark'
);

-- Clients cannot choose or change the number, or write the view counter.
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.throws($$
  insert into public.listings (category_id, country_id, title, listing_number)
  values (tests.id('misc'), tests.id('kw'), 'Forged number', 1) $$,
  'clients cannot insert a listing number', '42501');
select tests.throws($$
  update public.listings set listing_number = 1 where id = tests.id('first') $$,
  'clients cannot change a listing number', '42501');
select tests.throws($$
  update public.listings set created_at = now() where id = tests.id('first') $$,
  'clients cannot change created_at', '42501');
select tests.throws($$
  update public.listing_stats set view_count = 100 where listing_id = tests.id('first') $$,
  'clients cannot write view_count', '42501');
select tests.throws($$
  select nextval('public.listing_public_number_seq') $$,
  'clients cannot take sequence values', '42501');

-- Column privileges already reject clients. These checks prove the trigger
-- still replaces a supplied number and blocks a change by the table owner.
reset role;
grant insert (listing_number) on public.listings to authenticated;
select tests.login(tests.id('seller'));
set role authenticated;
with ins as (
  insert into public.listings (
    category_id, country_id, title, description, price_kwd, listing_number
  )
  values (
    tests.id('misc'), tests.id('kw'), 'Forced number', 'Not chosen by the client', 10, 9000000001
  )
  returning id
)
select tests.set_id('forced', id) from ins;
reset role;
select tests.ok(
  (select listing_number from public.listings where id = tests.id('forced')) <> 9000000001,
  'a client-supplied number is discarded'
);
revoke insert (listing_number) on public.listings from authenticated;
delete from public.listings where id = tests.id('forced');
select tests.throws($$
  update public.listings
  set listing_number = listing_number + 1
  where id = tests.id('first')
$$, 'the table owner cannot change a listing number', '42501');

-- Views ---------------------------------------------------------------------
select tests.login(tests.id('buyer'));
set role authenticated;
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  0::bigint,
  'a new listing starts at zero views'
);
select public.record_listing_view(tests.id('first'));
select public.record_listing_view(tests.id('first'));
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  1::bigint,
  'the same viewer counts once'
);

-- Within 24 hours, including across midnight, a second call does not count.
reset role;
update private.listing_view_dedupe
set day = (now() - interval '23 hours')::date,
    recorded_at = now() - interval '23 hours'
where listing_id = tests.id('first')
  and viewer_key like 'view:%';
select tests.login(tests.id('buyer'));
set role authenticated;
select public.record_listing_view(tests.id('first'));
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  1::bigint,
  'a view 23 hours later, on another calendar day, does not count'
);

-- The same calendar day can count again only after the recorded instant is
-- 24 hours old. The conflict update must bump once, not twice.
reset role;
update private.listing_view_dedupe
set day = current_date,
    recorded_at = now() - interval '25 hours'
where listing_id = tests.id('first')
  and viewer_key like 'view:%';
select tests.login(tests.id('buyer'));
set role authenticated;
select public.record_listing_view(tests.id('first'));
select public.record_listing_view(tests.id('first'));
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  2::bigint,
  'a view older than 24 hours counts once more'
);

-- Drafts, expired listings, and old sold listings are not public views.
reset role;
with ins as (
  insert into public.listings (owner_id, category_id, country_id, title, description, price_kwd)
  values (
    tests.id('seller'), tests.id('misc'), tests.id('kw'),
    'Hidden draft', 'Still private', 10
  )
  returning id
)
select tests.set_id('draft', id) from ins;
select tests.login(tests.id('buyer'));
set role authenticated;
select public.record_listing_view(tests.id('draft'));
reset role;
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('draft')),
  0::bigint,
  'a draft is not counted'
);
update public.listings
set expires_at = now() - interval '1 minute'
where id = tests.id('first');
select tests.login(tests.id('buyer'));
set role authenticated;
select public.record_listing_view(tests.id('first'));
reset role;
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  2::bigint,
  'an expired listing is not counted'
);

-- Owner views and anonymous guests.
reset role;
update public.listings
set expires_at = now() + interval '7 days'
where id = tests.id('first');
select tests.login(tests.id('seller'));
set role authenticated;
select public.record_listing_view(tests.id('first'));
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  2::bigint,
  'the owner is not counted'
);
select tests.logout();
set role anon;
select public.record_listing_view(tests.id('first'), 'short');
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  2::bigint,
  'a short guest token is ignored'
);
select public.record_listing_view(tests.id('first'), 'guest-session-0001');
select public.record_listing_view(tests.id('first'), 'guest-session-0001');
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  3::bigint,
  'one guest session counts once'
);

-- Sold listings follow the public 30-day window. A direct status change is
-- allowed here only because the test role is the table owner.
reset role;
select tests.set_id('sold', tests.create_live_listing(tests.id('seller'), 'Sold lamp'));
update public.listings
set status = 'sold'
where id = tests.id('sold');
select tests.login(tests.id('buyer'));
set role authenticated;
select public.record_listing_view(tests.id('sold'));
select public.record_listing_view(tests.id('sold'));
reset role;
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('sold')),
  1::bigint,
  'a listing sold within 30 days counts once'
);
update public.listings
set sold_at = now() - interval '31 days'
where id = tests.id('sold');
select tests.logout();
set role anon;
select public.record_listing_view(tests.id('sold'), 'guest-session-sold01');
reset role;
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('sold')),
  1::bigint,
  'a listing sold more than 30 days ago is not counted'
);

-- Shares stay on their own dedupe key and do not reset views.
select tests.login(tests.id('buyer'));
set role authenticated;
select public.record_listing_share(tests.id('first'));
select public.record_listing_share(tests.id('first'));
select tests.eq(
  (select share_count from public.listing_stats where listing_id = tests.id('first')),
  1::bigint,
  'shares still count once per day'
);
select tests.eq(
  (select view_count from public.listing_stats where listing_id = tests.id('first')),
  3::bigint,
  'a share does not change the view total'
);

reset role;
select tests.finish();
rollback;

-- Concurrent calls need committed rows and separate sessions.
create extension if not exists dblink;

select set_config(
  'tests.race_seller',
  tests.create_user('race-seller@example.com', 'Race seller')::text,
  false
);
select set_config(
  'tests.race_buyer',
  tests.create_user('race-buyer@example.com', 'Race buyer')::text,
  false
);
select set_config(
  'tests.race_listing',
  tests.create_live_listing(
    current_setting('tests.race_seller')::uuid,
    'Race lamp'
  )::text,
  false
);
select set_config(
  'tests.race_conn',
  format(
    'host=%s port=%s dbname=%s user=postgres',
    split_part(current_setting('unix_socket_directories'), ',', 1),
    current_setting('port'),
    current_database()
  ),
  false
);

select dblink_connect('race_a', current_setting('tests.race_conn'));
select dblink_connect('race_b', current_setting('tests.race_conn'));

select *
from dblink(
  'race_a',
  format(
    'select set_config(%L, %L, false)',
    'request.jwt.claim.sub',
    current_setting('tests.race_buyer')
  )
) as t(value text);
select *
from dblink(
  'race_b',
  format(
    'select set_config(%L, %L, false)',
    'request.jwt.claim.sub',
    current_setting('tests.race_buyer')
  )
) as t(value text);
select dblink_exec('race_a', 'set role authenticated');
select dblink_exec('race_b', 'set role authenticated');

select dblink_send_query(
  'race_a',
  format(
    'do $body$ begin perform public.record_listing_view(%L::uuid); end $body$',
    current_setting('tests.race_listing')
  )
);
select dblink_send_query(
  'race_b',
  format(
    'do $body$ begin perform public.record_listing_view(%L::uuid); end $body$',
    current_setting('tests.race_listing')
  )
);
select * from dblink_get_result('race_a') as t(status text);
select * from dblink_get_result('race_b') as t(status text);
select dblink_disconnect('race_a');
select dblink_disconnect('race_b');

begin;
select tests.eq(
  (
    select view_count
    from public.listing_stats
    where listing_id = current_setting('tests.race_listing')::uuid
  ),
  1::bigint,
  'two overlapping view calls increment the total once'
);
select tests.finish();
rollback;

delete from public.listings
where id = current_setting('tests.race_listing')::uuid;
delete from auth.users
where email in ('race-seller@example.com', 'race-buyer@example.com');
