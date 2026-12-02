-- Additional vehicle groups. Existing category rows, listings, numbers, and
-- view counters are not updated. New rows are inserted only when the slug is
-- absent. Car-sale groups copy the existing cars attribute rules. Boats and
-- spare parts keep their current definitions, with brand, model, and year
-- made optional. Motorcycles and trucks keep those three fields required.
-- Not deployed.
--
-- Rollback, only before a listing uses one of the new slugs: delete the
-- attribute rows copied onto the four new car-sale groups, then delete the
-- new category rows. A listing or a deeper child blocks that delete. Restore
-- is_required = true for make, model, and year on vehicles-boats and
-- vehicles-parts. Do not delete the original vehicle rows.

do $$
begin
  if (
    select count(*) from public.categories
    where slug = 'vehicles' and parent_id is null
  ) <> 1 then
    raise exception 'vehicle_parent_missing' using errcode = '23514';
  end if;
  if (
    select count(*) from public.category_attributes attribute
    join public.categories category on category.id = attribute.category_id
    where category.slug = 'vehicles-cars'
      and attribute.key in ('make', 'model', 'year')
      and attribute.is_required
      and attribute.is_active
  ) <> 3 then
    raise exception 'vehicle_car_attributes_missing' using errcode = '23514';
  end if;
end
$$;

insert into public.categories (slug, parent_id, name_en, name_ar, icon, sort_order)
select v.slug, parent.id, v.name_en, v.name_ar, parent.icon, v.sort_order
from (values
  ('vehicles-new-cars', 'New Cars', 'سيارات جديدة', 6),
  ('vehicles-used-cars', 'Used Cars', 'سيارات مستعملة', 7),
  ('vehicles-classic-cars', 'Classic Cars', 'سيارات كلاسيكية', 8),
  ('vehicles-scrap-cars', 'Scrap Cars', 'سيارات سكراب', 9),
  ('vehicles-wanted-cars', 'Wanted Cars', 'سيارات مطلوبة', 10),
  ('vehicles-jet-skis', 'Jet Skis', 'جت سكي', 11),
  ('vehicles-heavy-equipment', 'Heavy Equipment', 'معدات ثقيلة', 12),
  ('vehicles-food-trucks', 'Food Trucks', 'عربات الطعام', 13),
  ('vehicles-accessories', 'Accessories', 'إكسسوارات', 14),
  ('vehicles-equipment', 'Vehicle Equipment', 'معدات المركبات', 15),
  ('vehicles-rentals', 'Vehicle Rentals', 'تأجير مركبات', 16),
  ('vehicles-engine-services', 'Engine Services', 'خدمات المحركات', 17),
  ('vehicles-mechanical-repairs', 'Mechanical Repairs', 'إصلاح ميكانيكي', 18),
  ('vehicles-electrical-repairs', 'Electrical Repairs', 'إصلاح كهربائي', 19),
  ('vehicles-remote-programming', 'Remote Programming', 'برمجة ريموت', 20),
  ('vehicles-detailing', 'Washing and Detailing', 'غسيل وتلميع', 21),
  ('vehicles-tinting', 'Window Tinting', 'تظليل', 22),
  ('vehicles-paint-protection', 'Paint Protection', 'حماية الطلاء', 23),
  ('vehicles-towing', 'Towing', 'سطحة', 24),
  ('vehicles-insurance', 'Vehicle Insurance', 'تأمين مركبات', 25),
  ('vehicles-shipping', 'International Vehicle Shipping', 'شحن دولي للمركبات', 26),
  ('vehicles-driving-schools', 'Driving Schools', 'مدارس تعليم القيادة', 27),
  ('vehicles-boat-services', 'Boat Services', 'خدمات القوارب', 28),
  ('vehicles-services-other', 'Other Vehicle Services', 'خدمات مركبات أخرى', 29)
) as v (slug, name_en, name_ar, sort_order)
join public.categories parent
  on parent.slug = 'vehicles' and parent.parent_id is null
on conflict (slug) do nothing;

insert into public.category_attributes (
  category_id, key, label_en, label_ar, data_type, options, unit,
  min_value, max_value, is_required, is_filterable, sort_order, is_active
)
select child.id, attribute.key, attribute.label_en, attribute.label_ar,
       attribute.data_type, attribute.options, attribute.unit,
       attribute.min_value, attribute.max_value, attribute.is_required,
       attribute.is_filterable, attribute.sort_order, attribute.is_active
from public.categories child
join public.categories source on source.slug = 'vehicles-cars'
join public.category_attributes attribute on attribute.category_id = source.id
where child.slug in (
  'vehicles-new-cars',
  'vehicles-used-cars',
  'vehicles-classic-cars',
  'vehicles-scrap-cars'
)
on conflict (category_id, key) do nothing;

update public.category_attributes attribute
set is_required = false
from public.categories category
join public.categories parent on parent.id = category.parent_id
where attribute.category_id = category.id
  and parent.slug = 'vehicles'
  and parent.parent_id is null
  and category.slug in ('vehicles-boats', 'vehicles-parts')
  and attribute.key in ('make', 'model', 'year')
  and attribute.is_required;
