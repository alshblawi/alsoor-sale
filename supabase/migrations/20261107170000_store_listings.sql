-- Published store identifiers. No row is inserted: the app must not open a
-- review page until a real numeric Apple App Store ID is stored here.
-- Apply manually after review. This file is not deployed by the app.

create table public.store_listings (
  platform text primary key,
  store_id text not null,
  updated_at timestamptz not null default now(),
  constraint store_listings_platform check (platform = 'ios'),
  constraint store_listings_apple_id check (store_id ~ '^[0-9]{8,12}$')
);

alter table public.store_listings enable row level security;
revoke all on public.store_listings from anon, authenticated;
grant select on public.store_listings to anon, authenticated;
grant insert, update, delete on public.store_listings to authenticated;

create policy "anyone reads store listings"
  on public.store_listings for select
  to anon, authenticated
  using (true);

create policy "admin manages store listings"
  on public.store_listings for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));
