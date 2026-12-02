-- Real Estate becomes three transaction categories.
--
-- العقارات
--   للبيع: بيت، شقة، أرض، تجاري، شاليه، مزرعة، عمارة، مطلوب للبيع، أخرى
--   للإيجار: بيت، شقة، شاليه، مزرعة، دور، مطلوب للإيجار، عمارة، تجاري، أخرى
--   للبدل: قسائم، مطلوب، أخرى
--
-- The original real-estate row and the five older property categories stay.
-- Their ids are not changed and they are not deleted. Listings, photos,
-- owners, prices, and dates stay on the same rows. Only category_id changes,
-- and only when the stored purpose and property type agree.
--
-- A قسيمة is land only when the text describes a plot. Text that describes
-- a building keeps a stored house, and a قسيمة whose text disagrees with
-- the stored type stays in its current category.
--
-- Not applied. Do not run supabase db push from this change.
--
-- Before applying, review rows this migration will leave in place:
--
-- select l.id, l.title, c.slug
-- from public.listings l
-- join public.categories c on c.id = l.category_id
-- where c.slug = 'real-estate' or c.slug like 'real-estate-%'
--   and public.real_estate_destination_slug(c.slug, l.title, l.description, l.attributes) is null;
--
-- The helper is removed at the end of this file, so run that query from a
-- copy of the function if the review happens before the migration.

create or replace function public.real_estate_destination_slug(
  category_slug text,
  title text,
  description text,
  attributes jsonb
)
returns text
language plpgsql
immutable
as $$
declare
  purpose text;
  raw_type text;
  kind text;
  from_category text;
  body text;
  built boolean;
begin
  purpose := nullif(btrim(attributes->>'listing_purpose'), '');
  if purpose is null or purpose not in ('sale', 'rent', 'exchange') then
    return null;
  end if;

  raw_type := nullif(btrim(attributes->>'property_type'), '');
  kind := case raw_type
    when 'apartment' then 'apartment'
    when 'villa' then 'house'
    when 'house' then 'house'
    when 'land' then 'land'
    when 'office' then 'commercial'
    when 'shop' then 'commercial'
    when 'commercial' then 'commercial'
    when 'warehouse' then 'commercial'
    when 'chalet' then 'chalet'
    when 'building' then 'building'
    when 'floor' then 'floor'
    when 'farm' then 'farm'
    when 'plot' then 'plot'
    when 'residential_plot' then 'plot'
    else null
  end;
  if raw_type is not null and kind is null then
    return null;
  end if;

  from_category := case category_slug
    when 'real-estate-apartments' then 'apartment'
    when 'real-estate-villas' then 'house'
    when 'real-estate-land' then 'land'
    when 'real-estate-offices' then 'commercial'
    when 'real-estate-chalets' then 'chalet'
    else null
  end;
  if kind is not null and from_category is not null and kind is distinct from from_category
     and not (kind = 'plot' and from_category = 'land') then
    return null;
  end if;
  if kind is null then
    kind := from_category;
  end if;

  if coalesce(title, '') ~ '^[[:space:]]*مطلوب'
     or coalesce(title, '') ~* '^[[:space:]]*wanted([^[:alnum:]_]|$)' then
    return case purpose
      when 'sale' then 'real-estate-sale-wanted'
      when 'rent' then 'real-estate-rent-wanted'
      else 'real-estate-exchange-wanted'
    end;
  end if;

  body := coalesce(title, '') || ' ' || coalesce(description, '');
  if kind is null and position('مزرعة' in body) > 0 then
    kind := 'farm';
  end if;
  if purpose = 'exchange' and kind = 'land'
     and (position('قسائم' in body) > 0 or position('قسيمة' in body) > 0) then
    kind := 'plot';
  end if;

  -- Vacant wording wins over a building word inside "غير مبني".
  built := position('فضاء' in body) = 0
    and position('بدون بناء' in body) = 0
    and position('غير مبني' in body) = 0
    and (
      position('بيت' in body) > 0
      or position('فيلا' in body) > 0
      or position('ڤيلا' in body) > 0
      or position('فلة' in body) > 0
      or position('دورين' in body) > 0
      or position('أدوار' in body) > 0
      or position('غرف' in body) > 0
      or position('ديوان' in body) > 0
      or position('بنيان' in body) > 0
      or position('شقة' in body) > 0
      or position('عمارة' in body) > 0
      or position('ملحق' in body) > 0
    );
  if kind in ('land', 'plot') and built then
    return null;
  end if;
  if kind = 'house'
     and (position('قسائم' in body) > 0 or position('قسيمة' in body) > 0)
     and not built then
    return null;
  end if;

  return case
    when purpose = 'sale' and kind = 'house' then 'real-estate-sale-house'
    when purpose = 'sale' and kind = 'apartment' then 'real-estate-sale-apartment'
    when purpose = 'sale' and kind = 'land' then 'real-estate-sale-land'
    when purpose = 'sale' and kind = 'commercial' then 'real-estate-sale-commercial'
    when purpose = 'sale' and kind = 'chalet' then 'real-estate-sale-chalet'
    when purpose = 'sale' and kind = 'farm' then 'real-estate-sale-farm'
    when purpose = 'sale' and kind = 'building' then 'real-estate-sale-building'
    when purpose = 'sale' and kind is null then 'real-estate-sale-other'
    when purpose = 'rent' and kind = 'house' then 'real-estate-rent-house'
    when purpose = 'rent' and kind = 'apartment' then 'real-estate-rent-apartment'
    when purpose = 'rent' and kind = 'chalet' then 'real-estate-rent-chalet'
    when purpose = 'rent' and kind = 'farm' then 'real-estate-rent-farm'
    when purpose = 'rent' and kind = 'floor' then 'real-estate-rent-floor'
    when purpose = 'rent' and kind = 'building' then 'real-estate-rent-building'
    when purpose = 'rent' and kind = 'commercial' then 'real-estate-rent-commercial'
    when purpose = 'rent' and kind is null then 'real-estate-rent-other'
    when purpose = 'exchange' and kind = 'plot' then 'real-estate-exchange-plots'
    when purpose = 'exchange' and kind is null then 'real-estate-exchange-other'
    else null
  end;
end;
$$;

do $$
declare
  parent_id uuid;
  before_count bigint;
  after_count bigint;
  moved_count bigint;
  review_count bigint;
begin
  select id into parent_id from public.categories where slug = 'real-estate';
  if parent_id is null then
    raise exception 'real_estate_category_missing';
  end if;

  select count(*) into before_count from public.listings;

  insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
  select v.slug, owner.id, v.name_en, v.name_ar, owner.icon, v.sort_order
  from (values
    ('real-estate-sale', 'For Sale', 'للبيع', 10),
    ('real-estate-rent', 'For Rent', 'للإيجار', 20),
    ('real-estate-exchange', 'For Exchange', 'للبدل', 30)
  ) as v(slug, name_en, name_ar, sort_order)
  join public.categories owner on owner.slug = 'real-estate'
  on conflict (slug) do update
    set parent_id = excluded.parent_id,
        name_en = excluded.name_en,
        name_ar = excluded.name_ar,
        sort_order = excluded.sort_order;

  insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
  select v.slug, owner.id, v.name_en, v.name_ar, owner.icon, v.sort_order
  from (values
    ('real-estate-sale-house', 'real-estate-sale', 'House', 'بيت', 10),
    ('real-estate-sale-apartment', 'real-estate-sale', 'Apartment', 'شقة', 20),
    ('real-estate-sale-land', 'real-estate-sale', 'Land', 'أرض', 30),
    ('real-estate-sale-commercial', 'real-estate-sale', 'Commercial', 'تجاري', 40),
    ('real-estate-sale-chalet', 'real-estate-sale', 'Chalet', 'شاليه', 50),
    ('real-estate-sale-farm', 'real-estate-sale', 'Farm', 'مزرعة', 60),
    ('real-estate-sale-building', 'real-estate-sale', 'Building', 'عمارة', 70),
    ('real-estate-sale-wanted', 'real-estate-sale', 'Wanted to Buy', 'مطلوب للبيع', 80),
    ('real-estate-sale-other', 'real-estate-sale', 'Other', 'أخرى', 90),
    ('real-estate-rent-house', 'real-estate-rent', 'House', 'بيت', 10),
    ('real-estate-rent-apartment', 'real-estate-rent', 'Apartment', 'شقة', 20),
    ('real-estate-rent-chalet', 'real-estate-rent', 'Chalet', 'شاليه', 30),
    ('real-estate-rent-farm', 'real-estate-rent', 'Farm', 'مزرعة', 40),
    ('real-estate-rent-floor', 'real-estate-rent', 'Floor', 'دور', 50),
    ('real-estate-rent-wanted', 'real-estate-rent', 'Wanted to Rent', 'مطلوب للإيجار', 60),
    ('real-estate-rent-building', 'real-estate-rent', 'Building', 'عمارة', 70),
    ('real-estate-rent-commercial', 'real-estate-rent', 'Commercial', 'تجاري', 80),
    ('real-estate-rent-other', 'real-estate-rent', 'Other', 'أخرى', 90),
    ('real-estate-exchange-plots', 'real-estate-exchange', 'Residential Plots', 'قسائم', 10),
    ('real-estate-exchange-wanted', 'real-estate-exchange', 'Wanted', 'مطلوب', 20),
    ('real-estate-exchange-other', 'real-estate-exchange', 'Other', 'أخرى', 30)
  ) as v(slug, parent_slug, name_en, name_ar, sort_order)
  join public.categories owner on owner.slug = v.parent_slug
  on conflict (slug) do update
    set parent_id = excluded.parent_id,
        name_en = excluded.name_en,
        name_ar = excluded.name_ar,
        sort_order = excluded.sort_order;

  insert into public.category_attributes (
    category_id, key, label_en, label_ar, data_type, options, unit,
    min_value, max_value, is_required, is_filterable, sort_order
  )
  select child.id, source.key, source.label_en, source.label_ar, source.data_type,
         source.options, source.unit, source.min_value, source.max_value,
         case when source.key = 'property_type' then false else source.is_required end,
         source.is_filterable, source.sort_order
  from public.category_attributes source
  join public.categories parent on parent.id = source.category_id and parent.slug = 'real-estate'
  join public.categories child on child.slug in (
    'real-estate-sale-house', 'real-estate-sale-apartment', 'real-estate-sale-land',
    'real-estate-sale-commercial', 'real-estate-sale-chalet', 'real-estate-sale-farm',
    'real-estate-sale-building', 'real-estate-sale-wanted', 'real-estate-sale-other',
    'real-estate-rent-house', 'real-estate-rent-apartment', 'real-estate-rent-chalet',
    'real-estate-rent-farm', 'real-estate-rent-floor', 'real-estate-rent-wanted',
    'real-estate-rent-building', 'real-estate-rent-commercial', 'real-estate-rent-other',
    'real-estate-exchange-plots', 'real-estate-exchange-wanted', 'real-estate-exchange-other'
  )
  where source.is_active
  on conflict (category_id, key) do nothing;

  update public.category_attributes attribute
  set options = attribute.options || coalesce((
    select jsonb_agg(extra.option)
    from (
      values
        ('commercial', '{"value":"commercial","label_en":"Commercial Property","label_ar":"عقار تجاري"}'::jsonb),
        ('warehouse', '{"value":"warehouse","label_en":"Warehouse","label_ar":"مستودع"}'::jsonb),
        ('floor', '{"value":"floor","label_en":"Floor","label_ar":"دور"}'::jsonb),
        ('farm', '{"value":"farm","label_en":"Farm","label_ar":"مزرعة"}'::jsonb),
        ('plot', '{"value":"plot","label_en":"Residential plot","label_ar":"قسائم"}'::jsonb),
        ('residential_plot', '{"value":"residential_plot","label_en":"Residential plot","label_ar":"قسائم"}'::jsonb)
    ) as extra(value, option)
    where not exists (
      select 1 from jsonb_array_elements(attribute.options) current_option
      where current_option->>'value' = extra.value
    )
  ), '[]'::jsonb)
  where attribute.key = 'property_type'
    and attribute.category_id in (
      select id from public.categories
      where slug like 'real-estate-sale-%'
         or slug like 'real-estate-rent-%'
         or slug like 'real-estate-exchange-%'
    );

  alter table public.listings disable trigger listings_40_updated_at;

  with classified as (
    select listing.id, destination.id as destination_id
    from public.listings listing
    join public.categories current_category on current_category.id = listing.category_id
    join public.categories destination
      on destination.slug = public.real_estate_destination_slug(
        current_category.slug,
        listing.title,
        listing.description,
        listing.attributes
      )
    where (current_category.slug = 'real-estate' or current_category.slug like 'real-estate-%')
      and destination.id is distinct from listing.category_id
      and destination.is_active
      and jsonb_typeof(listing.attributes) = 'object'
      and not exists (
        select 1
        from jsonb_each(listing.attributes) entry
        left join public.category_attributes definition
          on definition.category_id = destination.id
         and definition.key = entry.key
         and definition.is_active
        where definition.id is null
           or (
             definition.data_type = 'select'
             and jsonb_typeof(entry.value) = 'string'
             and not exists (
               select 1 from jsonb_array_elements(definition.options) option
               where option->>'value' = entry.value #>> '{}'
             )
           )
           or (
             definition.is_required
             and listing.status <> 'draft'
             and jsonb_typeof(entry.value) = 'null'
           )
      )
      and not exists (
        select 1
        from public.category_attributes definition
        where definition.category_id = destination.id
          and definition.is_active
          and definition.is_required
          and listing.status <> 'draft'
          and coalesce(jsonb_typeof(listing.attributes -> definition.key), 'null') = 'null'
      )
  ),
  updated as (
    update public.listings listing
    set category_id = classified.destination_id
    from classified
    where listing.id = classified.id
    returning listing.id
  )
  select count(*) into moved_count from updated;

  alter table public.listings enable trigger listings_40_updated_at;

  select count(*) into after_count from public.listings;
  if before_count <> after_count then
    raise exception 'real_estate_listing_count_changed';
  end if;
  if exists (
    select 1 from public.listings listing
    left join public.categories category on category.id = listing.category_id
    where category.id is null
  ) then
    raise exception 'real_estate_listing_category_missing';
  end if;

  if (
    select count(*)
    from public.categories child
    join public.categories parent on parent.id = child.parent_id
    where parent.slug = 'real-estate'
      and child.slug in ('real-estate-sale', 'real-estate-rent', 'real-estate-exchange')
      and child.is_active
  ) <> 3 then
    raise exception 'real_estate_transaction_count';
  end if;
  if (
    select count(*)
    from public.categories child
    join public.categories parent on parent.id = child.parent_id
    where parent.slug = 'real-estate-sale' and child.is_active
  ) <> 9 then
    raise exception 'real_estate_sale_count';
  end if;
  if (
    select count(*)
    from public.categories child
    join public.categories parent on parent.id = child.parent_id
    where parent.slug = 'real-estate-rent' and child.is_active
  ) <> 9 then
    raise exception 'real_estate_rent_count';
  end if;
  if (
    select count(*)
    from public.categories child
    join public.categories parent on parent.id = child.parent_id
    where parent.slug = 'real-estate-exchange' and child.is_active
  ) <> 3 then
    raise exception 'real_estate_exchange_count';
  end if;

  select count(*) into review_count
  from public.listings listing
  join public.categories category on category.id = listing.category_id
  where (category.slug = 'real-estate' or category.slug like 'real-estate-%')
    and category.slug not in (
      'real-estate-sale-house', 'real-estate-sale-apartment', 'real-estate-sale-land',
      'real-estate-sale-commercial', 'real-estate-sale-chalet', 'real-estate-sale-farm',
      'real-estate-sale-building', 'real-estate-sale-wanted', 'real-estate-sale-other',
      'real-estate-rent-house', 'real-estate-rent-apartment', 'real-estate-rent-chalet',
      'real-estate-rent-farm', 'real-estate-rent-floor', 'real-estate-rent-wanted',
      'real-estate-rent-building', 'real-estate-rent-commercial', 'real-estate-rent-other',
      'real-estate-exchange-plots', 'real-estate-exchange-wanted', 'real-estate-exchange-other'
    )
    and public.real_estate_destination_slug(
      category.slug, listing.title, listing.description, listing.attributes
    ) is null;

  raise notice 'real_estate_listings_moved=%', moved_count;
  raise notice 'real_estate_listings_left_for_review=%', review_count;
  raise notice 'real_estate_listing_count=%', after_count;
end;
$$;

revoke all on function public.real_estate_destination_slug(text, text, text, jsonb) from public;
drop function public.real_estate_destination_slug(text, text, text, jsonb);
