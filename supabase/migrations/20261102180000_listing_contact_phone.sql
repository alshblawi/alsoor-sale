-- Listing contact number the seller agrees to publish.
--
-- The number lives on the listing, not in user_contact_settings, so a
-- published ad does not reveal the private profile phone, WhatsApp, or
-- email. It is written only with the seller's consent. publish_listing
-- rejects a new publish that is missing the number or that consent.
-- Already-active rows are left unchanged.
--
-- The column is readable with the listing because search_listings returns
-- setof listings. The app omits it from feed queries and shows it only when
-- contact_phone_published is true. Apply this file in the Supabase SQL
-- editor. Do not treat this repository as having deployed it.

alter table public.listings
  add column contact_phone text,
  add column contact_phone_published boolean not null default false;

alter table public.listings
  add constraint listings_contact_phone_format
  check (
    contact_phone is null
    or contact_phone ~ '^\+(965[0-9]{8}|966[0-9]{9}|971[0-9]{9}|974[0-9]{8}|973[0-9]{8}|968[0-9]{8})$'
  );

alter table public.listings
  add constraint listings_contact_phone_consent
  check (contact_phone_published = false or contact_phone is not null);

grant insert (contact_phone, contact_phone_published) on public.listings to authenticated;
grant update (contact_phone, contact_phone_published) on public.listings to authenticated;

create or replace function public.publish_listing(p_listing_id uuid)
returns public.listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings := private.lock_managed_listing(p_listing_id, 'create_listings');
begin
  if v_listing.status <> 'draft' then
    raise exception 'listing_not_draft' using errcode = '23514';
  end if;
  if v_listing.contact_phone is null or v_listing.contact_phone_published is not true then
    raise exception 'listing_contact_required' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('listing_publish', 30, interval '1 hour');
  update public.listings
  set status = 'active',
      published_at = now(),
      ranked_at = now(),
      expires_at = now() + private.listing_duration()
  where id = p_listing_id
  returning * into v_listing;
  return v_listing;
end
$$;
