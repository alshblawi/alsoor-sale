-- Rename the generic phones leaf to Other.
--
-- The slug and row id stay on electronics-phones, so existing listings,
-- attributes, and stored images keep this category. No new category is
-- inserted. The other six phone leaves are left unchanged.
--
-- Rollback: update public.categories
-- set name_en = 'Phones', name_ar = 'هواتف'
-- where slug = 'electronics-phones';
-- Do not run this file from the app.

update public.categories
set name_en = 'Other',
    name_ar = 'أخرى'
where slug = 'electronics-phones'
  and (
    name_en is distinct from 'Other'
    or name_ar is distinct from 'أخرى'
  );
