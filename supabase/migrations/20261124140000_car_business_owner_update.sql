-- Owner profile saves were rejected or matched no row.
-- The update policy compared the new row with a select on the same table,
-- and owners were not granted updated_at, which the timestamp trigger writes.
-- The existing security-definer guard still locks owner, kind, slug, status,
-- and approval. This does not grant owners those privileges and does not
-- change who can read a business.

drop policy if exists "owners update their car business" on public.car_businesses;

create policy "owners update their car business"
  on public.car_businesses for update
  to authenticated
  using (owner_id = (select auth.uid()) or (select private.is_admin()))
  with check (
    (select private.is_admin())
    or owner_id = (select auth.uid())
  );

grant update (updated_at) on public.car_businesses to authenticated;
