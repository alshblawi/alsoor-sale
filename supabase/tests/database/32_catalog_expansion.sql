-- Expanded catalogs and the two job forms. Local validation only.
begin;

select tests.eq((select count(*)::integer from public.categories where parent_id is null), 15,
  'the expansion keeps the parent categories, including Digital Stores');
select tests.eq((
  select count(*)::integer from public.categories child
  join public.categories parent on parent.id = child.parent_id
  where parent.slug = 'jobs' and child.slug in ('jobs-vacancies', 'jobs-seekers')
), 2, 'jobs has the vacancy and seeker categories');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'fashion-personal-care' and attribute.key = 'size'
), 0, 'personal care has no clothing size');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'fashion-cosmetics' and attribute.key in ('size', 'shoe_size')
), 0, 'cosmetics have no clothing or shoe size');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'animals-equipment'
    and attribute.key in ('species', 'breed', 'vaccination_details', 'pedigree_details')
), 0, 'animal equipment does not use live-animal fields');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'furniture-buying' and attribute.key = 'dimensions'
), 0, 'a furniture buying request does not require dimensions');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'furniture-upholstery' and attribute.key = 'dimensions'
), 0, 'upholstery does not use furniture dimensions');
select tests.ok((
  select count(*) = 3 and bool_and(not attribute.is_required)
  from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'jobs-vacancies'
    and attribute.key in ('job_classification', 'salary_type', 'working_hours')
), 'a vacancy keeps classification, salary type, and working hours optional');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'jobs-seekers'
    and attribute.key in ('company_name', 'application_deadline', 'gender_preference', 'benefits')
), 0, 'a job seeker form has no employer-only fields');

select tests.set_id('noura', tests.create_user('noura-jobs@example.com', 'Noura'));
select tests.set_id('vacancy', (select id from public.categories where slug = 'jobs-vacancies'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));
select tests.set_id('capital', (select id from public.cities where slug = 'capital'));
update public.user_contact_settings
set phone = '+96550000061', show_phone = true, allow_calls = true
where user_id = tests.id('noura');
select tests.login(tests.id('noura'));
set role authenticated;

with ins as (
  insert into public.listings (
    category_id, country_id, city_id, title, description, contact_phone, contact_phone_published,
    attributes)
  values (
    tests.id('vacancy'), tests.id('kw'), tests.id('capital'), 'Accountant', 'Monthly accounts',
    '+96551110061', true,
    '{"job_classification":"accounting","salary_type":"negotiable","working_hours":"8 to 4"}'::jsonb)
  returning id)
select tests.set_id('vacancy_listing', id) from ins;
insert into public.listing_media (listing_id, media_type, storage_path, position, mime_type)
values (tests.id('vacancy_listing'), 'image', tests.id('vacancy_listing')::text || '/cover.jpg', 0, 'image/jpeg');

select tests.lives($$ select public.publish_listing(tests.id('vacancy_listing')) $$,
  'a negotiable vacancy publishes without a salary amount');
select tests.ok((
  select expires_at > now() from public.listings where id = tests.id('vacancy_listing')
), 'a closed application deadline is not required to keep the listing visible');

update public.listings
set attributes = attributes || '{"application_deadline":"2000-01-01"}'::jsonb
where id = tests.id('vacancy_listing');
select tests.eq((select status::text from public.listings where id = tests.id('vacancy_listing')),
  'active', 'passing the deadline does not expire or hide the listing');

select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => tests.id('vacancy'),
  p_attributes => '{"application_status":"closed"}'::jsonb)),
  1, 'closed applications are filtered before the page is returned');
select tests.eq((select count(*)::integer from public.search_listings(
  p_category_id => tests.id('vacancy'),
  p_attributes => '{"application_status":"open"}'::jsonb)),
  0, 'an open filter excludes a passed deadline');

select tests.throws($$
  update public.listings
  set attributes = jsonb_build_object(
    'job_classification', 'accounting',
    'salary_type', 'fixed',
    'working_hours', '8 to 4',
    'salary_min', 100)
  where id = tests.id('vacancy_listing') $$,
  'a fixed salary needs the same minimum and maximum', '23514');

rollback;
