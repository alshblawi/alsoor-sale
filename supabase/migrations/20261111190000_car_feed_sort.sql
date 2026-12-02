-- Local only. Not deployed.
-- Sorts a used-car or new-car feed across its own category and the legacy
-- generic Cars category before pagination. Mileage and year are numeric.

create or replace function public.search_car_feed(
  p_category_id uuid,
  p_legacy_category_id uuid default null,
  p_legacy_condition public.listing_condition default null,
  p_country_id uuid default null,
  p_min_price numeric default null,
  p_max_price numeric default null,
  p_attributes jsonb default null,
  p_attribute_ranges jsonb default null,
  p_sort text default 'newest',
  p_offset integer default 0,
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
  v_offset integer := least(greatest(coalesce(p_offset, 0), 0), 200);
  v_key text;
  v_range jsonb;
begin
  if p_category_id is null then
    raise exception 'category_required' using errcode = '22023';
  end if;
  if p_sort not in (
    'newest', 'oldest', 'price_asc', 'price_desc',
    'year_asc', 'year_desc', 'mileage_asc', 'mileage_desc'
  ) then
    raise exception 'invalid_sort' using errcode = '22023';
  end if;

  v_where := v_where || text '(
    l.category_id = $1
    or (
      $2 is not null
      and $3 is not null
      and l.category_id = $2
      and l.condition = $3
    )
  )';
  if p_country_id is not null then v_where := v_where || text 'l.country_id = $4'; end if;
  if p_min_price is not null then v_where := v_where || text 'l.price_kwd >= $5'; end if;
  if p_max_price is not null then v_where := v_where || text 'l.price_kwd <= $6'; end if;
  if p_attributes is not null
     and jsonb_typeof(p_attributes) = 'object'
     and p_attributes <> '{}'::jsonb then
    v_where := v_where || text 'l.attributes @> $7';
  end if;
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

  v_order := case p_sort
    when 'oldest' then 'coalesce(l.ranked_at, l.created_at) asc, l.id asc'
    when 'price_asc' then 'l.price_kwd asc nulls last, l.id asc'
    when 'price_desc' then 'l.price_kwd desc nulls last, l.id desc'
    when 'year_asc' then
      '(case when jsonb_typeof(l.attributes -> ''year'') = ''number'' then (l.attributes ->> ''year'')::numeric end) asc nulls last, l.id asc'
    when 'year_desc' then
      '(case when jsonb_typeof(l.attributes -> ''year'') = ''number'' then (l.attributes ->> ''year'')::numeric end) desc nulls last, l.id desc'
    when 'mileage_asc' then
      '(case when jsonb_typeof(l.attributes -> ''mileage_km'') = ''number'' then (l.attributes ->> ''mileage_km'')::numeric end) asc nulls last, l.id asc'
    when 'mileage_desc' then
      '(case when jsonb_typeof(l.attributes -> ''mileage_km'') = ''number'' then (l.attributes ->> ''mileage_km'')::numeric end) desc nulls last, l.id desc'
    else 'coalesce(l.ranked_at, l.created_at) desc, l.id desc'
  end;
  v_order := '(l.pinned_at is null), l.pinned_at desc nulls last, ' || v_order;

  v_sql := format(
    'select l.* from public.listings l where %s order by %s limit %s offset %s',
    array_to_string(v_where, ' and '), v_order, v_limit, v_offset);
  return query execute v_sql
    using p_category_id, p_legacy_category_id, p_legacy_condition, p_country_id,
          p_min_price, p_max_price, p_attributes;
end
$$;

revoke all on function public.search_car_feed(
  uuid, uuid, public.listing_condition, uuid, numeric, numeric, jsonb, jsonb, text, integer, integer
) from public;
grant execute on function public.search_car_feed(
  uuid, uuid, public.listing_condition, uuid, numeric, numeric, jsonb, jsonb, text, integer, integer
) to anon, authenticated;
