-- Catalog groups for electronics, contracting, services, camping, and sports.
-- Local validation only. It does not touch a remote database or listing rows.
begin;

select set_config('tests.listings_before', (select count(*)::text from public.listings), true);

select tests.eq((select count(*)::integer from public.categories), 295,
  'later catalogs keep every existing category');
select tests.eq((select count(*)::integer from public.categories where parent_id is null), 15,
  'the catalog keeps the parent categories, including Digital Stores');
select tests.eq((select count(*)::integer from public.category_attributes), 1381,
  'later catalogs add attributes without removing any');
select tests.eq((
  select count(*)::integer from public.categories child
  join public.categories parent on parent.id = child.parent_id
  where parent.slug = 'electronics' and parent.parent_id is null
    and child.slug in (
      'electronics-iphone', 'electronics-samsung', 'electronics-huawei',
      'electronics-xiaomi', 'electronics-phones-other', 'electronics-phone-accessories',
      'electronics-tablets', 'electronics-laptops', 'electronics-desktops',
      'electronics-computer-accessories',
      'electronics-security-cameras', 'electronics-digital-cameras',
      'electronics-professional-cameras', 'electronics-playstation',
      'electronics-nintendo-switch',
      'electronics-xbox', 'electronics-video-games', 'electronics-gaming-accounts',
      'electronics-gaming-cards', 'electronics-appliances', 'electronics-phone-numbers',
      'electronics-headphones', 'electronics-routers', 'electronics-networking',
      'electronics-navigation', 'electronics-printers', 'electronics-smartwatches',
      'electronics-televisions', 'electronics-receivers', 'electronics-wanted',
      'electronics-services', 'electronics-repair', 'electronics-other'
    )
), 33, 'electronics leaves are direct children');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-iphone' and attribute.is_required
), 0, 'phone fields stay optional');
select tests.ok((
  select array_agg(attribute.key order by attribute.key) = array[
    'accessories_included', 'battery_condition', 'color', 'manufacturer',
    'model', 'ram', 'storage', 'warranty'
  ]
  from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-samsung'
), 'a phone brand has storage, memory, color, and battery, without a processor');
select tests.ok(not exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-desktops' and attribute.key = 'screen_size'
), 'desktop computers do not ask for a screen size');
select tests.ok(exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-tablets' and attribute.key = 'screen_size'
), 'tablets keep the laptop screen size');
select tests.ok((
  select count(*) filter (where attribute.key in ('ram', 'storage', 'battery_condition')) = 0
     and count(*) filter (where attribute.key in ('screen_resolution', 'lens_compatibility', 'camera_type')) = 3
  from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-professional-cameras'
), 'professional cameras use resolution, lens, and type');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-gaming-accounts' and attribute.key <> 'platform'
), 0, 'a gaming account asks only for the platform');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug in ('electronics-phone-numbers', 'electronics-wanted')
), 0, 'phone numbers and wanted ads have no hardware fields');
select tests.ok((
  select count(*) filter (where attribute.is_required) = 0
     and count(*) filter (where attribute.key in (
       'service_area', 'pricing_method', 'availability',
       'experience_years', 'materials_supplied'
     )) = 5
  from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'contracting-pest-control'
), 'contracting uses optional service fields');
select tests.ok(not exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug like 'services-%'
    and attribute.key in ('storage', 'ram', 'license', 'verified')
), 'general services do not gain product, license, or verification fields');
select tests.ok(exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'camping-generators' and attribute.key = 'power_rating'
) and not exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'camping-charcoal' and attribute.key = 'power_rating'
), 'power rating stays on generators and off charcoal');
select tests.ok(not exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'sports-bicycles' and attribute.key = 'membership_type'
) and exists (
  select 1 from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'sports-fields' and attribute.key = 'membership_type'
), 'membership stays on venues and off equipment');
select tests.eq((select count(*)::integer from public.listings),
  current_setting('tests.listings_before')::integer,
  'adding catalog groups does not rewrite listings');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'electronics-phones'
    and attribute.key = 'brand' and attribute.is_filterable and not attribute.is_required
), 1, 'the legacy phone category keeps its optional brand filter');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug in (
    'contracting-finishing', 'services-maintenance', 'services-events',
    'camping-grills', 'camping-outdoor', 'camping-gear',
    'sports-fitness', 'sports-teams', 'sports-water'
  )
), 0, 'legacy categories outside the new catalog do not gain fields');
select tests.eq((
  select count(*)::integer from public.category_attributes attribute
  join public.categories category on category.id = attribute.category_id
  where category.slug = 'contracting-pest-control'
), 5, 'a copied contracting category receives only the five service fields');

select tests.finish();
rollback;
