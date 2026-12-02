-- Dedicated Computers category, and Monitors under Computer Accessories.
--
-- electronics-computers stays Other. electronics-desktops stays Handheld
-- Gaming Consoles. electronics-pc-monitors stays a component row.
-- No category or listing row is deleted. Listing attribute payloads stay.
-- Not deployed.

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'electronics-pcs', parent.id, 'Computers', 'أجهزة الكمبيوتر', parent.icon, 26
from public.categories parent
where parent.slug = 'electronics' and parent.parent_id is null
on conflict (slug) do nothing;

update public.listings as listing
set category_id = computers.id
from public.categories as desktops,
     public.categories as computers
where listing.category_id = desktops.id
  and desktops.slug = 'electronics-desktops'
  and computers.slug = 'electronics-pcs';

update public.buyer_requests as request
set category_id = case
      when request.category_id = desktops.id then computers.id
      else request.category_id
    end,
    subcategory_id = case
      when request.subcategory_id = desktops.id
        and request.category_id is distinct from desktops.id
        and request.category_id is distinct from computers.id
      then computers.id
      when request.subcategory_id = desktops.id
      then null
      else request.subcategory_id
    end
from public.categories as desktops,
     public.categories as computers
where desktops.slug = 'electronics-desktops'
  and computers.slug = 'electronics-pcs'
  and (
    request.category_id = desktops.id
    or request.subcategory_id = desktops.id
  );

update public.categories as accessories
set name_ar = 'مستلزمات الكمبيوتر'
where accessories.slug = 'electronics-computer-accessories'
  and accessories.name_ar is distinct from 'مستلزمات الكمبيوتر';

update public.categories as components
set name_ar = 'قطع الكمبيوتر'
where components.slug = 'electronics-computer-components'
  and components.name_ar is distinct from 'قطع الكمبيوتر';

update public.categories as monitors
set parent_id = accessories.id
from public.categories as accessories
where monitors.slug = 'electronics-monitors'
  and accessories.slug = 'electronics-computer-accessories'
  and monitors.parent_id is distinct from accessories.id;

update public.categories as components
set parent_id = accessories.id
from public.categories as accessories
where components.slug = 'electronics-computer-components'
  and accessories.slug = 'electronics-computer-accessories'
  and components.parent_id is distinct from accessories.id;

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  min_value, max_value, is_required, is_filterable, sort_order
)
select
  target.id,
  source_attr.key,
  source_attr.label_en,
  source_attr.label_ar,
  source_attr.data_type,
  source_attr.options,
  source_attr.min_value,
  source_attr.max_value,
  false,
  source_attr.is_filterable,
  source_attr.sort_order
from public.categories target
join public.categories source on source.slug = 'electronics-laptops'
join public.category_attributes source_attr
  on source_attr.category_id = source.id
where target.slug = 'electronics-pcs'
  and source_attr.key in ('manufacturer', 'model', 'processor', 'ram', 'storage')
  and not exists (
    select 1
    from public.category_attributes existing
    where existing.category_id = target.id
      and existing.key = source_attr.key
  );
