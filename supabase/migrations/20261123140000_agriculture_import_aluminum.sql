-- Adds Agriculture as a homepage category, Car Import & Export under
-- Cars, and the Aluminum display name. Existing garden categories move
-- only when their current name is already garden design or landscaping.
-- contracting-agriculture and gifts-flowers stay where they are.
-- Listings keep their category ids. Nothing is deleted.
-- Not deployed.

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
values ('agriculture', null, 'Agriculture, Nurseries & Gardens', 'الزراعة والمشاتل والحدائق', 'yard', 95)
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select item.slug, parent.id, item.name_en, item.name_ar, 'yard', item.sort_order
from public.categories as parent
cross join (
  values
    ('agriculture-nurseries', 'Nurseries & Plants', 'مشاتل ونباتات', 1),
    ('agriculture-trees', 'Trees & Seedlings', 'أشجار وشتلات', 2),
    ('agriculture-flowers', 'Flowers', 'زهور وورود', 3),
    ('agriculture-seeds', 'Seeds, Soil & Fertilizers', 'بذور وتربة وأسمدة', 4),
    ('agriculture-maintenance', 'Garden Maintenance', 'صيانة الحدائق', 5),
    ('agriculture-irrigation', 'Irrigation Systems', 'أنظمة الري', 6),
    ('agriculture-grass', 'Natural & Artificial Grass', 'عشب طبيعي وصناعي', 7),
    ('agriculture-equipment', 'Agricultural & Gardening Equipment', 'معدات وأدوات زراعية', 8),
    ('agriculture-decor', 'Garden Decorations & Supplies', 'ديكورات ومستلزمات الحدائق', 9),
    ('agriculture-services', 'Agricultural Services', 'خدمات زراعية', 10)
) as item(slug, name_en, name_ar, sort_order)
where parent.slug = 'agriculture'
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

update public.categories as child
set parent_id = parent.id
from public.categories as parent
where parent.slug = 'agriculture'
  and child.slug in ('contracting-garden-design', 'contracting-landscaping')
  and child.parent_id is distinct from parent.id;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'vehicles-import-export', parent.id, 'Car Import & Export', 'استيراد وتصدير', 'local_shipping', 80
from public.categories as parent
where parent.slug = 'vehicles'
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

update public.categories
set name_ar = 'الألمنيوم'
where slug = 'contracting-aluminum'
  and name_ar is distinct from 'الألمنيوم';
