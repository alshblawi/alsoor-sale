-- Paid pins stay server-only. Apple and KNET are both paused: this function
-- refuses every environment and does not publish or pin a listing.
-- The provider column is ready for a later verified KNET payment.
-- Clients cannot insert a purchase or set the pin columns.
-- An administrator pin still has no expiry and is not cleared by expiration.

alter table public.listing_pin_purchases
  add column if not exists provider text not null default 'apple';

alter table public.listing_pin_purchases
  drop constraint if exists listing_pin_purchases_provider_check;

alter table public.listing_pin_purchases
  add constraint listing_pin_purchases_provider_check check (
    (provider = 'apple' and environment in ('Production', 'Sandbox', 'Xcode'))
    or (
      provider = 'knet'
      and environment = 'KNET'
      and product_id = 'knet.pin.' || days::text || 'd'
    )
  );

comment on column public.listing_pin_purchases.provider is
  'apple or knet. A knet row is written only after the gateway payment is verified.';

create or replace function public.apply_pin_purchase(
  p_owner_id uuid,
  p_listing_id uuid,
  p_product_id text,
  p_transaction_id text,
  p_environment text,
  p_days integer
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
  v_existing public.listing_pin_purchases;
  v_expires timestamptz;
  v_provider text;
begin
  if p_owner_id is null or p_listing_id is null or p_transaction_id is null
     or btrim(p_transaction_id) = '' or p_days not in (7, 14, 30) then
    raise exception 'pin_purchase_invalid' using errcode = '23514';
  end if;
  if p_environment not in ('Production', 'Sandbox', 'Xcode', 'KNET') then
    raise exception 'pin_purchase_invalid' using errcode = '23514';
  end if;
  v_provider := case when p_environment = 'KNET' then 'knet' else 'apple' end;
  if v_provider = 'knet'
     and p_product_id is distinct from ('knet.pin.' || p_days::text || 'd') then
    raise exception 'pin_purchase_invalid' using errcode = '23514';
  end if;
  -- Payments stay off. A verified gateway is required before this line goes.
  raise exception 'pin_payments_paused' using errcode = 'P0001';

  select * into v_existing
  from public.listing_pin_purchases
  where transaction_id = p_transaction_id;
  if found then
    if v_existing.listing_id = p_listing_id
       and v_existing.owner_id = p_owner_id
       and v_existing.days = p_days
       and v_existing.environment = p_environment then
      return jsonb_build_object(
        'status', 'already_applied',
        'listing_id', p_listing_id
      );
    end if;
    raise exception 'transaction_already_used' using errcode = '23505';
  end if;

  select * into v_listing
  from public.listings
  where id = p_listing_id
  for update;
  if not found or v_listing.owner_id is distinct from p_owner_id then
    raise exception 'listing_not_found' using errcode = 'P0002';
  end if;
  if v_listing.status not in ('draft', 'active', 'reserved') then
    raise exception 'listing_not_pinnable' using errcode = '23514';
  end if;

  if v_listing.status = 'draft' then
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
    perform private.assert_listing_publishable(
      v_listing.owner_id,
      v_listing.company_id,
      p_listing_id
    );
    update public.listings
    set status = 'active',
        published_at = coalesce(published_at, now()),
        ranked_at = now(),
        expires_at = timestamptz '9999-12-31 00:00:00+00',
        delete_after = null
    where id = p_listing_id
    returning * into v_listing;
  end if;

  perform private.expire_listing_pins();
  select * into v_listing from public.listings where id = p_listing_id;

  perform set_config('alsoor.pin_purchase', 'on', true);
  if v_listing.pinned_at is not null and v_listing.pin_expires_at is null then
    null;
  else
    v_expires := greatest(coalesce(v_listing.pin_expires_at, now()), now())
      + make_interval(days => p_days);
    update public.listings
    set pinned_at = coalesce(pinned_at, now()),
        pin_expires_at = v_expires
    where id = p_listing_id;
  end if;

  insert into public.listing_pin_purchases (
    listing_id, owner_id, product_id, transaction_id, environment, days, provider
  ) values (
    p_listing_id, p_owner_id, p_product_id, p_transaction_id, p_environment, p_days,
    v_provider
  );

  return jsonb_build_object(
    'status', 'applied',
    'listing_id', p_listing_id,
    'days', p_days,
    'provider', v_provider
  );
end
$$;

revoke all on function public.apply_pin_purchase(uuid, uuid, text, text, text, integer)
  from public, anon, authenticated;
grant execute on function public.apply_pin_purchase(uuid, uuid, text, text, text, integer)
  to service_role;
