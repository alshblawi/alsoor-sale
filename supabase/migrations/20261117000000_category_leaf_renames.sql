-- Rename generic electronics leaves and retitle desktop computers.
--
-- Existing slugs and category ids stay in place. electronics-pcs is the one
-- new row, created before any listing is moved onto it.
--
-- Existing desktop-computer listings are moved to the dedicated Computers
-- category (electronics-pcs) before electronics-desktops is renamed to
-- Handheld Gaming Consoles. The category is created here so the move does
-- not depend on the later file. 20261117130000 repeats the insert and the
-- move, so applying either file alone cannot leave those listings labeled
-- as handheld consoles.
-- They stay discoverable with the computers group and are not presented
-- as handheld consoles or as Other.
-- Listing rows, prices, and attribute payloads are not deleted.
--
-- Rollback is at the bottom of this file. Do not run this file from the app.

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
        or request.subcategory_id = computers.id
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

update public.categories
set name_en = 'Other',
    name_ar = 'أخرى'
where slug in (
    'electronics-computers',
    'electronics-cameras',
    'electronics-gaming'
  )
  and (
    name_en is distinct from 'Other'
    or name_ar is distinct from 'أخرى'
  );

update public.categories
set name_en = 'Handheld Gaming Consoles',
    name_ar = 'أجهزة الألعاب المحمولة'
where slug = 'electronics-desktops'
  and (
    name_en is distinct from 'Handheld Gaming Consoles'
    or name_ar is distinct from 'أجهزة الألعاب المحمولة'
  );

-- Keep the old desktop attribute rows. New handheld listings use the same
-- filters as the other console categories.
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
join public.categories source on source.slug = 'electronics-playstation'
join public.category_attributes source_attr
  on source_attr.category_id = source.id
where target.slug = 'electronics-desktops'
  and source_attr.key in ('platform', 'edition', 'storage')
  and not exists (
    select 1
    from public.category_attributes existing
    where existing.category_id = target.id
      and existing.key = source_attr.key
  );

-- Rollback:
-- update public.categories set name_en = 'Computers', name_ar = 'أجهزة كمبيوتر'
-- where slug = 'electronics-computers';
-- update public.categories set name_en = 'Cameras', name_ar = 'كاميرات'
-- where slug = 'electronics-cameras';
-- update public.categories set name_en = 'Gaming', name_ar = 'العاب'
-- where slug = 'electronics-gaming';
-- update public.categories
-- set name_en = 'Desktop Computers', name_ar = 'أجهزة مكتبية'
-- where slug = 'electronics-desktops';
-- Listing category ids are not restored automatically.
