-- forsale · 0600 · Classified listings
-- Listings, media, statistics, price history, fraud flags, publishing /
-- renewal workflow, search and similar listings.
--
-- Key invariants (enforced in the database, not the client):
--   * Individuals: at most 3 live (active/reserved, unexpired) listings,
--     checked under a per-user advisory lock so concurrent publishes cannot
--     race past the limit.
--   * Company listings: unlimited, but only while the company is approved and
--     its admin-verified license is unexpired.
--   * Publishing / renewal grant exactly 7 days; edits never touch expiry.
--   * Status, expiry, fraud and statistics columns are not client-writable.
--   * Max 10 images and 1 video per listing.
--   * The same owner cannot hold two open listings with identical content.

create type public.listing_status as enum (
  'draft', 'active', 'reserved', 'sold', 'expired', 'suspended', 'removed'
);
create type public.listing_condition as enum (
  'new', 'like_new', 'used', 'refurbished', 'for_parts', 'not_applicable'
);
create type public.listing_media_type as enum ('image', 'video');
create type public.fraud_status as enum ('none', 'flagged', 'under_review', 'cleared', 'confirmed');
create type public.fraud_flag_status as enum ('open', 'cleared', 'confirmed');
create type public.fraud_flag_source as enum ('system', 'report', 'admin');

create function private.individual_active_listing_limit()
returns integer language sql immutable set search_path = '' as $$ select 3 $$;

create function private.listing_duration()
returns interval language sql immutable set search_path = '' as $$ select interval '7 days' $$;

-- Live listings may be renewed once they are this close to expiry.
create function private.listing_renewal_window()
returns interval language sql immutable set search_path = '' as $$ select interval '48 hours' $$;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  company_id uuid references public.companies (id) on delete restrict,
  category_id uuid not null references public.categories (id) on delete restrict,
  country_id uuid not null references public.countries (id) on delete restrict,
  city_id uuid references public.cities (id) on delete set null,
  district_id uuid references public.districts (id) on delete set null,
  title text not null check (char_length(btrim(title)) between 3 and 120),
  description text not null default '' check (char_length(description) <= 5000),
  -- All prices are stored and displayed in KWD (3 decimal places). NULL means
  -- "price on request" (e.g. jobs and services).
  price_kwd numeric(12, 3) check (price_kwd >= 0 and price_kwd <= 999999999.999),
  is_negotiable boolean not null default false,
  condition public.listing_condition not null default 'not_applicable',
  attributes jsonb not null default '{}'::jsonb check (jsonb_typeof(attributes) = 'object'),
  -- Optional approximate location, rounded to ~110 m by a trigger.
  latitude numeric(8, 5) check (latitude between -90 and 90),
  longitude numeric(8, 5) check (longitude between -180 and 180),
  -- Privileged (workflow / moderation) columns
  status public.listing_status not null default 'draft',
  published_at timestamptz,
  ranked_at timestamptz,
  expires_at timestamptz,
  last_renewed_at timestamptz,
  renewal_count integer not null default 0 check (renewal_count >= 0),
  status_changed_at timestamptz,
  sold_at timestamptz,
  removed_at timestamptz,
  edited_at timestamptz,
  fraud_status public.fraud_status not null default 'none',
  fraud_score smallint not null default 0 check (fraud_score between 0 and 100),
  moderation_reason text check (char_length(moderation_reason) <= 1000),
  -- Derived columns
  content_fingerprint text generated always as (
    md5(private.normalize_search_text(title) || '|' || private.normalize_search_text(description))
  ) stored,
  title_normalized text generated always as (private.normalize_search_text(title)) stored,
  search_vector tsvector generated always as (
    setweight(to_tsvector('simple'::regconfig, private.normalize_search_text(title)), 'A')
    || setweight(to_tsvector('arabic'::regconfig, title), 'A')
    || setweight(to_tsvector('english'::regconfig, title), 'A')
    || setweight(to_tsvector('simple'::regconfig, private.normalize_search_text(description)), 'C')
    || setweight(to_tsvector('arabic'::regconfig, description), 'D')
    || setweight(to_tsvector('english'::regconfig, description), 'D')
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((latitude is null) = (longitude is null)),
  check (status in ('draft', 'removed') or published_at is not null),
  check (status not in ('active', 'reserved') or expires_at is not null)
);

-- Feed and filter indexes (partial on live rows to stay small).
create index listings_live_feed_idx on public.listings (country_id, ranked_at desc, id desc)
  where status in ('active', 'reserved');
create index listings_live_category_idx on public.listings (category_id, country_id, ranked_at desc, id desc)
  where status in ('active', 'reserved');
create index listings_live_city_idx on public.listings (city_id, ranked_at desc, id desc)
  where status in ('active', 'reserved');
create index listings_live_price_idx on public.listings (category_id, price_kwd, id)
  where status in ('active', 'reserved') and price_kwd is not null;
create index listings_search_idx on public.listings using gin (search_vector);
create index listings_title_trgm_idx on public.listings using gin (title_normalized extensions.gin_trgm_ops);
create index listings_attributes_idx on public.listings using gin (attributes jsonb_path_ops)
  where status in ('active', 'reserved');
create index listings_owner_idx on public.listings (owner_id, status, created_at desc);
create index listings_company_idx on public.listings (company_id, status, expires_at)
  where company_id is not null;
create index listings_expiry_idx on public.listings (expires_at) where status in ('active', 'reserved');
create unique index listings_owner_fingerprint_key on public.listings (owner_id, content_fingerprint)
  where status in ('draft', 'active', 'reserved', 'expired');

create table public.listing_media (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  media_type public.listing_media_type not null,
  -- Path inside `listing-images` / `listing-videos`: <listing_id>/<file>
  storage_path text not null unique check (storage_path like (listing_id::text || '/%')),
  position smallint,
  width integer check (width between 1 and 20000),
  height integer check (height between 1 and 20000),
  duration_seconds numeric(6, 2) check (duration_seconds > 0 and duration_seconds <= 180),
  size_bytes bigint check (size_bytes > 0),
  mime_type text not null check (mime_type in (
    'image/jpeg', 'image/png', 'image/webp', 'image/heic', 'video/mp4', 'video/quicktime')),
  uploaded_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  check ((media_type = 'image' and position between 0 and 9 and mime_type like 'image/%')
      or (media_type = 'video' and position is null and mime_type like 'video/%'))
);

create unique index listing_media_image_position_key on public.listing_media (listing_id, position)
  where media_type = 'image';
create unique index listing_media_one_video_key on public.listing_media (listing_id)
  where media_type = 'video';

create table public.listing_stats (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null unique references public.listings (id) on delete cascade,
  view_count bigint not null default 0 check (view_count >= 0),
  contact_count bigint not null default 0 check (contact_count >= 0),
  favorite_count bigint not null default 0 check (favorite_count >= 0),
  share_count bigint not null default 0 check (share_count >= 0),
  updated_at timestamptz not null default now()
);

create table public.listing_daily_stats (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  day date not null,
  views integer not null default 0,
  contacts integer not null default 0,
  favorites integer not null default 0,
  shares integer not null default 0,
  unique (listing_id, day)
);

create table public.listing_price_changes (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  old_price_kwd numeric(12, 3),
  new_price_kwd numeric(12, 3),
  changed_at timestamptz not null default now()
);

create index listing_price_changes_listing_idx on public.listing_price_changes (listing_id, changed_at desc);

create table public.listing_fraud_flags (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  source public.fraud_flag_source not null,
  reason_code text not null check (reason_code ~ '^[a-z_]{3,60}$'),
  score smallint not null check (score between 0 and 100),
  details jsonb not null default '{}'::jsonb,
  status public.fraud_flag_status not null default 'open',
  reviewed_by uuid,
  reviewed_at timestamptz,
  resolution_note text check (char_length(resolution_note) <= 1000),
  created_at timestamptz not null default now()
);

create unique index listing_fraud_flags_open_key on public.listing_fraud_flags (listing_id, reason_code)
  where status = 'open';
create index listing_fraud_flags_queue_idx on public.listing_fraud_flags (created_at) where status = 'open';

-- One row per (listing, viewer, day) to count unique views and contacts.
create table private.listing_view_dedupe (
  listing_id uuid not null,
  viewer_key text not null,
  day date not null,
  primary key (listing_id, viewer_key, day)
);
revoke all on private.listing_view_dedupe from public, anon, authenticated;
create index listing_view_dedupe_day_idx on private.listing_view_dedupe (day);

-- Storage objects whose database row is gone; drained by an Edge Function
-- using the Storage API (see EDGE_FUNCTIONS_AND_JOBS.md).
create table private.storage_cleanup_queue (
  id uuid primary key default gen_random_uuid(),
  bucket_id text not null,
  object_name text not null,
  reason text,
  created_at timestamptz not null default now(),
  processed_at timestamptz,
  unique (bucket_id, object_name)
);
revoke all on private.storage_cleanup_queue from public, anon, authenticated;

create function private.enqueue_storage_cleanup(p_bucket text, p_name text, p_reason text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.storage_cleanup_queue (bucket_id, object_name, reason)
  values (p_bucket, p_name, p_reason)
  on conflict (bucket_id, object_name) do nothing;
$$;

-- ---------------------------------------------------------------------------
-- Authorization helpers
-- ---------------------------------------------------------------------------

-- Individual listing: the owner. Company listing: its creator while still an
-- active member, or any member holding p_permission.
create function private.can_manage_listing(p_listing_id uuid, p_permission public.company_permission)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.listings l
    where l.id = p_listing_id
      and (
        (l.company_id is null and l.owner_id = auth.uid())
        or (l.company_id is not null and (
              (l.owner_id = auth.uid() and private.is_company_member(l.company_id))
              or private.has_company_permission(l.company_id, p_permission)))
      )
  )
$$;

create function private.assert_listing_publishable(p_owner_id uuid, p_company_id uuid, p_listing_id uuid)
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

-- ---------------------------------------------------------------------------
-- Statistics and fraud helpers
-- ---------------------------------------------------------------------------

create function private.bump_listing_stat(p_listing_id uuid, p_metric text, p_delta integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.listing_stats
  set view_count = greatest(0, view_count + case when p_metric = 'views' then p_delta else 0 end),
      contact_count = greatest(0, contact_count + case when p_metric = 'contacts' then p_delta else 0 end),
      favorite_count = greatest(0, favorite_count + case when p_metric = 'favorites' then p_delta else 0 end),
      share_count = greatest(0, share_count + case when p_metric = 'shares' then p_delta else 0 end),
      updated_at = now()
  where listing_id = p_listing_id;

  insert into public.listing_daily_stats as d (listing_id, day, views, contacts, favorites, shares)
  values (
    p_listing_id, current_date,
    case when p_metric = 'views' then p_delta else 0 end,
    case when p_metric = 'contacts' then p_delta else 0 end,
    case when p_metric = 'favorites' then p_delta else 0 end,
    case when p_metric = 'shares' then p_delta else 0 end
  )
  on conflict (listing_id, day) do update
    set views = d.views + excluded.views,
        contacts = d.contacts + excluded.contacts,
        favorites = d.favorites + excluded.favorites,
        shares = d.shares + excluded.shares;
end
$$;

-- Records a fraud signal. Open signals accumulate into fraud_score; at 100 a
-- live listing is suspended pending admin review.
create function private.flag_listing(
  p_listing_id uuid,
  p_source public.fraud_flag_source,
  p_reason_code text,
  p_score integer,
  p_details jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
begin
  insert into public.listing_fraud_flags (listing_id, source, reason_code, score, details)
  values (p_listing_id, p_source, p_reason_code, least(greatest(p_score, 0), 100), coalesce(p_details, '{}'::jsonb))
  on conflict (listing_id, reason_code) where status = 'open' do nothing;
  if not found then
    return;
  end if;

  update public.listings
  set fraud_score = least(100, fraud_score + least(greatest(p_score, 0), 100)),
      fraud_status = case when fraud_status in ('none', 'cleared') then 'flagged' else fraud_status end
  where id = p_listing_id
  returning * into v_listing;

  if v_listing.fraud_score >= 100 and v_listing.status in ('active', 'reserved') then
    update public.listings
    set status = 'suspended', moderation_reason = 'automatic_fraud_review'
    where id = p_listing_id;
    perform private.notify(v_listing.owner_id, 'listing_moderated',
      'Your listing is under review', 'إعلانك قيد المراجعة',
      'It was paused automatically and will be reviewed shortly.',
      'تم إيقافه مؤقتًا تلقائيًا وستتم مراجعته قريبًا.',
      jsonb_build_object('listing_id', p_listing_id),
      'listing', p_listing_id, 'auto_suspend:' || p_listing_id::text);
  end if;
end
$$;

create function private.run_listing_fraud_checks(p_listing public.listings, p_is_insert boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (p_listing.title || ' ' || p_listing.description) ~* '(https?://|www\.)' then
    perform private.flag_listing(p_listing.id, 'system', 'external_link', 20);
  end if;

  if exists (
    select 1 from public.listings o
    where o.content_fingerprint = p_listing.content_fingerprint
      and o.owner_id <> p_listing.owner_id
      and o.id <> p_listing.id
      and (p_listing.company_id is null or o.company_id is distinct from p_listing.company_id)
      and o.status in ('active', 'reserved', 'draft')
      and o.created_at > now() - interval '30 days'
  ) then
    perform private.flag_listing(p_listing.id, 'system', 'cross_account_duplicate', 40);
  end if;

  if p_is_insert and (
    select count(*) from public.listings o
    where o.owner_id = p_listing.owner_id and o.created_at > now() - interval '1 hour'
  ) > 10 then
    perform private.flag_listing(p_listing.id, 'system', 'creation_burst', 30);
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Listing triggers
-- ---------------------------------------------------------------------------

create function private.listings_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.owner_id := auth.uid();
    new.status := 'draft';
    new.published_at := null;
    new.ranked_at := null;
    new.expires_at := null;
    new.last_renewed_at := null;
    new.renewal_count := 0;
    new.status_changed_at := null;
    new.sold_at := null;
    new.removed_at := null;
    new.edited_at := null;
    new.fraud_status := 'none';
    new.fraud_score := 0;
    new.moderation_reason := null;
  end if;
  return new;
end
$$;

create function private.listings_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fingerprint text;
begin
  -- Location consistency
  if new.city_id is not null and not exists (
    select 1 from public.cities c where c.id = new.city_id and c.country_id = new.country_id
  ) then
    raise exception 'city_not_in_country' using errcode = '23514';
  end if;
  if new.district_id is not null and (new.city_id is null or not exists (
    select 1 from public.districts d where d.id = new.district_id and d.city_id = new.city_id
  )) then
    raise exception 'district_not_in_city' using errcode = '23514';
  end if;
  new.latitude := round(new.latitude, 3);
  new.longitude := round(new.longitude, 3);

  if tg_op = 'INSERT' or new.category_id is distinct from old.category_id then
    if not exists (select 1 from public.categories c where c.id = new.category_id and c.is_active) then
      raise exception 'category_not_available' using errcode = '23514';
    end if;
  end if;

  if tg_op = 'UPDATE' and old.status <> 'draft' and (
       new.category_id is distinct from old.category_id
       or new.country_id is distinct from old.country_id
       or new.company_id is distinct from old.company_id
       or new.owner_id is distinct from old.owner_id) then
    raise exception 'listing_core_fields_locked' using errcode = '23514',
      detail = 'Category, country and seller can only change while the listing is a draft.';
  end if;

  perform private.validate_listing_attributes(new.category_id, new.attributes, new.status <> 'draft');

  -- Duplicate prevention (the unique index is the race-safe backstop)
  if new.status in ('draft', 'active', 'reserved', 'expired') then
    v_fingerprint := md5(private.normalize_search_text(new.title) || '|' || private.normalize_search_text(new.description));
    if exists (
      select 1 from public.listings o
      where o.owner_id = new.owner_id
        and o.id <> new.id
        and o.content_fingerprint = v_fingerprint
        and o.status in ('draft', 'active', 'reserved', 'expired')
    ) then
      raise exception 'duplicate_listing' using errcode = '23505',
        detail = 'You already have a listing with the same title and description.';
    end if;
  end if;

  if tg_op = 'INSERT' then
    perform private.assert_active_user(new.owner_id);
    perform private.enforce_rate_limit('listing_create', 30, interval '1 hour');
    if (select count(*) from public.listings o where o.owner_id = new.owner_id and o.status = 'draft') >= 50 then
      raise exception 'too_many_drafts' using errcode = '23514';
    end if;
    if new.company_id is not null and not private.company_can_publish(new.company_id) then
      raise exception 'company_cannot_publish' using errcode = '23514',
        detail = 'The company must be approved and hold an unexpired, verified license.';
    end if;
  else
    if old.status <> 'draft' and row(new.title, new.description, new.price_kwd, new.is_negotiable,
           new.condition, new.attributes, new.city_id, new.district_id, new.latitude, new.longitude)
         is distinct from row(old.title, old.description, old.price_kwd, old.is_negotiable,
           old.condition, old.attributes, old.city_id, old.district_id, old.latitude, old.longitude) then
      new.edited_at := now();
    end if;
    if new.status is distinct from old.status then
      new.status_changed_at := now();
      if new.status = 'sold' then
        new.sold_at := now();
      elsif new.status = 'removed' then
        new.removed_at := now();
      end if;
    end if;
  end if;

  -- Entering a live state enforces the quota / company rules
  if new.status in ('active', 'reserved')
     and (tg_op = 'INSERT' or old.status not in ('active', 'reserved')) then
    perform private.assert_listing_publishable(new.owner_id, new.company_id, new.id);
  end if;
  return new;
end
$$;

create function private.listings_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.listing_stats (listing_id) values (new.id);
    if new.company_id is not null then
      perform private.log_company_activity(new.company_id, 'listing.created', 'listing', new.id);
    end if;
    perform private.run_listing_fraud_checks(new, true);
    return null;
  end if;

  if new.price_kwd is distinct from old.price_kwd and old.status <> 'draft' then
    insert into public.listing_price_changes (listing_id, old_price_kwd, new_price_kwd)
    values (new.id, old.price_kwd, new.price_kwd);
    if new.price_kwd < old.price_kwd and new.status in ('active', 'reserved') then
      perform private.enqueue_event('listing.price_dropped', 'listing', new.id,
        jsonb_build_object('old_price_kwd', old.price_kwd, 'new_price_kwd', new.price_kwd));
    end if;
  end if;

  if new.status is distinct from old.status then
    if old.status = 'draft' and new.status = 'active' then
      perform private.enqueue_event('listing.published', 'listing', new.id, '{}'::jsonb);
    end if;
    if new.company_id is not null then
      perform private.log_company_activity(new.company_id, 'listing.status_changed', 'listing', new.id,
        jsonb_build_object('from', old.status, 'to', new.status));
    end if;
  elsif new.company_id is not null and new.edited_at is distinct from old.edited_at then
    perform private.log_company_activity(new.company_id, 'listing.updated', 'listing', new.id);
  end if;

  if row(new.title, new.description) is distinct from row(old.title, old.description) then
    perform private.run_listing_fraud_checks(new, false);
  end if;
  return null;
end
$$;

create function private.listings_after_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.company_id is not null then
    perform private.log_company_activity(old.company_id, 'listing.deleted', 'listing', old.id);
  end if;
  return null;
end
$$;

create trigger listings_10_client_guard before insert on public.listings
  for each row execute function private.listings_client_guard();
create trigger listings_20_protect_columns before update on public.listings
  for each row execute function private.protect_columns(
    'id', 'owner_id', 'company_id', 'status', 'published_at', 'ranked_at', 'expires_at',
    'last_renewed_at', 'renewal_count', 'status_changed_at', 'sold_at', 'removed_at',
    'edited_at', 'fraud_status', 'fraud_score', 'moderation_reason', 'created_at');
create trigger listings_30_validate before insert or update on public.listings
  for each row execute function private.listings_validate();
create trigger listings_40_updated_at before update on public.listings
  for each row execute function private.set_updated_at();
create trigger listings_after_write after insert or update on public.listings
  for each row execute function private.listings_after_write();
create trigger listings_after_delete after delete on public.listings
  for each row execute function private.listings_after_delete();

-- Media ----------------------------------------------------------------------

create function private.listing_media_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.uploaded_by := auth.uid();
  end if;
  return new;
end
$$;

create function private.listing_media_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.listing_status;
  v_images integer;
begin
  -- Authorize before taking locks (RLS WITH CHECK only runs after BEFORE triggers).
  if auth.uid() is not null and not private.can_manage_listing(new.listing_id, 'edit_listings') then
    raise exception 'listing_not_found' using errcode = '42501';
  end if;
  -- Lock the parent listing so concurrent uploads are counted serially.
  select l.status into v_status from public.listings l where l.id = new.listing_id for update;
  if v_status in ('suspended', 'removed') then
    raise exception 'listing_locked' using errcode = '23514';
  end if;
  if new.media_type = 'image' then
    select count(*) into v_images from public.listing_media m
    where m.listing_id = new.listing_id and m.media_type = 'image';
    if v_images >= 10 then
      raise exception 'listing_image_limit_reached' using errcode = '23514',
        detail = 'A listing can have at most 10 images.';
    end if;
  elsif exists (select 1 from public.listing_media m where m.listing_id = new.listing_id and m.media_type = 'video') then
    raise exception 'listing_video_limit_reached' using errcode = '23514',
      detail = 'A listing can have at most 1 video.';
  end if;
  if not private.storage_object_exists(
       case new.media_type when 'image' then 'listing-images' else 'listing-videos' end,
       new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.listing_media_after_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.enqueue_storage_cleanup(
    case old.media_type when 'image' then 'listing-images' else 'listing-videos' end,
    old.storage_path, 'listing_media_deleted');
  return null;
end
$$;

create trigger listing_media_10_guard before insert on public.listing_media
  for each row execute function private.listing_media_guard();
create trigger listing_media_20_validate before insert on public.listing_media
  for each row execute function private.listing_media_validate();
create trigger listing_media_after_delete after delete on public.listing_media
  for each row execute function private.listing_media_after_delete();

-- ---------------------------------------------------------------------------
-- Workflow RPCs
-- ---------------------------------------------------------------------------

create function private.lock_managed_listing(p_listing_id uuid, p_permission public.company_permission)
returns public.listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
begin
  perform private.assert_active_user();
  if not private.can_manage_listing(p_listing_id, p_permission) then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  select * into v_listing from public.listings where id = p_listing_id for update;
  return v_listing;
end
$$;

create function public.publish_listing(p_listing_id uuid)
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

create function public.renew_listing(p_listing_id uuid)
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
  if v_listing.status in ('active', 'reserved')
     and v_listing.expires_at > now() + private.listing_renewal_window() then
    raise exception 'renewal_not_yet_available' using errcode = '23514',
      detail = 'Listings can be renewed within 48 hours of expiry or after they expire.';
  end if;
  if v_listing.company_id is not null and not private.company_can_publish(v_listing.company_id) then
    raise exception 'company_cannot_publish' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('listing_renew', 60, interval '1 hour');

  update public.listings
  set status = case when status = 'expired' then 'active' else status end,
      expires_at = now() + private.listing_duration(),
      last_renewed_at = now(),
      ranked_at = now(),
      renewal_count = renewal_count + 1
  where id = p_listing_id
  returning * into v_listing;
  return v_listing;
end
$$;

-- Renews every eligible listing of a company (optionally a subset), at most
-- 500 per call. Returns the number renewed.
create function public.renew_company_listings(p_company_id uuid, p_listing_ids uuid[] default null)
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
    select l.id from public.listings l
    where l.company_id = p_company_id
      and l.status in ('active', 'reserved', 'expired')
      and (l.status = 'expired' or l.expires_at <= now() + private.listing_renewal_window())
      and (p_listing_ids is null or l.id = any (p_listing_ids))
    order by l.expires_at
    limit 500
    for update skip locked
  )
  update public.listings l
  set status = case when l.status = 'expired' then 'active' else l.status end,
      expires_at = now() + private.listing_duration(),
      last_renewed_at = now(),
      ranked_at = now(),
      renewal_count = l.renewal_count + 1
  from target
  where l.id = target.id;
  get diagnostics v_count = row_count;

  perform private.log_company_activity(p_company_id, 'listing.bulk_renewed', 'company', p_company_id,
    jsonb_build_object('count', v_count));
  return v_count;
end
$$;

-- Owner-controlled transitions: active <-> reserved, active/reserved -> sold.
create function public.set_listing_status(p_listing_id uuid, p_status public.listing_status)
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
  ) then
    raise exception 'invalid_status_transition' using errcode = '23514',
      detail = format('Cannot change a %s listing to %s.', v_listing.status, p_status);
  end if;
  if p_status in ('active', 'reserved') and v_listing.expires_at <= now() then
    raise exception 'listing_expired' using errcode = '23514';
  end if;
  update public.listings set status = p_status where id = p_listing_id returning * into v_listing;
  return v_listing;
end
$$;

-- Soft delete. Drafts can also be hard-deleted through the API.
create function public.remove_listing(p_listing_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings := private.lock_managed_listing(p_listing_id, 'delete_listings');
begin
  if v_listing.status = 'removed' then
    return;
  end if;
  update public.listings set status = 'removed' where id = p_listing_id;
end
$$;

-- ---------------------------------------------------------------------------
-- Engagement RPCs
-- ---------------------------------------------------------------------------

create function private.listing_viewer_key(p_session_id text)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    when auth.uid() is not null then 'u:' || auth.uid()::text
    when p_session_id ~ '^[A-Za-z0-9_-]{16,128}$' then 's:' || md5(p_session_id)
  end
$$;

-- Counts at most one view per viewer per listing per day. Anonymous callers
-- must send a random per-install session id.
create function public.record_listing_view(p_listing_id uuid, p_session_id text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := private.listing_viewer_key(p_session_id);
  v_owner uuid;
begin
  if v_key is null then
    return;
  end if;
  select l.owner_id into v_owner from public.listings l
  where l.id = p_listing_id and l.status in ('active', 'reserved') and l.expires_at > now();
  if not found or v_owner = auth.uid() then
    return;
  end if;
  insert into private.listing_view_dedupe (listing_id, viewer_key, day)
  values (p_listing_id, 'view:' || v_key, current_date)
  on conflict do nothing;
  if found then
    perform private.bump_listing_stat(p_listing_id, 'views', 1);
  end if;
end
$$;

create function public.record_listing_share(p_listing_id uuid, p_session_id text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := private.listing_viewer_key(p_session_id);
begin
  if v_key is null or not exists (
    select 1 from public.listings l
    where l.id = p_listing_id and l.status in ('active', 'reserved') and l.expires_at > now()
  ) then
    return;
  end if;
  insert into private.listing_view_dedupe (listing_id, viewer_key, day)
  values (p_listing_id, 'share:' || v_key, current_date)
  on conflict do nothing;
  if found then
    perform private.bump_listing_stat(p_listing_id, 'shares', 1);
  end if;
end
$$;

-- Returns the seller's contact options for a live listing and counts the
-- contact. Requires sign-in so phone numbers cannot be scraped anonymously.
create function public.get_listing_contact(p_listing_id uuid)
returns table (
  seller_name text,
  phone text,
  whatsapp_number text,
  allow_chat boolean,
  allow_calls boolean,
  allow_whatsapp boolean
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_listing public.listings;
begin
  perform private.assert_active_user(v_uid);
  perform private.enforce_rate_limit('listing_contact', 100, interval '1 hour');
  select * into v_listing from public.listings l
  where l.id = p_listing_id and l.status in ('active', 'reserved') and l.expires_at > now();
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if private.is_blocked_between(v_uid, v_listing.owner_id) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;

  if v_listing.owner_id <> v_uid then
    insert into private.listing_view_dedupe (listing_id, viewer_key, day)
    values (p_listing_id, 'contact:u:' || v_uid::text, current_date)
    on conflict do nothing;
    if found then
      perform private.bump_listing_stat(p_listing_id, 'contacts', 1);
    end if;
  end if;

  if v_listing.company_id is not null then
    return query
      select coalesce(c.name_en, c.name_ar), c.phone, null::text, true, c.phone is not null, false
      from public.companies c where c.id = v_listing.company_id;
  else
    return query
      select p.display_name,
             case when s.show_phone and s.allow_calls then s.phone end,
             case when s.allow_whatsapp then s.whatsapp_number end,
             s.allow_chat, s.allow_calls and s.show_phone and s.phone is not null,
             s.allow_whatsapp and s.whatsapp_number is not null
      from public.profiles p
      join public.user_contact_settings s on s.user_id = p.id
      where p.id = v_listing.owner_id;
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Search (SECURITY INVOKER: RLS applies) and similar listings
-- ---------------------------------------------------------------------------

create function private.listing_search_query(p_query text)
returns tsquery
language sql
immutable
set search_path = ''
as $$
  select case
    when coalesce(private.normalize_search_text(p_query), '') = '' then null
    else
      to_tsquery('simple'::regconfig, array_to_string(array(
        select quote_literal(w) || ':*'
        from regexp_split_to_table(private.normalize_search_text(p_query), ' ') as w
        where w <> ''
        limit 8
      ), ' & '))
      || websearch_to_tsquery('arabic'::regconfig, p_query)
      || websearch_to_tsquery('english'::regconfig, p_query)
  end
$$;

-- Keyset-paginated search over live listings.
--   p_sort: 'newest' (default), 'price_asc', 'price_desc', 'relevance'
--   Cursor: pass the last row's ranked_at (newest) or price_kwd (price sorts)
--   as p_cursor_value together with its id. For 'relevance' p_cursor_value is
--   an offset (max 200).
--   p_attributes: JSON containment filter, e.g. {"transmission": "automatic"}
--   p_attribute_ranges: {"year": {"min": 2018, "max": 2022}}
create function public.search_listings(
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
  v_where text[] := array['l.status in (''active'', ''reserved'')', 'l.expires_at > now()'];
  v_order text;
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
  v_offset integer := 0;
  v_query tsquery := private.listing_search_query(p_query);
  v_key text;
  v_range jsonb;
begin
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
  if p_attributes is not null and jsonb_typeof(p_attributes) = 'object' and p_attributes <> '{}'::jsonb then
    v_where := v_where || text 'l.attributes @> $9';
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
      end if;
      v_order := 'l.ranked_at desc, l.id desc';
    when 'price_asc' then
      v_where := v_where || text 'l.price_kwd is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.price_kwd, l.id) > ($12::numeric, $13)';
      end if;
      v_order := 'l.price_kwd asc, l.id asc';
    when 'price_desc' then
      v_where := v_where || text 'l.price_kwd is not null';
      if p_cursor_value is not null and p_cursor_id is not null then
        v_where := v_where || text '(l.price_kwd, l.id) < ($12::numeric, $13)';
      end if;
      v_order := 'l.price_kwd desc, l.id desc';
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

  v_sql := format(
    'select l.* from public.listings l where %s order by %s limit %s offset %s',
    array_to_string(v_where, ' and '), v_order, v_limit, v_offset);

  return query execute v_sql
    using v_query, p_category_id, p_country_id, p_city_id, p_district_id, p_min_price, p_max_price,
          p_condition, p_attributes, p_company_id, p_owner_id, p_cursor_value, p_cursor_id;
end
$$;

-- Same category and country, ranked by title similarity then price proximity.
-- Candidates are capped to the 300 newest live listings to bound the cost.
create function public.similar_listings(p_listing_id uuid, p_limit integer default 12)
returns setof public.listings
language sql
stable
set search_path = ''
as $$
  select c.*
  from public.listings src
  cross join lateral (
    select l.*
    from public.listings l
    where l.category_id = src.category_id
      and l.country_id = src.country_id
      and l.id <> src.id
      and l.status = 'active'
      and l.expires_at > now()
    order by l.ranked_at desc
    limit 300
  ) c
  where src.id = p_listing_id
  order by extensions.similarity(c.title_normalized, src.title_normalized) desc,
           abs(coalesce(c.price_kwd, 0) - coalesce(src.price_kwd, 0)),
           c.ranked_at desc
  limit least(greatest(coalesce(p_limit, 12), 1), 30)
$$;

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.listings enable row level security;
alter table public.listing_media enable row level security;
alter table public.listing_stats enable row level security;
alter table public.listing_daily_stats enable row level security;
alter table public.listing_price_changes enable row level security;
alter table public.listing_fraud_flags enable row level security;

revoke all on public.listings, public.listing_media, public.listing_stats, public.listing_daily_stats,
  public.listing_price_changes, public.listing_fraud_flags from anon, authenticated;

grant select on public.listings to anon, authenticated;
grant insert (company_id, category_id, country_id, city_id, district_id, title, description, price_kwd,
              is_negotiable, condition, attributes, latitude, longitude)
  on public.listings to authenticated;
grant update (category_id, country_id, city_id, district_id, title, description, price_kwd,
              is_negotiable, condition, attributes, latitude, longitude)
  on public.listings to authenticated;
grant delete on public.listings to authenticated;

grant select on public.listing_media to anon, authenticated;
grant insert (listing_id, media_type, storage_path, position, width, height, duration_seconds, size_bytes, mime_type)
  on public.listing_media to authenticated;
grant update (position) on public.listing_media to authenticated;
grant delete on public.listing_media to authenticated;

grant select on public.listing_stats to anon, authenticated;
grant select on public.listing_daily_stats to authenticated;
grant select on public.listing_price_changes to anon, authenticated;
grant select on public.listing_fraud_flags to authenticated;

create policy "live listings are public" on public.listings for select
  to anon, authenticated
  using ((status in ('active', 'reserved') and expires_at > now())
         or (status = 'sold' and sold_at > now() - interval '30 days'));
create policy "sellers and admin read their listings" on public.listings for select
  to authenticated
  using (owner_id = (select auth.uid())
         or (company_id is not null and private.is_company_member(company_id))
         or (select private.is_admin()));
create policy "users create listings" on public.listings for insert
  to authenticated
  with check (owner_id = (select auth.uid())
              and (company_id is null or private.has_company_permission(company_id, 'create_listings')));
create policy "sellers edit listings" on public.listings for update
  to authenticated
  using (status not in ('suspended', 'removed')
         and ((company_id is null and owner_id = (select auth.uid()))
              or (company_id is not null and ((owner_id = (select auth.uid()) and private.is_company_member(company_id))
                                              or private.has_company_permission(company_id, 'edit_listings')))))
  with check ((company_id is null and owner_id = (select auth.uid()))
              or (company_id is not null and ((owner_id = (select auth.uid()) and private.is_company_member(company_id))
                                              or private.has_company_permission(company_id, 'edit_listings'))));
create policy "sellers delete drafts" on public.listings for delete
  to authenticated
  using (status = 'draft'
         and ((company_id is null and owner_id = (select auth.uid()))
              or (company_id is not null and ((owner_id = (select auth.uid()) and private.is_company_member(company_id))
                                              or private.has_company_permission(company_id, 'delete_listings')))));

create policy "media of visible listings" on public.listing_media for select
  to anon, authenticated
  using (exists (select 1 from public.listings l where l.id = listing_media.listing_id));
create policy "sellers add media" on public.listing_media for insert
  to authenticated with check (private.can_manage_listing(listing_id, 'edit_listings'));
create policy "sellers reorder media" on public.listing_media for update
  to authenticated
  using (private.can_manage_listing(listing_id, 'edit_listings'))
  with check (private.can_manage_listing(listing_id, 'edit_listings'));
create policy "sellers delete media" on public.listing_media for delete
  to authenticated using (private.can_manage_listing(listing_id, 'edit_listings'));

create policy "stats of visible listings" on public.listing_stats for select
  to anon, authenticated
  using (exists (select 1 from public.listings l where l.id = listing_stats.listing_id));
create policy "sellers read daily stats" on public.listing_daily_stats for select
  to authenticated
  using (private.can_manage_listing(listing_id, 'view_analytics') or (select private.is_admin()));
create policy "price history of visible listings" on public.listing_price_changes for select
  to anon, authenticated
  using (exists (select 1 from public.listings l where l.id = listing_price_changes.listing_id));
create policy "admin reads fraud flags" on public.listing_fraud_flags for select
  to authenticated using ((select private.is_admin()));
