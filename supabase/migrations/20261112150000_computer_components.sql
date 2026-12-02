-- Computer components under Electronics. New rows only.
-- Existing category ids, slugs, listings, and attributes stay as they are.
-- Not deployed.

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('electronics-computer-components', 'electronics', 'Computer Components & Accessories', 'مستلزمات الكمبيوتر', 53)
) as v (slug, parent_slug, name_en, name_ar, sort_order)
join public.categories parent
  on parent.slug = v.parent_slug and parent.parent_id is null
on conflict (slug) do nothing;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('electronics-pc-ram', 'electronics-computer-components', 'RAM', 'رام', 54),
  ('electronics-pc-motherboards', 'electronics-computer-components', 'Motherboards', 'ماذربورد', 55),
  ('electronics-pc-headsets', 'electronics-computer-components', 'Headsets & Speakers', 'سماعات', 56),
  ('electronics-pc-storage', 'electronics-computer-components', 'Hard Drives & SSDs', 'هارد ديسك وSSD', 57),
  ('electronics-pc-graphics', 'electronics-computer-components', 'Graphics Cards', 'كروت شاشة', 58),
  ('electronics-pc-flash', 'electronics-computer-components', 'USB Flash Drives', 'ذاكرة فلاش', 59),
  ('electronics-pc-processors', 'electronics-computer-components', 'Processors (CPUs)', 'معالجات', 60),
  ('electronics-pc-power', 'electronics-computer-components', 'Power Supplies', 'مزودات طاقة', 61),
  ('electronics-pc-cases', 'electronics-computer-components', 'PC Cases', 'كيسات كمبيوتر', 62),
  ('electronics-pc-cooling', 'electronics-computer-components', 'Cooling Systems', 'أنظمة تبريد', 63),
  ('electronics-pc-input', 'electronics-computer-components', 'Keyboards & Mice', 'كيبورد وماوس', 64),
  ('electronics-pc-monitors', 'electronics-computer-components', 'Computer Monitors', 'شاشات كمبيوتر', 65),
  ('electronics-pc-cables', 'electronics-computer-components', 'Cables & Adapters', 'كابلات ومحولات', 66),
  ('electronics-pc-network', 'electronics-computer-components', 'Network & Wi-Fi Adapters', 'كروت شبكة وواي فاي', 67),
  ('electronics-pc-other', 'electronics-computer-components', 'Other Computer Components', 'قطع ومستلزمات أخرى', 68)
) as v (slug, parent_slug, name_en, name_ar, sort_order)
join public.categories parent
  on parent.slug = v.parent_slug
on conflict (slug) do nothing;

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
  'electronics-computer-components',
  'electronics-pc-ram',
  'electronics-pc-motherboards',
  'electronics-pc-headsets',
  'electronics-pc-storage',
  'electronics-pc-graphics',
  'electronics-pc-flash',
  'electronics-pc-processors',
  'electronics-pc-power',
  'electronics-pc-cases',
  'electronics-pc-cooling',
  'electronics-pc-input',
  'electronics-pc-monitors',
  'electronics-pc-cables',
  'electronics-pc-network',
  'electronics-pc-other'
)
and not exists (
  select 1 from public.category_attributes existing
  where existing.category_id = category.id and existing.key = field.key
);
