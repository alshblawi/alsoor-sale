-- Local only. Not deployed.
-- Administrators pin listings. A listing is removed one Kuwait calendar
-- month after it was first published. Editing, selling, renewing, and pinning
-- do not move that deadline.

alter table public.listings
  add column if not exists pinned_at timestamptz,
  add column if not exists delete_after timestamptz;

comment on column public.listings.pinned_at is
  'Set only by an administrator. Null means the listing is not pinned.';
comment on column public.listings.delete_after is
  'One Asia/Kuwait calendar month after the first published_at. Immutable for clients.';

grant update (pinned_at, delete_after) on public.listings to authenticated;
revoke insert (pinned_at, delete_after, published_at)
  on public.listings from public, anon, authenticated;

create index if not exists listings_pinned_idx
  on public.listings (pinned_at desc)
  where pinned_at is not null;
create index if not exists listings_delete_after_idx
  on public.listings (delete_after)
  where delete_after is not null;

create or replace function private.listing_delete_after(p_published timestamptz)
returns timestamptz
language sql
immutable
set search_path = ''
as $$
  select ((p_published at time zone 'Asia/Kuwait') + interval '1 month')
    at time zone 'Asia/Kuwait'
$$;

revoke all on function private.listing_delete_after(timestamptz) from public, anon;
grant execute on function private.listing_delete_after(timestamptz) to authenticated;

create or replace function private.listings_pin_and_lifetime()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- A pin is stored only when an administrator calls the security-definer
  -- pin function. Direct inserts and updates, including an administrator's
  -- own table update, cannot set it.
  if not (private.is_admin() and current_user not in ('anon', 'authenticated')) then
    if tg_op = 'UPDATE' then
      new.pinned_at := old.pinned_at;
    else
      new.pinned_at := null;
    end if;
  end if;

  -- Clients cannot choose the publication time. After the publish function
  -- records it, no role can move it, so the deadline cannot be extended.
  if tg_op = 'UPDATE' and old.published_at is not null then
    new.published_at := old.published_at;
  elsif current_user in ('anon', 'authenticated') then
    if tg_op = 'UPDATE' then
      new.published_at := old.published_at;
    else
      new.published_at := null;
    end if;
  end if;

  -- Never trust a supplied deadline. It is always one Kuwait calendar month
  -- after the publication time kept above.
  if new.published_at is null then
    new.delete_after := null;
  else
    new.delete_after := private.listing_delete_after(new.published_at);
  end if;
  return new;
end
$$;

revoke all on function private.listings_pin_and_lifetime() from public, anon;
grant execute on function private.listings_pin_and_lifetime() to authenticated;

drop trigger if exists listings_15_pin_and_lifetime on public.listings;
create trigger listings_15_pin_and_lifetime
  before insert or update on public.listings
  for each row execute function private.listings_pin_and_lifetime();

update public.listings
set delete_after = private.listing_delete_after(published_at)
where published_at is not null
  and delete_after is null;

drop policy if exists "live listings are public" on public.listings;
create policy "live listings are public" on public.listings for select
  to anon, authenticated
  using ((
      (status in ('active', 'reserved') and expires_at > now())
      or (status = 'sold' and sold_at > now() - interval '30 days')
    )
    and (delete_after is null or delete_after > now()));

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
  update public.listings
  set pinned_at = case when p_pinned then now() else null end
  where id = p_listing_id;
  if not found then
    raise exception 'listing_not_found' using errcode = 'P0002';
  end if;
end
$$;

revoke all on function public.admin_set_listing_pin(uuid, boolean) from public, anon;
grant execute on function public.admin_set_listing_pin(uuid, boolean) to authenticated;

create or replace function public.set_listing_status(
  p_listing_id uuid,
  p_status public.listing_status
)
returns public.listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings := private.lock_managed_listing(p_listing_id, 'edit_listings');
begin
  if not (
       (v_listing.status = 'active' and p_status in ('reserved', 'sold'))
    or (v_listing.status = 'reserved' and p_status in ('active', 'sold'))
    or (v_listing.status = 'sold' and p_status = 'active')
  ) then
    raise exception 'invalid_status_transition' using errcode = '23514',
      detail = format('Cannot change a %s listing to %s.', v_listing.status, p_status);
  end if;
  if p_status in ('active', 'reserved') and (
    v_listing.expires_at <= now()
    or (v_listing.delete_after is not null and v_listing.delete_after <= now())
  ) then
    raise exception 'listing_expired' using errcode = '23514';
  end if;
  update public.listings
  set status = p_status,
      sold_at = case
        when p_status = 'sold' then now()
        when p_status = 'active' then null
        else sold_at
      end
  where id = p_listing_id
  returning * into v_listing;
  return v_listing;
end
$$;

create or replace function private.delete_listings_past_publication_month(p_limit integer default 200)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ids uuid[];
  v_count integer;
begin
  select coalesce(array_agg(id), '{}'::uuid[]) into v_ids
  from (
    select id
    from public.listings
    where delete_after is not null
      and delete_after <= now()
      and status <> 'draft'
    order by delete_after, id
    limit least(greatest(coalesce(p_limit, 200), 1), 1000)
  ) due;
  if cardinality(v_ids) = 0 then
    return 0;
  end if;
  delete from private.listing_view_dedupe where listing_id = any (v_ids);
  delete from public.listings where id = any (v_ids);
  get diagnostics v_count = row_count;
  return v_count;
end
$$;

revoke all on function private.delete_listings_past_publication_month(integer) from public, anon, authenticated;

create or replace function public.search_listings(
  p_query text default null,
  p_category_id uuid default null,
  p_country_id uuid default null,
  p_city_id uuid default null,
  p_district_id uuid default null,
  p_min_price numeric default null,
  p_max_price numeric default null,
  p_condition public.listing_condition default null,
  p_attributes jsonb default null,
  p_attribute_ranges jsonb default null,
  p_company_id uuid default null,
  p_owner_id uuid default null,
  p_sort text default 'newest',
  p_cursor_value text default null,
  p_cursor_id uuid default null,
  p_limit integer default 20
)
returns setof public.listings
language plpgsql
stable
set search_path = ''
as $$
declare
  v_sql text;
  v_where text[] := array[
    'l.status in (''active'', ''reserved'')',
    'l.expires_at > now()',
    '(l.delete_after is null or l.delete_after > now())'
  ];
  v_order text;
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
  v_offset integer := 0;
  v_query tsquery := private.listing_search_query(p_query);
  v_key text;
  v_range jsonb;
  v_attributes jsonb;
  v_application text;
begin
  v_attributes := p_attributes;
  if v_attributes is not null and v_attributes ? 'application_status' then
    v_application := v_attributes ->> 'application_status';
    v_attributes := v_attributes - 'application_status';
    if v_application not in ('open', 'closed') then
      raise exception 'invalid_application_status' using errcode = '22023';
    end if;
  end if;
  if v_query is not null then
    v_where := v_where || text 'l.search_vector @@ $1';
  end if;
  if p_category_id is not null then
    v_where := v_where || text 'l.category_id in (select c.id from public.categories c where c.id = $2 or c.parent_id = $2)';
  end if;
  if p_country_id is not null then v_where := v_where || text 'l.country_id = $3'; end if;
  if p_city_id is not null then v_where := v_where || text 'l.city_id = $4'; end if;
  if p_district_id is not null then v_where := v_where || text 'l.district_id = $5'; end if;
  if p_min_price is not null then v_where := v_where || text 'l.price_kwd >= $6'; end if;
  if p_max_price is not null then v_where := v_where || text 'l.price_kwd <= $7'; end if;
  if p_condition is not null then v_where := v_where || text 'l.condition = $8'; end if;
  if v_attributes is not null and jsonb_typeof(v_attributes) = 'object' and v_attributes <> '{}'::jsonb then
    v_where := v_where || text 'l.attributes @> $9';
  end if;
  if v_application = 'open' then
    v_where := v_where || text '(jsonb_typeof(l.attributes -> ''application_deadline'') is distinct from ''string'' or (l.attributes ->> ''application_deadline'') !~ ''^[0-9]{4}-[0-9]{2}-[0-9]{2}$'' or (l.attributes ->> ''application_deadline'')::date >= current_date)';
  elsif v_application = 'closed' then
    v_where := v_where || text '(jsonb_typeof(l.attributes -> ''application_deadline'') = ''string'' and (l.attributes ->> ''application_deadline'') ~ ''^[0-9]{4}-[0-9]{2}-[0-9]{2}$'' and (l.attributes ->> ''application_deadline'')::date < current_date)';
  end if;
  if p_company_id is not null then v_where := v_where || text 'l.company_id = $10'; end if;
  if p_owner_id is not null then v_where := v_where || text 'l.owner_id = $11'; end if;

  if p_attribute_ranges is not null and jsonb_typeof(p_attribute_ranges) = 'object' then
    for v_key, v_range in select * from jsonb_each(p_attribute_ranges) loop
      if v_key !~ '^[a-z][a-z0-9_]{0,39}$' or jsonb_typeof(v_range) <> 'object' then
        raise exception 'invalid_attribute_range' using errcode = '22023';
      end if;
      if jsonb_typeof(v_range -> 'min') = 'number' then
        v_where := v_where || format(
          '(case when jsonb_typeof(l.attributes -> %L) = ''number'' then (l.attributes ->> %L)::numeric end) >= %s',
          v_key, v_key, (v_range ->> 'min')::numeric);
      end if;
      if jsonb_typeof(v_range -> 'max') = 'number' then
        v_where := v_where || format(
          '(case when jsonb_typeof(l.attributes -> %L) = ''number'' then (l.attributes ->> %L)::numeric end) <= %s',
          v_key, v_key, (v_range ->> 'max')::numeric);
      end if;
    end loop;
  end if;

  case coalesce(p_sort, 'newest')
    when 'newest' then
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.ranked_at, l.id) < ($12::timestamptz, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := 'l.ranked_at desc, l.id desc';
    when 'price_asc' then
      v_where := v_where || text 'l.price_kwd is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.price_kwd, l.id) > ($12::numeric, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := 'l.price_kwd asc, l.id asc';
    when 'price_desc' then
      v_where := v_where || text 'l.price_kwd is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.price_kwd, l.id) < ($12::numeric, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := 'l.price_kwd desc, l.id desc';
    when 'year_desc' then
      if p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when jsonb_typeof(l.attributes -> ''year'') = ''number'' then (l.attributes ->> ''year'')::numeric end) desc nulls last, l.id desc';
    when 'mileage_asc' then
      if p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when jsonb_typeof(l.attributes -> ''mileage_km'') = ''number'' then (l.attributes ->> ''mileage_km'')::numeric end) asc nulls last, l.id asc';
    when 'relevance' then
      if v_query is null then
        v_order := 'l.ranked_at desc, l.id desc';
      else
        v_order := 'ts_rank(l.search_vector, $1) desc, l.ranked_at desc, l.id desc';
      end if;
      v_offset := least(greatest(coalesce(p_cursor_value, '0')::integer, 0), 200);
    else
      raise exception 'invalid_sort' using errcode = '22023';
  end case;

  if p_cursor_id is null and v_offset = 0 then
    v_order := '(l.pinned_at is null), l.pinned_at desc nulls last, ' || v_order;
  else
    v_where := v_where || text 'l.pinned_at is null';
  end if;

  v_sql := format(
    'select l.* from public.listings l where %s order by %s limit %s offset %s',
    array_to_string(v_where, ' and '), v_order, v_limit, v_offset);

  return query execute v_sql
    using v_query, p_category_id, p_country_id, p_city_id, p_district_id, p_min_price, p_max_price,
          p_condition, v_attributes, p_company_id, p_owner_id, p_cursor_value, p_cursor_id;
end
$$;

update public.category_attributes
set data_type = 'text',
    options = '[]'::jsonb
where key = 'nationality_choice';

do $$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule private.delete_listings_past_publication_month externally.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  execute $cron$
    select cron.schedule(
      'foursale-delete-old-listings',
      '7 * * * *',
      'select private.delete_listings_past_publication_month(200)'
    )
  $cron$;
end
$$;

-- The existing daily foursale-housekeeping job already runs in production.
-- Calling cleanup from it means deletion is scheduled as soon as this
-- migration is applied, even where a second cron entry cannot be created.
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
  v_expired integer;
begin
  delete from private.rate_limit_counters where window_start < now() - interval '2 days';
  get diagnostics v_rate = row_count;
  delete from private.listing_view_dedupe where day < current_date - 3;
  get diagnostics v_dedupe = row_count;
  delete from private.event_outbox where processed_at < now() - interval '30 days';
  get diagnostics v_outbox = row_count;
  delete from private.storage_cleanup_queue where processed_at < now() - interval '30 days';
  get diagnostics v_cleanup = row_count;
  v_expired := private.delete_listings_past_publication_month(200);
  return jsonb_build_object('rate_limits', v_rate, 'view_dedupe', v_dedupe,
                            'outbox', v_outbox, 'storage_cleanup', v_cleanup,
                            'expired_listings', v_expired);
end
$$;

-- New company rows created by a signed-in user must include a contact phone
-- and email. Existing rows and service-role fixtures are left unchanged.
create or replace function private.companies_require_contact()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated'
     and (new.phone is null or btrim(new.phone) = ''
          or new.email is null or btrim(new.email) = '') then
    raise exception 'company_contact_required' using errcode = '23514';
  end if;
  return new;
end
$$;

drop trigger if exists companies_require_contact on public.companies;
create trigger companies_require_contact
  before insert on public.companies
  for each row execute function private.companies_require_contact();

revoke all on function private.companies_require_contact() from public, anon, authenticated;
