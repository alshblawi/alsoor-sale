-- New uploads stop at 5 images and 30 seconds. Stored media stays.
begin;

select tests.set_id('alice', tests.create_user('limits-alice@example.com', 'Limits Alice'));
select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('capital', (select id from public.cities where slug = 'capital'));

select tests.login(tests.id('alice'));
set role authenticated;

with ins as (
  insert into public.listings (category_id, country_id, city_id, title, description)
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'Limited photos', 'Five photos')
  returning id)
select tests.set_id('limited', id) from ins;

select tests.put_object('listing-images', tests.id('limited')::text || '/' || g || '.jpg')
from generate_series(0, 6) g;
select tests.put_object('listing-videos', tests.id('limited')::text || '/new.mp4');
select tests.put_object('listing-videos', tests.id('limited')::text || '/old.mp4');

select tests.lives($$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  select tests.id('limited'), 'image', tests.id('limited')::text || '/' || g || '.jpg', g, 'image/jpeg'
  from generate_series(0, 4) g
$$, 'five images are accepted');

select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
  values (tests.id('limited'), 'image', tests.id('limited')::text || '/5.jpg', 5, 'image/jpeg')
$$, 'a sixth image is rejected', '23514', 'listing_image_limit_reached');

select tests.eq(
  (select count(*)::integer from public.listing_media
   where listing_id = tests.id('limited') and media_type = 'image'),
  5,
  'rejecting a sixth image leaves the five images in place');

select tests.lives($$
  insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
  values (tests.id('limited'), 'video', tests.id('limited')::text || '/new.mp4', 'video/mp4', 30)
$$, 'a 30 second video is accepted');

with ins as (
  insert into public.listings (category_id, country_id, city_id, title, description)
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'Long clip', 'Existing video')
  returning id)
select tests.set_id('kept', id) from ins;
with ins as (
  insert into public.listings (category_id, country_id, city_id, title, description)
  values (tests.id('misc'), tests.id('kw'), tests.id('capital'), 'Too long', 'Thirty one seconds')
  returning id)
select tests.set_id('fresh', id) from ins;
reset role;
select tests.put_object('listing-videos', tests.id('kept')::text || '/old.mp4');
alter table public.listing_media disable trigger listing_media_video_limit;
insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
values (tests.id('kept'), 'video', tests.id('kept')::text || '/old.mp4', 'video/mp4', 45);
alter table public.listing_media enable trigger listing_media_video_limit;

select tests.lives($$
  update public.listing_media
  set size_bytes = 12
  where listing_id = tests.id('kept') and media_type = 'video'
$$, 'an existing video can change without a new duration');
select tests.throws($$
  update public.listing_media
  set duration_seconds = 31
  where listing_id = tests.id('kept') and media_type = 'video'
$$, 'a stored video cannot be changed past 30 seconds', '23514', 'video_too_long');
select tests.eq(
  (select duration_seconds from public.listing_media
   where listing_id = tests.id('kept') and media_type = 'video'),
  45::numeric,
  'the stored video duration stays at 45 seconds');

select tests.put_object('listing-videos', tests.id('fresh')::text || '/long.mp4');
select tests.login(tests.id('alice'));
set role authenticated;
select tests.throws($$
  insert into public.listing_media (listing_id, media_type, storage_path, mime_type, duration_seconds)
  values (tests.id('fresh'), 'video', tests.id('fresh')::text || '/long.mp4', 'video/mp4', 31)
$$, 'a 31 second video is rejected', '23514', 'video_too_long');
select tests.eq(
  (select count(*)::integer from public.listing_media where listing_id = tests.id('fresh')),
  0,
  'rejecting a 31 second video stores nothing');
select tests.eq(
  (select count(*)::integer from public.listing_media where listing_id = tests.id('kept')),
  1,
  'the stored 45 second video remains');

rollback;
