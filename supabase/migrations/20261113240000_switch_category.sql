-- Add Nintendo Switch beside PlayStation and align the display names.
-- Existing category ids, slugs, and advertisement rows are not rewritten.
-- Production check: PlayStation is sort 34 and Xbox is sort 35, slug is unique,
-- and sort order has no uniqueness constraint. The insert is skipped if the
-- slug already exists, so a second run does not create a duplicate row.

update public.categories
set name_en = 'PS'
where slug = 'electronics-playstation'
  and name_en is distinct from 'PS';

update public.categories
set name_ar = 'العاب'
where slug = 'electronics-gaming'
  and name_ar is distinct from 'العاب';

update public.categories as child
set sort_order = child.sort_order + 1
from public.categories as parent
where child.parent_id = parent.id
  and parent.slug = 'electronics'
  and child.sort_order >= 35
  and not exists (
    select 1
    from public.categories existing
    where existing.slug = 'electronics-nintendo-switch'
  );

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select
  'electronics-nintendo-switch',
  parent.id,
  'Switch',
  'سويتش',
  parent.icon,
  35
from public.categories parent
where parent.slug = 'electronics'
  and parent.parent_id is null
  and not exists (
    select 1
    from public.categories existing
    where existing.slug = 'electronics-nintendo-switch'
  );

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
  false,
  source_attr.sort_order
from public.categories target
join public.categories source on source.slug = 'electronics-playstation'
join public.category_attributes source_attr
  on source_attr.category_id = source.id
where target.slug = 'electronics-nintendo-switch'
  and not exists (
    select 1
    from public.category_attributes existing
    where existing.category_id = target.id
      and existing.key = source_attr.key
  );
