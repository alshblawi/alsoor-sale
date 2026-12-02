-- forsale · 1100 · Notification campaigns, delivery logs and fan-out
-- Admin-scheduled campaigns targeted by country, category interest, account
-- type and language; push delivery logs written by the push Edge Function;
-- and the outbox processor that turns domain events into notifications.

create type public.campaign_status as enum ('draft', 'scheduled', 'sending', 'sent', 'cancelled');
create type public.delivery_channel as enum ('push', 'email');
create type public.delivery_status as enum ('queued', 'sent', 'failed', 'skipped');

create table public.notification_campaigns (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 120),
  title_en text not null check (char_length(title_en) <= 200),
  title_ar text not null check (char_length(title_ar) <= 200),
  body_en text check (char_length(body_en) <= 1000),
  body_ar text check (char_length(body_ar) <= 1000),
  -- App deep-link scheme is not registered yet; both the current brand
  -- (forsale://) and the package-derived scheme (foursale://) are accepted.
  deep_link text check (deep_link ~ '^(forsale://|foursale://|https://)[^\s]+$'),
  target_country_ids uuid[] not null default '{}',
  target_category_ids uuid[] not null default '{}',
  target_account_types public.account_type[] not null default '{}',
  target_languages text[] not null default '{}' check (target_languages <@ array['ar', 'en']),
  scheduled_at timestamptz,
  status public.campaign_status not null default 'draft',
  -- Server-maintained
  dispatch_cursor uuid,
  recipient_count integer not null default 0,
  sent_at timestamptz,
  created_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (status <> 'scheduled' or scheduled_at is not null)
);

create index notification_campaigns_due_idx on public.notification_campaigns (scheduled_at)
  where status in ('scheduled', 'sending');

create table public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.notifications (id) on delete cascade,
  push_token_id uuid references public.push_tokens (id) on delete set null,
  channel public.delivery_channel not null default 'push',
  status public.delivery_status not null,
  provider text check (char_length(provider) <= 40),
  provider_message_id text check (char_length(provider_message_id) <= 300),
  error_message text check (char_length(error_message) <= 2000),
  attempted_at timestamptz not null default now()
);

create index notification_deliveries_notification_idx on public.notification_deliveries (notification_id);
create index notification_deliveries_attempted_idx on public.notification_deliveries (attempted_at desc);

-- ---------------------------------------------------------------------------
-- Campaign guards
-- ---------------------------------------------------------------------------

create function private.notification_campaigns_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.created_by := auth.uid();
      new.dispatch_cursor := null;
      new.recipient_count := 0;
      new.sent_at := null;
    elsif old.status in ('sending', 'sent') then
      raise exception 'campaign_locked' using errcode = '23514';
    end if;
    if new.status in ('sending', 'sent') then
      raise exception 'campaign_status_server_only' using errcode = '42501';
    end if;
  end if;
  return new;
end
$$;

create trigger notification_campaigns_10_guard before insert or update on public.notification_campaigns
  for each row execute function private.notification_campaigns_guard();
create trigger notification_campaigns_20_protect before update on public.notification_campaigns
  for each row execute function private.protect_columns(
    'dispatch_cursor', 'recipient_count', 'sent_at', 'created_by', 'created_at');
create trigger notification_campaigns_updated_at before update on public.notification_campaigns
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------------
-- Campaign dispatch (batched, resumable)
-- ---------------------------------------------------------------------------

create function private.dispatch_due_campaigns(p_batch integer default 5000)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_campaign public.notification_campaigns;
  v_inserted integer;
  v_selected integer;
  v_last uuid;
  v_total integer := 0;
begin
  for v_campaign in
    select * from public.notification_campaigns
    where status in ('scheduled', 'sending') and scheduled_at <= now()
    order by scheduled_at
    limit 5
    for update skip locked
  loop
    with batch as (
      select p.id
      from public.profiles p
      where p.status = 'active'
        and (v_campaign.dispatch_cursor is null or p.id > v_campaign.dispatch_cursor)
        and (cardinality(v_campaign.target_country_ids) = 0 or p.country_id = any (v_campaign.target_country_ids))
        and (cardinality(v_campaign.target_account_types) = 0 or p.account_type = any (v_campaign.target_account_types))
        and (cardinality(v_campaign.target_languages) = 0 or p.preferred_language = any (v_campaign.target_languages))
        and (cardinality(v_campaign.target_category_ids) = 0 or exists (
              select 1 from public.favorites f join public.listings l on l.id = f.listing_id
              where f.user_id = p.id and l.category_id = any (v_campaign.target_category_ids))
            or exists (
              select 1 from public.saved_searches s
              where s.user_id = p.id
                and private.try_uuid(s.filters ->> 'category_id') = any (v_campaign.target_category_ids))
            or exists (
              select 1 from public.listings l
              where l.owner_id = p.id and l.category_id = any (v_campaign.target_category_ids)))
      order by p.id
      limit p_batch
    ),
    inserted as (
      insert into public.notifications (user_id, type, title_en, title_ar, body_en, body_ar, data,
                                        entity_type, entity_id, campaign_id, dedupe_key, push_status)
      select b.id, 'campaign', v_campaign.title_en, v_campaign.title_ar, v_campaign.body_en, v_campaign.body_ar,
             jsonb_build_object('deep_link', v_campaign.deep_link),
             'campaign', v_campaign.id, v_campaign.id, 'campaign:' || v_campaign.id::text,
             case when coalesce(np.push_enabled, true) then 'pending' else 'skipped' end::public.push_status
      from batch b
      left join public.notification_preferences np
        on np.user_id = b.id and np.notification_type = 'campaign'
      where coalesce(np.in_app_enabled, true) or coalesce(np.push_enabled, true)
      on conflict (user_id, dedupe_key) where dedupe_key is not null do nothing
      returning 1
    )
    select (select count(*) from inserted), (select count(*) from batch), (select max(id::text)::uuid from batch)
    into v_inserted, v_selected, v_last;

    update public.notification_campaigns
    set status = case when v_selected < p_batch then 'sent' else 'sending' end::public.campaign_status,
        sent_at = case when v_selected < p_batch then now() end,
        dispatch_cursor = coalesce(v_last, dispatch_cursor),
        recipient_count = recipient_count + v_inserted
    where id = v_campaign.id;
    v_total := v_total + v_inserted;
  end loop;
  return v_total;
end
$$;

-- ---------------------------------------------------------------------------
-- Outbox processing: price drops, followed sellers, saved-search alerts
-- ---------------------------------------------------------------------------

create function private.listing_matches_saved_search(p_listing public.listings, p_search public.saved_searches)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_search.user_id <> p_listing.owner_id
    and (not (p_search.filters ? 'category_id') or p_listing.category_id in (
          select c.id from public.categories c
          where c.id = private.try_uuid(p_search.filters ->> 'category_id')
             or c.parent_id = private.try_uuid(p_search.filters ->> 'category_id')))
    and (not (p_search.filters ? 'country_id') or p_listing.country_id = private.try_uuid(p_search.filters ->> 'country_id'))
    and (not (p_search.filters ? 'city_id') or p_listing.city_id = private.try_uuid(p_search.filters ->> 'city_id'))
    and (not (p_search.filters ? 'district_id') or p_listing.district_id = private.try_uuid(p_search.filters ->> 'district_id'))
    and (not (p_search.filters ? 'min_price') or p_listing.price_kwd >= (p_search.filters ->> 'min_price')::numeric)
    and (not (p_search.filters ? 'max_price') or p_listing.price_kwd <= (p_search.filters ->> 'max_price')::numeric)
    and (not (p_search.filters ? 'condition') or p_listing.condition::text = p_search.filters ->> 'condition')
    and (not (p_search.filters ? 'attributes') or p_listing.attributes @> (p_search.filters -> 'attributes'))
    and (coalesce(btrim(p_search.query), '') = ''
         or p_listing.search_vector @@ private.listing_search_query(p_search.query))
$$;

create function private.process_event_outbox(p_batch integer default 200)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_event private.event_outbox;
  v_listing public.listings;
  v_user uuid;
  v_search public.saved_searches;
  v_processed integer := 0;
begin
  for v_event in
    select * from private.event_outbox
    where processed_at is null and attempts < 5
    order by created_at
    limit p_batch
    for update skip locked
  loop
    begin
      select * into v_listing from public.listings where id = v_event.aggregate_id;

      if v_event.event_type = 'listing.price_dropped' and found
         and v_listing.status in ('active', 'reserved') and v_listing.expires_at > now() then
        for v_user in
          select f.user_id from public.favorites f where f.listing_id = v_listing.id limit 5000
        loop
          perform private.notify(v_user, 'favorite_price_drop',
            'Price dropped on a saved listing', 'انخفض سعر إعلان في المفضلة',
            v_listing.title, v_listing.title,
            jsonb_build_object('listing_id', v_listing.id,
                               'old_price_kwd', v_event.payload -> 'old_price_kwd',
                               'new_price_kwd', v_event.payload -> 'new_price_kwd'),
            'listing', v_listing.id,
            'price_drop:' || v_listing.id::text || ':' || coalesce(v_event.payload ->> 'new_price_kwd', ''));
        end loop;

      elsif v_event.event_type = 'listing.published' and found
            and v_listing.status = 'active' and v_listing.expires_at > now() then
        for v_user in
          select f.follower_id from public.follows f
          where (v_listing.company_id is null and f.followed_user_id = v_listing.owner_id)
             or (v_listing.company_id is not null and f.followed_company_id = v_listing.company_id)
          limit 5000
        loop
          perform private.notify(v_user, 'followed_seller_listing',
            'New listing from a seller you follow', 'إعلان جديد من بائع تتابعه',
            v_listing.title, v_listing.title,
            jsonb_build_object('listing_id', v_listing.id), 'listing', v_listing.id,
            'followed_listing:' || v_listing.id::text);
        end loop;

        for v_search in
          select s.* from public.saved_searches s
          where s.notify_new_listings
            and (not (s.filters ? 'country_id') or s.filters ->> 'country_id' = v_listing.country_id::text)
          limit 20000
        loop
          if private.listing_matches_saved_search(v_listing, v_search) then
            perform private.notify(v_search.user_id, 'saved_search_match',
              'New listing matches your saved search', 'إعلان جديد يطابق بحثك المحفوظ',
              v_listing.title, v_listing.title,
              jsonb_build_object('listing_id', v_listing.id, 'saved_search_id', v_search.id),
              'listing', v_listing.id,
              'saved_search:' || v_search.id::text || ':' || v_listing.id::text);
            update public.saved_searches set last_notified_at = now() where id = v_search.id;
          end if;
        end loop;
      end if;

      update private.event_outbox
      set processed_at = now(), attempts = attempts + 1, last_error = null
      where id = v_event.id;
      v_processed := v_processed + 1;
    exception when others then
      update private.event_outbox
      set attempts = attempts + 1, last_error = left(sqlerrm, 2000)
      where id = v_event.id;
    end;
  end loop;
  return v_processed;
end
$$;

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.notification_campaigns enable row level security;
alter table public.notification_deliveries enable row level security;

revoke all on public.notification_campaigns, public.notification_deliveries from anon, authenticated;
grant select, delete on public.notification_campaigns to authenticated;
grant insert (name, title_en, title_ar, body_en, body_ar, deep_link, target_country_ids, target_category_ids,
              target_account_types, target_languages, scheduled_at, status)
  on public.notification_campaigns to authenticated;
grant update (name, title_en, title_ar, body_en, body_ar, deep_link, target_country_ids, target_category_ids,
              target_account_types, target_languages, scheduled_at, status)
  on public.notification_campaigns to authenticated;
grant select on public.notification_deliveries to authenticated;

create policy "admin manages campaigns" on public.notification_campaigns for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "admin reads delivery logs" on public.notification_deliveries for select
  to authenticated using ((select private.is_admin()));
