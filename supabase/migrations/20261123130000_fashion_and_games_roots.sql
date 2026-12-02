-- Fashion stays one homepage category. Men, Women, and Kids are groups
-- inside it. Video games stay under Electronics; this file does not
-- create a games root or move gaming listings.
-- Listings keep their category ids. Nothing is deleted.
-- Not deployed.

update public.categories
set name_en = 'Fashion',
    name_ar = 'الأزياء'
where slug = 'fashion-family'
  and (name_en is distinct from 'Fashion' or name_ar is distinct from 'الأزياء');

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'fashion-men', parent.id, 'Men', 'الرجال', 'checkroom', 91
from public.categories as parent
where parent.slug = 'fashion-family'
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'fashion-women', parent.id, 'Women', 'النساء', 'checkroom', 92
from public.categories as parent
where parent.slug = 'fashion-family'
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select 'fashion-children', parent.id, 'Kids', 'الأطفال', 'checkroom', 93
from public.categories as parent
where parent.slug = 'fashion-family'
on conflict (slug) do update
set parent_id = excluded.parent_id,
    name_en = excluded.name_en,
    name_ar = excluded.name_ar;

update public.categories as child
set parent_id = parent.id
from public.categories as parent
where parent.slug = 'fashion-men'
  and child.slug in (
    'fashion-dishdasha',
    'fashion-ghutra',
    'fashion-agal',
    'fashion-gahfiya',
    'fashion-bisht',
    'fashion-shirts',
    'fashion-tshirts',
    'fashion-pants',
    'fashion-jackets',
    'fashion-socks',
    'fashion-hoodies',
    'fashion-pullovers',
    'fashion-sweatshirts',
    'fashion-mens-shoes',
    'fashion-mens-accessories',
    'fashion-personal-care'
  )
  and child.parent_id is distinct from parent.id;

update public.categories as child
set parent_id = parent.id
from public.categories as parent
where parent.slug = 'fashion-women'
  and child.slug in (
    'fashion-womens-clothing',
    'fashion-womens-shoes',
    'fashion-womens-bags',
    'fashion-cosmetics',
    'fashion-womens-accessories'
  )
  and child.parent_id is distinct from parent.id;

update public.categories as child
set parent_id = parent.id
from public.categories as parent
where parent.slug = 'fashion-children'
  and child.slug in (
    'fashion-childrens-clothing',
    'fashion-childrens-shoes',
    'fashion-baby-supplies'
  )
  and child.parent_id is distinct from parent.id;
