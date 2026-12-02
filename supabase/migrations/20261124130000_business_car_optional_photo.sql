-- A car published from a dealership, agency, or rental office may have
-- no photo. Personal listings still need one image before they go public.
-- This restates that rule so it can be applied on its own. It does not
-- change row-level security, delete listings, or rewrite existing rows.
-- Not executed by the app.

create or replace function private.assert_listing_publishable(
  p_owner_id uuid,
  p_company_id uuid,
  p_listing_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_live integer;
  v_limit integer := private.individual_active_listing_limit();
begin
  if p_company_id is not null then
    if not private.company_can_publish(p_company_id) then
      raise exception 'company_cannot_publish' using errcode = '23514',
        detail = 'The company must be approved and hold an unexpired, verified license.';
    end if;
    return;
  end if;

  if exists (
    select 1 from public.listings
    where id = p_listing_id and car_business_id is not null
  ) then
    return;
  end if;

  if v_limit <= 0 then
    return;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('listing_quota:' || p_owner_id::text, 0));
  select count(*) into v_live
    from public.listings l
    where l.owner_id = p_owner_id
      and l.company_id is null
      and l.car_business_id is null
      and l.status in ('active', 'reserved')
      and l.expires_at > now()
      and l.id <> p_listing_id;
  if v_live >= v_limit then
    raise exception 'active_listing_limit_reached' using errcode = '23514',
      detail = format('Individual accounts can have at most %s active listings.', v_limit);
  end if;
end
$$;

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
  if v_listing.car_business_id is null and not exists (
    select 1 from public.listing_media
    where listing_id = p_listing_id and media_type = 'image'
  ) then
    raise exception 'listing_image_required' using errcode = '23514';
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
