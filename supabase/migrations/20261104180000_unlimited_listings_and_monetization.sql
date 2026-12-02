-- Unlimited individual listings during launch, and a price catalog that
-- stays switched off. Applying this file does not charge anyone and does
-- not create a checkout.

alter table public.app_settings drop constraint app_settings_value_range;
alter table public.app_settings add constraint app_settings_value_range check (
  (key = 'individual_active_listing_limit' and value between 0 and 100)
  or (key = 'listing_duration_days' and value between 1 and 90)
  or (key = 'listing_renewal_window_hours' and value between 1 and 168)
);

update public.app_settings
set value = 0, updated_at = now()
where key = 'individual_active_listing_limit';

create or replace function private.individual_active_listing_limit()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select value from public.app_settings where key = 'individual_active_listing_limit'),
    0
  )
$$;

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

  -- Zero means the individual quota is not applied. Expiry, renewal,
  -- duplicate detection, and moderation stay in their own functions.
  if v_limit <= 0 then
    return;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('listing_quota:' || p_owner_id::text, 0));
  select count(*) into v_live
  from public.listings l
  where l.owner_id = p_owner_id
    and l.company_id is null
    and l.status in ('active', 'reserved')
    and l.expires_at > now()
    and l.id <> p_listing_id;
  if v_live >= v_limit then
    raise exception 'active_listing_limit_reached' using errcode = '23514',
      detail = format('Individual accounts can have at most %s active listings.', v_limit);
  end if;
end
$$;

create or replace function public.admin_set_app_setting(p_key text, p_value integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if p_key not in (
    'individual_active_listing_limit',
    'listing_duration_days',
    'listing_renewal_window_hours'
  ) then
    raise exception 'setting_not_found' using errcode = 'PT404';
  end if;
  if (p_key = 'individual_active_listing_limit' and p_value not between 0 and 100)
     or (p_key = 'listing_duration_days' and p_value not between 1 and 90)
     or (p_key = 'listing_renewal_window_hours' and p_value not between 1 and 168) then
    raise exception 'invalid_setting' using errcode = '23514';
  end if;
  update public.app_settings set value = p_value, updated_at = now() where key = p_key;
  if not found then
    raise exception 'setting_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action(
    'app_setting_updated', 'app_setting', null,
    jsonb_build_object('key', p_key, 'value', p_value)
  );
end
$$;

-- Account type is chosen at registration. It does not approve a company
-- or grant a verification badge.
create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := left(btrim(coalesce(
    new.raw_user_meta_data ->> 'display_name',
    new.raw_user_meta_data ->> 'full_name',
    split_part(coalesce(new.email, ''), '@', 1)
  )), 80);
  v_language text := new.raw_user_meta_data ->> 'preferred_language';
  v_account text := new.raw_user_meta_data ->> 'account_type';
begin
  if v_name is null or v_name = '' then
    v_name := 'User';
  end if;
  insert into public.profiles (id, display_name, preferred_language, account_type)
  values (
    new.id,
    v_name,
    case when v_language in ('ar', 'en') then v_language else 'ar' end,
    case when v_account = 'company' then 'company'::public.account_type else 'personal'::public.account_type end
  );
  insert into public.user_contact_settings (user_id) values (new.id);
  insert into public.user_privacy_settings (user_id) values (new.id);
  insert into public.user_presence (user_id) values (new.id);
  return new;
end
$$;

alter table public.companies
  add column if not exists category_id uuid references public.categories (id) on delete set null;

grant insert (category_id) on public.companies to authenticated;
grant update (category_id) on public.companies to authenticated;

-- Prices are information until an administrator enables a service.
-- Nothing in this table starts a payment.
create table public.monetization_services (
  key text primary key,
  enabled boolean not null default false,
  price numeric(12, 3) not null default 0 check (price >= 0),
  currency text not null default 'KWD' check (currency ~ '^[A-Z]{3}$'),
  updated_at timestamptz not null default now(),
  constraint monetization_services_known_key check (key in (
    'individual_listing',
    'company_listing',
    'individual_verification',
    'company_verification',
    'featured_listing',
    'subscription',
    'listing_package'
  ))
);

insert into public.monetization_services (key) values
  ('individual_listing'),
  ('company_listing'),
  ('individual_verification'),
  ('company_verification'),
  ('featured_listing'),
  ('subscription'),
  ('listing_package');

alter table public.monetization_services enable row level security;
revoke all on public.monetization_services from public, anon, authenticated, service_role;
grant select on public.monetization_services to anon, authenticated;

create policy "anyone reads service prices"
  on public.monetization_services for select
  to anon, authenticated
  using (true);

create function public.admin_set_monetization_service(
  p_key text,
  p_enabled boolean,
  p_price numeric,
  p_currency text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_currency text := upper(btrim(coalesce(p_currency, '')));
begin
  perform private.assert_admin();
  if p_price is null or p_price < 0 or p_price > 1000000 or p_price <> round(p_price, 3) then
    raise exception 'invalid_setting' using errcode = '23514';
  end if;
  if v_currency !~ '^[A-Z]{3}$' then
    raise exception 'invalid_setting' using errcode = '23514';
  end if;
  update public.monetization_services
  set enabled = coalesce(p_enabled, false),
      price = p_price,
      currency = v_currency,
      updated_at = now()
  where key = p_key;
  if not found then
    raise exception 'setting_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action(
    'monetization_updated', 'monetization_service', null,
    jsonb_build_object(
      'key', p_key,
      'enabled', coalesce(p_enabled, false),
      'price', p_price,
      'currency', v_currency
    )
  );
end
$$;

revoke all on function public.admin_set_monetization_service(text, boolean, numeric, text)
  from public, anon, authenticated, service_role;
grant execute on function public.admin_set_monetization_service(text, boolean, numeric, text)
  to authenticated;
