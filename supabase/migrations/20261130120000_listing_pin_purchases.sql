-- Purchased pins last for the paid number of days and then leave the
-- homepage pinned section. The listing itself stays published.
-- An administrator pin has no expiry and is not removed by this job.
-- Clients cannot set either pin column.
-- Apple and KNET payments are paused: apply_pin_purchase refuses every
-- environment and does not publish or pin a listing.

alter table public.listings
  add column if not exists pin_expires_at timestamptz;

comment on column public.listings.pin_expires_at is
  'End of a purchased pin. Null while an administrator pin is in force.';

revoke update (pin_expires_at) on public.listings from public, anon, authenticated;

create table if not exists public.listing_pin_purchases (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  owner_id uuid not null,
  product_id text not null,
  transaction_id text not null,
  environment text not null,
  days integer not null check (days in (7, 14, 30)),
  created_at timestamptz not null default now(),
  constraint listing_pin_purchases_transaction_key unique (transaction_id)
);

alter table public.listing_pin_purchases enable row level security;

drop policy if exists listing_pin_purchases_owner_read on public.listing_pin_purchases;
create policy listing_pin_purchases_owner_read
  on public.listing_pin_purchases
  for select
  to authenticated
  using (owner_id = (select auth.uid()));

revoke all on public.listing_pin_purchases from public, anon, authenticated;
grant select on public.listing_pin_purchases to authenticated;

create or replace function private.expire_listing_pins()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  -- The pin trigger ignores other roles. This flag lets only a nulling
  -- update through, and it is turned off before the function returns.
  perform set_config('alsoor.pin_expire', 'on', true);
  update public.listings
  set pinned_at = null,
      pin_expires_at = null
  where pin_expires_at is not null
    and pin_expires_at <= now();
  get diagnostics v_count = row_count;
  perform set_config('alsoor.pin_expire', 'off', true);
  return v_count;
exception
  when others then
    perform set_config('alsoor.pin_expire', 'off', true);
    raise;
end
$$;

revoke all on function private.expire_listing_pins() from public, anon, authenticated;

create or replace function public.expire_listing_pins()
returns integer
language sql
security definer
set search_path = ''
as $$
  select private.expire_listing_pins()
$$;

revoke all on function public.expire_listing_pins() from public;
grant execute on function public.expire_listing_pins() to anon, authenticated, service_role;

create or replace function private.listings_pin_and_lifetime()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user not in ('anon', 'authenticated')
     and current_setting('alsoor.pin_expire', true) = 'on'
     and new.pinned_at is null
     and new.pin_expires_at is null then
    null;
  elsif current_user not in ('anon', 'authenticated')
     and current_setting('alsoor.pin_purchase', true) = 'on' then
    null;
  elsif private.is_admin() and current_user not in ('anon', 'authenticated') then
    null;
  elsif tg_op = 'UPDATE' then
    new.pinned_at := old.pinned_at;
    new.pin_expires_at := old.pin_expires_at;
  else
    new.pinned_at := null;
    new.pin_expires_at := null;
  end if;

  if tg_op = 'UPDATE' and old.published_at is not null then
    new.published_at := old.published_at;
  elsif current_user in ('anon', 'authenticated') then
    if tg_op = 'UPDATE' then
      new.published_at := old.published_at;
    else
      new.published_at := null;
    end if;
  end if;

  new.delete_after := null;
  return new;
end
$$;

create or replace function public.admin_set_listing_pin(
  p_listing_id uuid,
  p_pinned boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  perform private.expire_listing_pins();
  update public.listings
  set pinned_at = case when p_pinned then now() else null end,
      pin_expires_at = null
  where id = p_listing_id;
  if not found then
    raise exception 'listing_not_found' using errcode = 'P0002';
  end if;
end
$$;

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
begin
  if p_owner_id is null or p_listing_id is null or p_transaction_id is null
     or btrim(p_transaction_id) = '' or p_days not in (7, 14, 30) then
    raise exception 'pin_purchase_invalid' using errcode = '23514';
  end if;
  if p_environment not in ('Production', 'Sandbox', 'Xcode') then
    raise exception 'pin_purchase_invalid' using errcode = '23514';
  end if;
  -- Payments stay off until a later migration removes this refusal.
  raise exception 'pin_payments_paused' using errcode = 'P0001';

  select * into v_existing
  from public.listing_pin_purchases
  where transaction_id = p_transaction_id;
  if found then
    if v_existing.listing_id = p_listing_id
       and v_existing.owner_id = p_owner_id
       and v_existing.days = p_days then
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
    listing_id, owner_id, product_id, transaction_id, environment, days
  ) values (
    p_listing_id, p_owner_id, p_product_id, p_transaction_id, p_environment, p_days
  );

  return jsonb_build_object(
    'status', 'applied',
    'listing_id', p_listing_id,
    'days', p_days
  );
end
$$;

revoke all on function public.apply_pin_purchase(uuid, uuid, text, text, text, integer)
  from public, anon, authenticated;
grant execute on function public.apply_pin_purchase(uuid, uuid, text, text, text, integer)
  to service_role;

-- The daily housekeeping job already runs in production. Expiring pins from
-- it covers databases where a second cron entry cannot be created. The
-- five-minute job is the normal schedule when pg_cron is available.
create or replace function private.housekeeping()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rate integer;
  v_dedupe integer;
  v_outbox integer;
  v_cleanup integer;
  v_requests integer;
  v_pins integer;
begin
  delete from private.rate_limit_counters where window_start < now() - interval '2 days';
  get diagnostics v_rate = row_count;
  delete from private.listing_view_dedupe where day < current_date - 3;
  get diagnostics v_dedupe = row_count;
  delete from private.event_outbox where processed_at < now() - interval '30 days';
  get diagnostics v_outbox = row_count;
  delete from private.storage_cleanup_queue where processed_at < now() - interval '30 days';
  get diagnostics v_cleanup = row_count;
  v_requests := private.expire_buyer_requests(1000);
  v_pins := private.expire_listing_pins();
  return jsonb_build_object(
    'rate_limits', v_rate,
    'view_dedupe', v_dedupe,
    'outbox', v_outbox,
    'storage_cleanup', v_cleanup,
    'expired_listings', 0,
    'buyer_requests', v_requests,
    'expired_pins', v_pins
  );
end
$$;

do $$
declare
  v_job record;
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule private.expire_listing_pins() every five minutes.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  for v_job in
    select jobid from cron.job where jobname = 'foursale-expire-listing-pins'
  loop
    perform cron.unschedule(v_job.jobid);
  end loop;
  perform cron.schedule(
    'foursale-expire-listing-pins',
    '*/5 * * * *',
    'select private.expire_listing_pins()'
  );
end
$$;
