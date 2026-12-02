-- Remove Other Phones and flatten Computer Accessories.
--
-- Listings on electronics-phones-other move to electronics-phones.
-- Listing ids, photos, owners, prices, and attributes stay. The old row
-- stays in the table and becomes inactive, so nothing is deleted.
-- The removed general headphones row is left untouched.
-- Older computer rows stay in place so their listings remain discoverable
-- under Computer Accessories. They are not shown as tiles.
-- Not deployed.

update public.listings as listing
set category_id = phones.id
from public.categories as other_phones,
     public.categories as phones
where listing.category_id = other_phones.id
  and other_phones.slug = 'electronics-phones-other'
  and phones.slug = 'electronics-phones';

update public.buyer_requests as request
set category_id = case
      when request.category_id = other_phones.id then phones.id
      else request.category_id
    end,
    subcategory_id = case
      when request.subcategory_id = other_phones.id
        and request.category_id is distinct from other_phones.id
        and request.category_id is distinct from phones.id
      then phones.id
      when request.subcategory_id = other_phones.id
      then null
      else request.subcategory_id
    end
from public.categories as other_phones,
     public.categories as phones
where other_phones.slug = 'electronics-phones-other'
  and phones.slug = 'electronics-phones'
  and (
    request.category_id = other_phones.id
    or request.subcategory_id = other_phones.id
  );

update public.categories
set is_active = false
where slug = 'electronics-phones-other'
  and is_active;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('electronics-pc-microphones', 'Microphones', 'مايكروفونات', 89),
  ('electronics-pc-keyboards', 'Keyboards', 'كيبوردات', 90),
  ('electronics-pc-mice', 'Mice', 'ماوسات', 91),
  ('electronics-pc-adapters', 'Adapters & Hubs', 'محولات ووصلات', 94),
  ('electronics-pc-webcams', 'Webcams', 'كاميرات ويب', 95)
) as v (slug, name_en, name_ar, sort_order)
join public.categories parent
  on parent.slug = 'electronics-computer-accessories'
on conflict (slug) do nothing;

update public.categories as category
set
  name_en = v.name_en,
  name_ar = v.name_ar,
  parent_id = accessories.id,
  sort_order = v.sort_order
from (values
  ('electronics-pc-storage', 'Storage Drives', 'هاردسكات', 80),
  ('electronics-pc-ram', 'RAM', 'رامات', 81),
  ('electronics-pc-processors', 'Processors', 'معالجات', 82),
  ('electronics-pc-graphics', 'Graphics Cards', 'كروت شاشة', 83),
  ('electronics-pc-motherboards', 'Motherboards', 'لوحات أم', 84),
  ('electronics-pc-cooling', 'PC Cooling', 'تبريد الكمبيوتر', 85),
  ('electronics-pc-power', 'Power Supplies', 'مزودات الطاقة', 86),
  ('electronics-pc-cases', 'PC Cases', 'كيسات الكمبيوتر', 87),
  ('electronics-pc-headsets', 'Headphones & Headsets', 'سماعات', 88),
  ('electronics-pc-microphones', 'Microphones', 'مايكروفونات', 89),
  ('electronics-pc-keyboards', 'Keyboards', 'كيبوردات', 90),
  ('electronics-pc-mice', 'Mice', 'ماوسات', 91),
  ('electronics-monitors', 'Monitors', 'شاشات', 92),
  ('electronics-pc-cables', 'Cables', 'وايرات وكيبلات', 93),
  ('electronics-pc-adapters', 'Adapters & Hubs', 'محولات ووصلات', 94),
  ('electronics-pc-webcams', 'Webcams', 'كاميرات ويب', 95),
  ('electronics-pc-flash', 'USB Flash Drives', 'فلاشات USB', 96),
  ('electronics-pc-other', 'Other', 'أخرى', 97)
) as v (slug, name_en, name_ar, sort_order)
join public.categories as accessories
  on accessories.slug = 'electronics-computer-accessories'
where category.slug = v.slug;

update public.categories as category
set parent_id = accessories.id
from public.categories as accessories
where accessories.slug = 'electronics-computer-accessories'
  and category.slug in (
    'electronics-computer-components',
    'electronics-pc-input',
    'electronics-pc-network',
    'electronics-pc-monitors'
  )
  and category.parent_id is distinct from accessories.id;

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options,
  is_required, is_filterable, sort_order
)
select category.id, field.key, field.label_en, field.label_ar,
       field.data_type::public.attribute_data_type, field.options::jsonb,
       false, false, field.sort_order
from public.categories category
join (values
  ('manufacturer', 'Manufacturer', 'الشركة المصنعة', 'text', '[]', 1),
  ('model', 'Model', 'الطراز', 'text', '[]', 2),
  ('warranty', 'Warranty', 'الضمان', 'select', '[{"value":"none","label_en":"No warranty","label_ar":"بدون ضمان"},{"value":"remaining","label_en":"Warranty remaining","label_ar":"الضمان ساري"},{"value":"expired","label_en":"Warranty expired","label_ar":"الضمان منتهٍ"}]', 3)
) as field (key, label_en, label_ar, data_type, options, sort_order) on true
where category.slug in (
  'electronics-pc-microphones',
  'electronics-pc-keyboards',
  'electronics-pc-mice',
  'electronics-pc-adapters',
  'electronics-pc-webcams'
)
and not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = category.id and existing.key = field.key
);
