-- Not applied to production from this change.
-- A listing can be published with no mobile number. A number that is present
-- must still match the GCC format and be marked published. Blank text is
-- stored as NULL before the format check.

create or replace function private.listings_normalize_phone()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.contact_phone is not null and btrim(new.contact_phone) = '' then
    new.contact_phone := null;
    new.contact_phone_published := false;
  end if;
  return new;
end
$$;

drop trigger if exists listings_15_normalize_phone on public.listings;
create trigger listings_15_normalize_phone
  before insert or update on public.listings
  for each row execute function private.listings_normalize_phone();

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
  if v_listing.contact_phone is not null
     and btrim(v_listing.contact_phone) = '' then
    update public.listings
    set contact_phone = null,
        contact_phone_published = false
    where id = p_listing_id
    returning * into v_listing;
  end if;
  if v_listing.contact_phone is not null
     and v_listing.contact_phone_published is not true then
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

revoke all on function public.publish_listing(uuid) from public, anon;
grant execute on function public.publish_listing(uuid) to authenticated;
