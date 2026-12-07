-- Local only until applied. Extends public.search_listings with every category
-- sort option using numeric casts for year and mileage. Does not rewrite rows.
-- Client falls back when this function is not deployed yet.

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
    when 'oldest' then
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.created_at, l.id) > ($12::timestamptz, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := 'l.created_at asc nulls last, l.id asc';
    when 'price_asc' then
      v_where := v_where || text '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '((case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end), l.id) > ($12::numeric, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) asc nulls last, l.id asc';
    when 'price_desc' then
      v_where := v_where || text '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '((case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end), l.id) < ($12::numeric, $13)';
      elsif p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when l.pricing_mode = ''bid'' then l.offer_kwd else l.price_kwd end) desc nulls last, l.id desc';
    when 'year_asc' then
      if p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when jsonb_typeof(l.attributes -> ''year'') = ''number'' then (l.attributes ->> ''year'')::numeric end) asc nulls last, l.id asc';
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
    when 'mileage_desc' then
      if p_cursor_id is null and p_cursor_value ~ '^[0-9]+$' then
        v_offset := least(p_cursor_value::integer, 200);
      end if;
      v_order := '(case when jsonb_typeof(l.attributes -> ''mileage_km'') = ''number'' then (l.attributes ->> ''mileage_km'')::numeric end) desc nulls last, l.id desc';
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

revoke all on function public.search_listings(
  text, uuid, uuid, uuid, uuid, numeric, numeric, public.listing_condition,
  jsonb, jsonb, uuid, uuid, text, text, uuid, integer
) from public;
grant execute on function public.search_listings(
  text, uuid, uuid, uuid, uuid, numeric, numeric, public.listing_condition,
  jsonb, jsonb, uuid, uuid, text, text, uuid, integer
) to anon, authenticated;
