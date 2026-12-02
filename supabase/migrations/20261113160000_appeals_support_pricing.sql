-- Appeals against listing reports, permanent live-support chats,
-- department routing, nested category search, and bid pricing.
-- Does not delete or rewrite existing listings, messages, or tickets.
-- Not applied to the remote database by the application.

-- ---------------------------------------------------------------------------
-- Appeals linked to a report on the owner's advertisement
-- ---------------------------------------------------------------------------

alter table public.appeals
  add column if not exists report_id uuid references public.reports (id) on delete cascade,
  add column if not exists reason text;

alter table public.appeals drop constraint if exists appeals_reason_known;
alter table public.appeals
  add constraint appeals_reason_known check (
    reason is null
    or reason in (
      'listing_valid',
      'report_incorrect',
      'listing_updated',
      'no_violation',
      'other'
    )
  );

grant insert (report_id, reason) on public.appeals to authenticated;

create or replace function private.appeals_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ok boolean;
begin
  perform private.enforce_rate_limit('appeal_create', 5, interval '1 day');
  v_ok := case
    when new.sanction_id is not null then exists (
      select 1 from public.user_sanctions s
      where s.id = new.sanction_id and s.user_id = new.user_id and s.revoked_at is null)
    when new.listing_id is not null and new.report_id is not null then
      new.reason is not null and exists (
        select 1
        from public.reports r
        join public.listings l on l.id = r.listing_id
        where r.id = new.report_id
          and r.listing_id = new.listing_id
          and r.target_type = 'listing'
          and (
            l.owner_id = new.user_id
            or (
              l.company_id is not null and exists (
                select 1 from public.company_members m
                where m.company_id = l.company_id
                  and m.user_id = new.user_id
                  and m.status = 'active'
                  and (m.role = 'owner' or 'edit_listings' = any (m.permissions))
              )
            )
          )
      )
    when new.listing_id is not null then exists (
      select 1 from public.listings l
      where l.id = new.listing_id and l.status = 'suspended'
        and (l.owner_id = new.user_id
             or (l.company_id is not null and exists (
                   select 1 from public.company_members m
                   where m.company_id = l.company_id and m.user_id = new.user_id and m.status = 'active'
                     and (m.role = 'owner' or 'edit_listings' = any (m.permissions))))))
    when new.review_id is not null then exists (
      select 1 from public.reviews r
      where r.id = new.review_id and r.reviewer_id = new.user_id and r.status in ('hidden', 'rejected'))
    when new.company_id is not null then exists (
      select 1 from public.companies c
      where c.id = new.company_id and c.owner_id = new.user_id and c.status in ('rejected', 'suspended'))
    else false
  end;
  if not v_ok then
    raise exception 'appeal_target_not_found' using errcode = 'PT404';
  end if;
  return new;
end
$$;

create or replace function public.listing_reports_for_appeal(p_listing_id uuid)
returns table (
  id uuid,
  reason text,
  created_at timestamptz,
  appeal_status text
)
language sql
stable
security definer
set search_path = ''
as $$
  select r.id,
         r.reason::text,
         r.created_at,
         (
           select a.status::text
           from public.appeals a
           where a.user_id = auth.uid()
             and a.report_id = r.id
           order by a.created_at desc
           limit 1
         )
  from public.reports r
  join public.listings l on l.id = r.listing_id
  where r.listing_id = p_listing_id
    and r.target_type = 'listing'
    and auth.uid() is not null
    and (
      l.owner_id = auth.uid()
      or (
        l.company_id is not null and exists (
          select 1 from public.company_members m
          where m.company_id = l.company_id
            and m.user_id = auth.uid()
            and m.status = 'active'
            and (m.role = 'owner' or 'edit_listings' = any (m.permissions))
        )
      )
    )
  order by r.created_at desc;
$$;

revoke all on function public.listing_reports_for_appeal(uuid) from public, anon;
grant execute on function public.listing_reports_for_appeal(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Live support history cannot be cleared by either participant
-- ---------------------------------------------------------------------------

create or replace function public.delete_conversation_for_me(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.assert_conversation_access(p_conversation_id);
  v_support boolean;
begin
  perform private.ensure_participant(p_conversation_id, v_uid);
  select exists (
    select 1
    from public.conversations c
    where c.id = p_conversation_id
      and c.listing_id is null
      and c.company_id is null
      and (
        c.buyer_id in (select a.user_id from private.admin_users a where a.support_recipient)
        or c.seller_id in (select a.user_id from private.admin_users a where a.support_recipient)
      )
  ) into v_support;
  if v_support then
    raise exception 'support_conversation_permanent' using errcode = '42501';
  end if;
  update public.conversation_participants
  set cleared_at = now()
  where conversation_id = p_conversation_id and user_id = v_uid;
end
$$;

create or replace function public.ensure_support_welcome(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_support uuid;
  v_conversation public.conversations;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  select * into v_conversation
  from public.conversations
  where id = p_conversation_id;
  if not found then
    raise exception 'conversation_not_found' using errcode = 'PT404';
  end if;
  if v_uid is distinct from v_conversation.buyer_id
     and v_uid is distinct from v_conversation.seller_id then
    raise exception 'conversation_forbidden' using errcode = '42501';
  end if;
  select a.user_id into v_support
  from private.admin_users a
  where a.support_recipient
  limit 1;
  if v_support is null
     or v_conversation.listing_id is not null
     or (v_support is distinct from v_conversation.buyer_id
         and v_support is distinct from v_conversation.seller_id) then
    return;
  end if;
  if exists (
    select 1
    from public.messages m
    where m.conversation_id = p_conversation_id
      and m.deleted_at is null
      and m.body = 'مرحبا ، شلون اقدر اساعدك ؟'
  ) then
    return;
  end if;
  insert into public.messages (conversation_id, sender_id, kind, body)
  values (
    p_conversation_id,
    v_support,
    'text',
    'مرحبا ، شلون اقدر اساعدك ؟'
  );
end
$$;

revoke all on function public.ensure_support_welcome(uuid) from public, anon;
grant execute on function public.ensure_support_welcome(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Support departments. Historical tickets stay in their original queue.
-- ---------------------------------------------------------------------------

alter table public.support_tickets
  add column if not exists department text;

update public.support_tickets
set department = case
  when category::text = 'advertising' then 'advertising'
  when category::text = 'account' then 'verification'
  else 'technical'
end
where department is null;

alter table public.support_tickets
  alter column department set default 'technical';

update public.support_tickets
set department = 'technical'
where department is null;

alter table public.support_tickets
  alter column department set not null;

alter table public.support_tickets drop constraint if exists support_tickets_department_check;
alter table public.support_tickets
  add constraint support_tickets_department_check
  check (department in ('technical', 'administration', 'advertising', 'verification'));

drop function if exists public.open_support_ticket(text, text, text, uuid);

create function public.open_support_ticket(
  p_subject text,
  p_body text,
  p_category text default 'technical',
  p_client_key uuid default null,
  p_department text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_subject text := btrim(coalesce(p_subject, ''));
  v_body text := btrim(coalesce(p_body, ''));
  v_category public.ticket_category := 'technical';
  v_department text := 'technical';
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if char_length(v_subject) < 3 or char_length(v_subject) > 150
     or char_length(v_body) < 1 or char_length(v_body) > 5000 then
    raise exception 'invalid_support_ticket' using errcode = '22023';
  end if;
  if btrim(coalesce(p_category, '')) = 'advertising' then
    v_category := 'advertising';
    v_department := 'advertising';
  elsif btrim(coalesce(p_category, '')) = 'account' then
    v_category := 'account';
    v_department := 'verification';
  elsif btrim(coalesce(p_category, '')) = 'other' then
    v_category := 'other';
  end if;
  if btrim(coalesce(p_department, '')) = 'administration' then
    v_department := 'administration';
    if v_category = 'technical' then
      v_category := 'other';
    end if;
  elsif btrim(coalesce(p_department, '')) in ('technical', 'advertising', 'verification') then
    v_department := btrim(p_department);
  end if;

  if p_client_key is not null then
    select t.id into v_id
    from public.support_tickets t
    where t.user_id = v_uid and t.client_key = p_client_key;
    if found then
      return v_id;
    end if;
  end if;

  insert into public.support_tickets (user_id, subject, category, client_key, department)
  values (v_uid, v_subject, v_category, p_client_key, v_department)
  on conflict do nothing
  returning id into v_id;

  if v_id is null then
    select t.id into v_id
    from public.support_tickets t
    where t.user_id = v_uid and t.client_key = p_client_key;
    return v_id;
  end if;

  insert into public.support_messages (ticket_id, author_id, body, is_staff, client_key)
  values (v_id, v_uid, v_body, false, p_client_key);

  return v_id;
end
$$;

revoke all on function public.open_support_ticket(text, text, text, uuid, text) from public, anon;
grant execute on function public.open_support_ticket(text, text, text, uuid, text) to authenticated, service_role;

drop function if exists public.list_support_tickets(text, text, text);

create function public.list_support_tickets(
  p_query text default '',
  p_status text default null,
  p_category text default null,
  p_department text default null
)
returns table (
  id uuid,
  subject text,
  status text,
  category text,
  updated_at timestamptz,
  created_at timestamptz,
  requester_name text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_admin boolean := private.is_admin();
  v_query text := replace(replace(btrim(coalesce(p_query, '')), '%', ''), '_', '');
  v_status text := nullif(btrim(coalesce(p_status, '')), '');
  v_category text := nullif(btrim(coalesce(p_category, '')), '');
  v_department text := nullif(btrim(coalesce(p_department, '')), '');
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  return query
  select
    t.id,
    t.subject,
    t.status::text,
    t.category::text,
    t.updated_at,
    t.created_at,
    p.display_name
  from public.support_tickets t
  left join public.profiles p on p.id = t.user_id
  where (t.user_id = v_uid or v_admin)
    and (v_status is null or t.status::text = v_status)
    and (v_query = '' or t.subject ilike '%' || v_query || '%')
    and (
      (v_department is not null and t.department = v_department)
      or (
        v_department is null and (
          (v_category is null and t.category::text <> 'advertising')
          or (v_category is not null and t.category::text = v_category)
        )
      )
    )
  order by t.updated_at desc
  limit 40;
end
$$;

revoke all on function public.list_support_tickets(text, text, text, text) from public, anon;
grant execute on function public.list_support_tickets(text, text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Pricing. Existing rows stay fixed-price. offer_kwd is not the asking price.
-- ---------------------------------------------------------------------------

alter table public.listings
  add column if not exists pricing_mode text not null default 'fixed',
  add column if not exists offer_kwd numeric(12, 3);

alter table public.listings drop constraint if exists listings_pricing_mode_check;
alter table public.listings
  add constraint listings_pricing_mode_check
  check (pricing_mode in ('fixed', 'bid'));

alter table public.listings drop constraint if exists listings_offer_nonnegative;
alter table public.listings
  add constraint listings_offer_nonnegative
  check (offer_kwd is null or offer_kwd >= 0);

alter table public.listings drop constraint if exists listings_bid_offer;
alter table public.listings
  add constraint listings_bid_offer
  check (
    (pricing_mode = 'fixed' and offer_kwd is null)
    or (pricing_mode = 'bid')
  );

grant insert (pricing_mode, offer_kwd) on public.listings to authenticated;
grant update (pricing_mode, offer_kwd) on public.listings to authenticated;

comment on column public.listings.pricing_mode is
  'fixed keeps price_kwd as the asking price. bid means على السوم.';
comment on column public.listings.offer_kwd is
  'Current highest offer. It is not the asking price.';

-- ---------------------------------------------------------------------------
-- Category search includes every descendant, not only the first child level.
-- ---------------------------------------------------------------------------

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
