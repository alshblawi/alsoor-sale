-- Private recently viewed listings.
-- Each signed-in person can read and change only their own rows.
-- Guests stay on the device. Listing visibility is checked again when the
-- app loads the public listing, so expired, deleted, suspended, or hidden
-- ads are not shown. This migration is not applied automatically.

create table public.listing_views (
  user_id uuid not null references public.profiles (id) on delete cascade,
  listing_id uuid not null references public.listings (id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create index listing_views_user_recent
  on public.listing_views (user_id, viewed_at desc);

alter table public.listing_views enable row level security;

revoke all on public.listing_views from anon, authenticated;
grant select, insert, update, delete on public.listing_views to authenticated;

create policy "owners read their own listing views"
  on public.listing_views for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "owners insert their own listing views"
  on public.listing_views for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "owners update their own listing views"
  on public.listing_views for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "owners delete their own listing views"
  on public.listing_views for delete
  to authenticated
  using ((select auth.uid()) = user_id);
