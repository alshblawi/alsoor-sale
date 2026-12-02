-- Optional listing details, plus an explicit price-on-request flag.
-- Required at publication: one image, a category, and a title.
-- A subcategory is required by the clients when the chosen category has children.
-- Country, city, phone, description, price, and category attributes may be omitted.
-- A missing fixed price is price on request. A stored 0 remains a real price.
-- Existing listing ids, owners, numeric prices, and publication times are unchanged.

alter table public.listings alter column country_id drop not null;

alter table public.listings
  add column if not exists price_on_request boolean not null default false;

alter table public.listings drop constraint if exists listings_price_on_request_check;
alter table public.listings
  add constraint listings_price_on_request_check
  check (
    (not price_on_request)
    or (price_kwd is null and pricing_mode = 'fixed')
  );

comment on column public.listings.price_on_request is
  'True when the seller did not enter a fixed price. Never used for a numeric price, including zero.';

create or replace function private.listings_price_on_request()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.pricing_mode = 'bid' then
    new.price_on_request := false;
  elsif new.price_kwd is null then
    new.price_on_request := true;
  else
    new.price_on_request := false;
  end if;
  return new;
end
$$;

drop trigger if exists listings_46_price_on_request on public.listings;
create trigger listings_46_price_on_request
  before insert or update on public.listings
  for each row execute function private.listings_price_on_request();

grant insert (price_on_request) on public.listings to authenticated;
grant update (price_on_request) on public.listings to authenticated;

create table if not exists private.category_attribute_required_backup_20261120 as
select id, is_required
from public.category_attributes
where is_required;

update public.category_attributes
set is_required = false
where is_required;

create or replace function private.validate_listing_attributes(
  p_category_id uuid,
  p_attributes jsonb,
  p_require_all boolean
)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_key text;
  v_value jsonb;
  v_def public.category_attributes;
  v_number numeric;
  v_item jsonb;
begin
  if p_attributes is null or jsonb_typeof(p_attributes) <> 'object' then
    raise exception 'invalid_attributes' using errcode = '23514', detail = 'attributes must be a JSON object.';
  end if;

  for v_key, v_value in select * from jsonb_each(p_attributes) loop
    select * into v_def
    from public.category_attributes a
    where a.category_id = p_category_id and a.key = v_key and a.is_active;

    if not found then
      raise exception 'invalid_attributes' using errcode = '23514',
        detail = format('Unknown attribute "%s" for this category.', v_key);
    end if;

    if jsonb_typeof(v_value) = 'null' then
      continue;
    end if;

    case v_def.data_type
      when 'text' then
        if jsonb_typeof(v_value) <> 'string' or char_length(v_value #>> '{}') > 200 then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be text of at most 200 characters.', v_key);
        end if;
      when 'integer', 'number' then
        if jsonb_typeof(v_value) <> 'number' then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a number.', v_key);
        end if;
        v_number := (v_value #>> '{}')::numeric;
        if v_def.data_type = 'integer' and v_number <> trunc(v_number) then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a whole number.', v_key);
        end if;
        if (v_def.min_value is not null and v_number < v_def.min_value)
           or (v_def.max_value is not null and v_number > v_def.max_value) then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" is out of range.', v_key);
        end if;
      when 'boolean' then
        if jsonb_typeof(v_value) <> 'boolean' then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be true or false.', v_key);
        end if;
      when 'select' then
        if jsonb_typeof(v_value) <> 'string' or not exists (
          select 1 from jsonb_array_elements(v_def.options) o where o ->> 'value' = v_value #>> '{}'
        ) then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" has an unsupported value.', v_key);
        end if;
      when 'multi_select' then
        if jsonb_typeof(v_value) <> 'array' or jsonb_array_length(v_value) > 20 then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a list of options.', v_key);
        end if;
        for v_item in select * from jsonb_array_elements(v_value) loop
          if jsonb_typeof(v_item) <> 'string' or not exists (
            select 1 from jsonb_array_elements(v_def.options) o where o ->> 'value' = v_item #>> '{}'
          ) then
            raise exception 'invalid_attributes' using errcode = '23514',
              detail = format('"%s" has an unsupported value.', v_key);
          end if;
        end loop;
      when 'date' then
        if jsonb_typeof(v_value) <> 'string' or (v_value #>> '{}') !~ '^\d{4}-\d{2}-\d{2}$' then
          raise exception 'invalid_attributes' using errcode = '23514',
            detail = format('"%s" must be a date (YYYY-MM-DD).', v_key);
        end if;
        perform (v_value #>> '{}')::date;
    end case;
  end loop;

  -- Category attributes are optional. Type checks above still apply.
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
  if not exists (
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
    'l.status in (''active'', ''reserved'')'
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
    v_where := v_where || text 'l.category_id in (
      with recursive tree as (
        select c.id from public.categories c where c.id = $2
        union all
        select child.id
        from public.categories child
        join tree parent on child.parent_id = parent.id
      )
      select tree.id from tree
    )';
  end if;
  if p_country_id is not null then v_where := v_where || text '(l.country_id = $3 or l.country_id is null)'; end if;
  if p_city_id is not null then v_where := v_where || text 'l.city_id = $4'; end if;
  if p_district_id is not null then v_where := v_where || text 'l.district_id = $5'; end if;
  if p_min_price is not null then v_where := v_where || text '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) >= $6'; end if;
  if p_max_price is not null then v_where := v_where || text '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) <= $7'; end if;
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
      v_where := v_where || text '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '((case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end), l.id) > ($12::numeric, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) asc, l.id asc';
    when 'price_desc' then
      v_where := v_where || text '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '((case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end), l.id) < ($12::numeric, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) desc, l.id desc';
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

-- Mark existing fixed listings that already have no price. Numeric prices,
-- including zero, are not modified. Triggers stay off so permanence, edit
-- time, and duplicate checks do not rewrite those rows.
alter table public.listings disable trigger user;
update public.listings
set price_on_request = true
where price_kwd is null
  and pricing_mode = 'fixed'
  and price_on_request = false;
alter table public.listings enable trigger user;
