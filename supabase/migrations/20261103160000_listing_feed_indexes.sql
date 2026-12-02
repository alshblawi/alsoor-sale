-- Feed indexes for the client keyset pages.
--
-- Not deployed. Apply only after approval. Existing rows are not changed.
--
-- The home feed orders by ranked_at, id. listings_live_feed_idx starts with
-- country_id, so a feed that does not filter by country cannot walk it in
-- order. Category grids order by created_at, id. The live category index
-- orders by ranked_at instead.

create index if not exists listings_live_ranked_idx
  on public.listings (ranked_at desc, id desc)
  where status = 'active' and ranked_at is not null;

create index if not exists listings_live_category_created_idx
  on public.listings (category_id, created_at desc, id desc)
  where status = 'active';
