-- Prepared only. Do not run against production without approval.
-- These statements do not change the normal 7-day listing lifetime.
-- They do not touch listings that lack a demo marker.

-- Kuwait, 25 November 2026, 11:59 PM (UTC+3, no daylight saving).
update public.listings
set expires_at = timestamptz '2026-11-25 23:59:00+03'
where status in ('active', 'reserved', 'draft')
  and (
    title like 'DEMO | %'
    or coalesce(description, '') like '%[ALSOOR-DEMO:%'
  );

-- The add and edit forms no longer collect vehicle model.
-- Publishing a vehicle listing still requires model until this runs,
-- because category_attributes.is_required is true for that key.
-- Fuel type is already optional and needs no change.
update public.category_attributes
set is_required = false
where key = 'model'
  and is_required
  and category_id in (
    select id
    from public.categories
    where slug = 'vehicles'
       or parent_id = (
         select id
         from public.categories
         where slug = 'vehicles' and parent_id is null
       )
  );
