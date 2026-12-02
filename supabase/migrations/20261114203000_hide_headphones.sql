-- Hide the Headphones leaf under Electronics.
--
-- Existing listings, attributes, and media stay on the category row.
-- New inserts and category changes already require categories.is_active,
-- so this listing cannot be chosen again. An update that keeps the same
-- category_id is still allowed.
--
-- Rollback: update public.categories set is_active = true
-- where slug = 'electronics-headphones';
-- Do not run this file from the app.

update public.categories
set is_active = false
where slug = 'electronics-headphones'
  and is_active;
