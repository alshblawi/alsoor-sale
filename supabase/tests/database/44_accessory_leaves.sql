-- Computer Accessories leaves and the retired Other Phones row.
-- Local validation only. It does not touch a remote database.
begin;

select tests.eq((
  select count(*)::integer from public.categories where slug = 'electronics-phones-other'
), 1, 'other phones keeps its row');
select tests.ok((
  select not is_active from public.categories where slug = 'electronics-phones-other'
), 'other phones is inactive');
select tests.ok((
  select not is_active from public.categories where slug = 'electronics-headphones'
), 'the general headphones row stays inactive');
select tests.eq((
  select count(*)::integer from public.listings listing
  join public.categories category on category.id = listing.category_id
  where category.slug = 'electronics-phones-other'
), 0, 'no listing remains on other phones');

select tests.eq((
  select count(*)::integer
  from public.categories child
  join public.categories parent on parent.id = child.parent_id
  where parent.slug = 'electronics-computer-accessories'
    and child.slug in (
      'electronics-pc-storage', 'electronics-pc-ram', 'electronics-pc-processors',
      'electronics-pc-graphics', 'electronics-pc-motherboards', 'electronics-pc-cooling',
      'electronics-pc-power', 'electronics-pc-cases', 'electronics-pc-headsets',
      'electronics-pc-microphones', 'electronics-pc-keyboards', 'electronics-pc-mice',
      'electronics-monitors', 'electronics-pc-cables', 'electronics-pc-adapters',
      'electronics-pc-webcams', 'electronics-pc-flash', 'electronics-pc-other'
    )
), 18, 'computer accessories has the eighteen leaves');
select tests.ok((
  select array_agg(child.slug order by child.sort_order) = array[
    'electronics-pc-storage', 'electronics-pc-ram', 'electronics-pc-processors',
    'electronics-pc-graphics', 'electronics-pc-motherboards', 'electronics-pc-cooling',
    'electronics-pc-power', 'electronics-pc-cases', 'electronics-pc-headsets',
    'electronics-pc-microphones', 'electronics-pc-keyboards', 'electronics-pc-mice',
    'electronics-monitors', 'electronics-pc-cables', 'electronics-pc-adapters',
    'electronics-pc-webcams', 'electronics-pc-flash', 'electronics-pc-other'
  ]
  from public.categories child
  join public.categories parent on parent.id = child.parent_id
  where parent.slug = 'electronics-computer-accessories'
    and child.slug in (
      'electronics-pc-storage', 'electronics-pc-ram', 'electronics-pc-processors',
      'electronics-pc-graphics', 'electronics-pc-motherboards', 'electronics-pc-cooling',
      'electronics-pc-power', 'electronics-pc-cases', 'electronics-pc-headsets',
      'electronics-pc-microphones', 'electronics-pc-keyboards', 'electronics-pc-mice',
      'electronics-monitors', 'electronics-pc-cables', 'electronics-pc-adapters',
      'electronics-pc-webcams', 'electronics-pc-flash', 'electronics-pc-other'
    )
), 'the accessory leaves stay in catalog order');

select tests.eq((
  select count(*)::integer from public.categories
  where slug in (
    'electronics-pc-microphones', 'electronics-pc-keyboards', 'electronics-pc-mice',
    'electronics-pc-adapters', 'electronics-pc-webcams'
  )
), 5, 'the new accessory rows are not duplicated');
select tests.ok((
  select bool_and(child.parent_id = accessories.id)
  from public.categories child
  join public.categories accessories
    on accessories.slug = 'electronics-computer-accessories'
  where child.slug in (
    'electronics-computer-components', 'electronics-pc-input',
    'electronics-pc-network', 'electronics-pc-monitors'
  )
), 'older computer rows stay under accessories');

select tests.finish();
rollback;
