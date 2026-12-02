-- Image reordering keeps the partial unique indexes and the original rows.
begin;

select tests.set_id('alice', tests.create_user('media-alice@example.com', 'Media Alice'));
select tests.set_id('bob', tests.create_user('media-bob@example.com', 'Media Bob'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('capital', (select id from public.cities where slug = 'capital'));

select tests.ok(
  exists (
    select 1 from pg_indexes
    where schemaname = 'public'
      and indexname = 'listing_media_image_position_key'
      and indexdef ilike '%unique%'
      and indexdef ilike '%where%media_type%=%image%'
  ),
  'image position uniqueness stays limited to images');
select tests.ok(
  exists (
    select 1 from pg_indexes
    where schemaname = 'public'
      and indexname = 'listing_media_one_video_key'
      and indexdef ilike '%unique%'
      and indexdef ilike '%where%media_type%=%video%'
  ),
  'a listing still has at most one video');
select tests.ok(
  (select condeferrable and not condeferred
   from pg_constraint
   where conname = 'listing_media_type_position_check'),
  'the media type check is deferrable and immediate by default');

select tests.login(tests.id('alice'));
set role authenticated;

with ins as (
  insert into public.listings (category_id, country_id, city_id, title, description)
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'Swap photos', 'Two photos to swap')
  returning id)
select tests.set_id('swap', id) from ins;

select tests.put_object('listing-images', tests.id('swap')::text || '/0.jpg');
select tests.put_object('listing-images', tests.id('swap')::text || '/1.jpg');
select tests.put_object('listing-images', tests.id('swap')::text || '/clip.mp4');
select tests.put_object('listing-videos', tests.id('swap')::text || '/clip.mp4');

with ins as (
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('swap'), 'image', tests.id('swap')::text || '/0.jpg', 0, 'image/jpeg')
  returning id)
select tests.set_id('img0', id) from ins;
with ins as (
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('swap'), 'image', tests.id('swap')::text || '/1.jpg', 1, 'image/jpeg')
  returning id)
select tests.set_id('img1', id) from ins;
with ins as (
  insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
  values (tests.id('swap'), 'video', tests.id('swap')::text || '/clip.mp4', 'video/mp4', 30)
  returning id)
select tests.set_id('clip', id) from ins;

select tests.throws($sql$
  update public.listing_media
  set position = case id
    when tests.id('img0') then 1
    when tests.id('img1') then 0
  end
  where id in (tests.id('img0'), tests.id('img1'))
$sql$, 'swapping two image positions in one update is rejected', '23505',
  '%listing_media_image_position_key%');
select tests.eq((select position::integer from public.listing_media where id = tests.id('img0')), 0,
  'a rejected swap leaves the first image in place');
select tests.eq((select position::integer from public.listing_media where id = tests.id('img1')), 1,
  'a rejected swap leaves the second image in place');

select tests.lives($sql$
  select public.apply_listing_media(
    tests.id('swap'),
    jsonb_build_array(
      jsonb_build_object('id', tests.id('img1')),
      jsonb_build_object('id', tests.id('img0'))
    ),
    '{"action":"keep"}'::jsonb)
$sql$, 'owner can swap two image positions');

select tests.eq((select position::integer from public.listing_media where id = tests.id('img0')), 1,
  'swap moves the first image to position 1');
select tests.eq((select position::integer from public.listing_media where id = tests.id('img1')), 0,
  'swap moves the second image to position 0');
select tests.eq((select storage_path from public.listing_media where id = tests.id('img0')),
  tests.id('swap')::text || '/0.jpg', 'swap keeps the first image file');
select tests.eq((select storage_path from public.listing_media where id = tests.id('img1')),
  tests.id('swap')::text || '/1.jpg', 'swap keeps the second image file');
select tests.eq((select storage_path from public.listing_media where id = tests.id('clip')),
  tests.id('swap')::text || '/clip.mp4', 'swap keeps the video row and file');

select tests.put_object('listing-images', tests.id('swap')::text || '/bad.jpg');
select tests.throws($sql$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('swap'), 'image', tests.id('swap')::text || '/bad.jpg', 10, 'image/jpeg')
$sql$, 'image positions above 9 are still rejected', '23514', '%listing_media_type_position_check%');

-- Three-image cycle: 0,1,2 becomes 2,0,1.
with ins as (
  insert into public.listings (category_id, country_id, city_id, title, description)
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'Cycle photos', 'Three photos to cycle')
  returning id)
select tests.set_id('cycle', id) from ins;
select tests.put_object('listing-images', tests.id('cycle')::text || '/' || g || '.jpg')
from generate_series(0, 2) g;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
select tests.id('cycle'), 'image', tests.id('cycle')::text || '/' || g || '.jpg', g, 'image/jpeg'
from generate_series(0, 2) g;
select tests.set_id('c0', (select id from public.listing_media where listing_id = tests.id('cycle') and position = 0));
select tests.set_id('c1', (select id from public.listing_media where listing_id = tests.id('cycle') and position = 1));
select tests.set_id('c2', (select id from public.listing_media where listing_id = tests.id('cycle') and position = 2));

select tests.lives($sql$
  select public.apply_listing_media(
    tests.id('cycle'),
    jsonb_build_array(
      jsonb_build_object('id', tests.id('c2')),
      jsonb_build_object('id', tests.id('c0')),
      jsonb_build_object('id', tests.id('c1'))
    ),
    '{"action":"keep"}'::jsonb)
$sql$, 'owner can cycle three image positions');
select tests.eq((select position::integer from public.listing_media where id = tests.id('c2')), 0,
  'cycle places the last image first');
select tests.eq((select position::integer from public.listing_media where id = tests.id('c0')), 1,
  'cycle shifts the first image forward');
select tests.eq((select position::integer from public.listing_media where id = tests.id('c1')), 2,
  'cycle shifts the middle image forward');
select tests.eq((select storage_path from public.listing_media where id = tests.id('c0')),
  tests.id('cycle')::text || '/0.jpg', 'cycle keeps the first image file');
select tests.eq((select storage_path from public.listing_media where id = tests.id('c1')),
  tests.id('cycle')::text || '/1.jpg', 'cycle keeps the second image file');
select tests.eq((select storage_path from public.listing_media where id = tests.id('c2')),
  tests.id('cycle')::text || '/2.jpg', 'cycle keeps the third image file');

-- All ten positions are occupied, which is the case with no free slot.
with ins as (
  insert into public.listings (category_id, country_id, city_id, title, description)
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'Reverse photos', 'Ten photos to reverse')
  returning id)
select tests.set_id('full', id) from ins;
select tests.put_object('listing-images', tests.id('full')::text || '/' || g || '.jpg')
from generate_series(0, 9) g;
-- These ten rows stand in for media stored before the five-image limit.
-- New inserts are still rejected once a listing already has five images.
reset role;
alter table public.listing_media disable trigger listing_media_20_validate;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
select tests.id('full'), 'image', tests.id('full')::text || '/' || g || '.jpg', g, 'image/jpeg'
from generate_series(0, 9) g;
alter table public.listing_media enable trigger listing_media_20_validate;
select tests.login(tests.id('alice'));
set role authenticated;

select set_config(
  'tests.full_order',
  (select string_agg(id::text, ',' order by position)
   from public.listing_media
   where listing_id = tests.id('full') and media_type = 'image'),
  true);
select set_config(
  'tests.full_paths',
  (select string_agg(storage_path, ',' order by id::text)
   from public.listing_media
   where listing_id = tests.id('full') and media_type = 'image'),
  true);

select tests.lives($sql$
  select public.apply_listing_media(
    tests.id('full'),
    (select jsonb_agg(jsonb_build_object('id', id) order by position desc)
     from public.listing_media
     where listing_id = tests.id('full') and media_type = 'image'),
    '{"action":"keep"}'::jsonb)
$sql$, 'owner can reverse ten occupied image positions');

select tests.eq(
  (select string_agg(id::text, ',' order by position)
   from public.listing_media
   where listing_id = tests.id('full') and media_type = 'image'),
  (select string_agg(item, ',' order by ordinality desc)
   from unnest(string_to_array(current_setting('tests.full_order'), ',')) with ordinality as t(item, ordinality)),
  'reversing ten images reorders the original rows');
select tests.eq(
  (select string_agg(storage_path, ',' order by id::text)
   from public.listing_media
   where listing_id = tests.id('full') and media_type = 'image'),
  current_setting('tests.full_paths'),
  'reversing ten images keeps every storage path');
select tests.eq(
  (select count(*)::integer from public.listing_media
   where listing_id = tests.id('full') and media_type = 'image'),
  10,
  'reversing ten images does not add or drop a row');

select tests.login(tests.id('bob'));
select tests.throws($sql$
  select public.apply_listing_media(
    tests.id('swap'),
    jsonb_build_array(jsonb_build_object('id', tests.id('img1'))),
    '{"action":"keep"}'::jsonb)
$sql$, 'another seller cannot reorder media', 'PT404', '%listing_not_found%');
reset role;

select tests.eq(
  (select count(*)::integer from private.storage_cleanup_queue
   where object_name in (
     tests.id('swap')::text || '/0.jpg',
     tests.id('swap')::text || '/1.jpg',
     tests.id('swap')::text || '/clip.mp4'
   ) or object_name like tests.id('cycle')::text || '/%'
     or object_name like tests.id('full')::text || '/%'),
  0,
  'reordering does not queue the kept files for deletion');

select tests.finish();
rollback;
