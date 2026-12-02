-- Advertisements stay published until an owner or an administrator changes
-- their status. Age no longer expires, hides, or deletes a listing.
--
-- Active and reserved rows cannot store a null expires_at: the original
-- check constraint and the published iOS app both treat a missing or past
-- deadline as hidden. The permanent value is therefore the sentinel
-- 9999-12-31 00:00:00+00. It is not a new lifetime. Jobs that acted on it
-- are disabled, and a before-trigger writes the sentinel over any shorter
-- deadline, including the 30-day date still sent by the published app.

create or replace function private.listings_pin_and_lifetime()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not (private.is_admin() and current_user not in ('anon', 'authenticated')) then
    if tg_op = 'UPDATE' then
      new.pinned_at := old.pinned_at;
    else
      new.pinned_at := null;
    end if;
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

create or replace function private.listings_keep_permanent()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.delete_after := null;
  if new.status in ('active', 'reserved')
     and (new.expires_at is null
          or new.expires_at < timestamptz '9999-01-01 00:00:00+00') then
    new.expires_at := timestamptz '9999-12-31 00:00:00+00';
  end if;
  return new;
end
$$;

revoke all on function private.listings_keep_permanent() from public, anon, authenticated;
grant execute on function private.listings_keep_permanent() to authenticated;

drop trigger if exists listings_45_keep_permanent on public.listings;
create trigger listings_45_keep_permanent
  before insert or update on public.listings
  for each row execute function private.listings_keep_permanent();

comment on column public.listings.expires_at is
  'No listing lifetime. Active and reserved rows store 9999-12-31 00:00:00+00 so older clients that require a future timestamp keep showing the ad.';
comment on column public.listings.delete_after is
  'Unused. Listings are not deleted because of their age.';

create or replace function private.expire_listings(p_batch integer default 1000)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
begin
  return 0;
end
$$;

create or replace function private.notify_expiring_listings(
  p_within interval default interval '24 hours',
  p_batch integer default 2000
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
begin
  return 0;
end
$$;

create or replace function private.delete_listings_past_publication_month(p_limit integer default 200)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
begin
  return 0;
end
$$;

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
  return jsonb_build_object(
    'rate_limits', v_rate,
    'view_dedupe', v_dedupe,
    'outbox', v_outbox,
    'storage_cleanup', v_cleanup,
    'expired_listings', 0,
    'buyer_requests', v_requests
  );
end
$$;

create or replace function public.renew_listing(p_listing_id uuid)
returns public.listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings := private.lock_managed_listing(p_listing_id, 'renew_listings');
begin
  if v_listing.status not in ('active', 'reserved', 'expired') then
    raise exception 'listing_not_renewable' using errcode = '23514';
  end if;
  if v_listing.company_id is not null and not private.company_can_publish(v_listing.company_id) then
    raise exception 'company_cannot_publish' using errcode = '23514';
  end if;
  if v_listing.status in ('active', 'reserved') then
    update public.listings
    set expires_at = timestamptz '9999-12-31 00:00:00+00',
        delete_after = null
    where id = p_listing_id
    returning * into v_listing;
    return v_listing;
  end if;
  if v_listing.sold_at is not null
     or v_listing.removed_at is not null
     or v_listing.moderation_reason is not null
     or v_listing.fraud_status is distinct from 'none' then
    raise exception 'listing_not_renewable' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('listing_renew', 60, interval '1 hour');
  update public.listings
  set status = 'active',
      expires_at = timestamptz '9999-12-31 00:00:00+00',
      delete_after = null,
      last_renewed_at = now(),
      renewal_count = renewal_count + 1
  where id = p_listing_id
  returning * into v_listing;
  return v_listing;
end
$$;

create or replace function public.renew_company_listings(
  p_company_id uuid,
  p_listing_ids uuid[] default null
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  perform private.assert_active_user();
  if not private.has_company_permission(p_company_id, 'renew_listings') then
    raise exception 'company_permission_required' using errcode = '42501';
  end if;
  if not private.company_can_publish(p_company_id) then
    raise exception 'company_cannot_publish' using errcode = '23514';
  end if;
  if p_listing_ids is not null and cardinality(p_listing_ids) > 500 then
    raise exception 'too_many_listings' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('company_bulk_renew', 20, interval '1 hour');

  with target as (
    select l.id
    from public.listings l
    where l.company_id = p_company_id
      and l.status = 'expired'
      and l.sold_at is null
      and l.removed_at is null
      and l.moderation_reason is null
      and l.fraud_status = 'none'
      and (p_listing_ids is null or l.id = any (p_listing_ids))
    order by l.id
    limit 500
    for update skip locked
  )
  update public.listings l
  set status = 'active',
      expires_at = timestamptz '9999-12-31 00:00:00+00',
      delete_after = null,
      last_renewed_at = now(),
      renewal_count = l.renewal_count + 1
  from target
  where l.id = target.id;
  get diagnostics v_count = row_count;

  perform private.log_company_activity(
    p_company_id, 'listing.bulk_renewed', 'company', p_company_id,
    jsonb_build_object('count', v_count));
  return v_count;
end
$$;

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
  if p_country_id is not null then v_where := v_where || text 'l.country_id = $3'; end if;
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

drop policy if exists "live listings are public" on public.listings;
create policy "live listings are public" on public.listings for select
  to anon, authenticated
  using (
    status in ('active', 'reserved')
    or (status = 'sold' and sold_at > now() - interval '30 days')
  );

create table private.listing_permanence_backup_20261120 as
select id, status::text as status, expires_at, delete_after, published_at, ranked_at,
       last_renewed_at, renewal_count, sold_at, removed_at, moderation_reason,
       fraud_status::text as fraud_status, owner_id, company_id, now() as backed_up_at
from public.listings;

alter table private.listing_permanence_backup_20261120
  add primary key (id);

revoke all on table private.listing_permanence_backup_20261120
  from public, anon, authenticated;

create table private.listing_permanence_report_20261120 (
  key text primary key,
  value integer not null
);

insert into private.listing_permanence_report_20261120 (key, value)
select 'published_deadlines_cleared', count(*)::integer
from public.listings
where status in ('active', 'reserved')
  and (expires_at is null or expires_at < timestamptz '9999-01-01 00:00:00+00'
       or delete_after is not null);

insert into private.listing_permanence_report_20261120 (key, value)
select 'auto_expired_restored', count(*)::integer
from public.listings l
where l.status = 'expired'
  and l.sold_at is null
  and l.removed_at is null
  and l.moderation_reason is null
  and l.fraud_status = 'none'
  and exists (
    select 1 from public.notifications n
    where n.entity_id = l.id and n.type = 'listing_expired'
  );

insert into private.listing_permanence_report_20261120 (key, value)
select 'ambiguous_expired_left', count(*)::integer
from public.listings l
where l.status = 'expired'
  and not (
    l.sold_at is null
    and l.removed_at is null
    and l.moderation_reason is null
    and l.fraud_status = 'none'
    and exists (
      select 1 from public.notifications n
      where n.entity_id = l.id and n.type = 'listing_expired'
    )
  );

update public.listings l
set status = 'active'
where l.status = 'expired'
  and l.sold_at is null
  and l.removed_at is null
  and l.moderation_reason is null
  and l.fraud_status = 'none'
  and exists (
    select 1 from public.notifications n
    where n.entity_id = l.id and n.type = 'listing_expired'
  );

update public.listings
set expires_at = timestamptz '9999-12-31 00:00:00+00'
where status in ('active', 'reserved')
  and (expires_at is null or expires_at < timestamptz '9999-01-01 00:00:00+00');

update public.listings
set delete_after = null
where delete_after is not null;

update public.homepage_copy
set headline_en = 'With ALSOOR, Your Ad Is Easier!',
    headline_ar = 'مع السور، إعلانك أسهل'
where id;

do $$
declare
  v_job record;
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    for v_job in
      select jobid from cron.job
      where jobname in (
        'foursale-expire-listings',
        'foursale-expiring-reminders',
        'foursale-delete-old-listings'
      )
    loop
      perform cron.unschedule(v_job.jobid);
    end loop;
  end if;
end
$$;

do $$
begin
  if exists (
    select 1 from public.listings
    where status in ('active', 'reserved')
      and expires_at is distinct from timestamptz '9999-12-31 00:00:00+00'
  ) or exists (
    select 1 from public.listings where delete_after is not null
  ) then
    raise exception 'permanent_listing_check_failed';
  end if;
end
$$;
