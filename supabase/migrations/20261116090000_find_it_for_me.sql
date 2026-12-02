-- forsale · Find It For Me (دَوّر لي)
-- Not applied to the linked project. Apply with the deployment command in
-- the release notes for this change. Do not mark it applied by hand.
--
-- A buyer posts what they want. Sellers who already have a live listing in
-- that category are notified once and may attach an offer. Prices are KWD
-- with numeric(12,3). Writes go through SECURITY DEFINER RPCs; client roles
-- can only read rows they own, rows a matching seller may answer, or, for
-- an administrator, every row.
--
-- The new notification_type values are added in their own statements and
-- this file does not insert them. The file can therefore run in one
-- transaction. After commit, the values cannot be removed without
-- recreating the enum.

alter type public.notification_type add value if not exists 'buyer_request';
alter type public.notification_type add value if not exists 'buyer_request_offer';
alter type public.notification_type add value if not exists 'buyer_request_offer_status';

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.buyer_requests (
  id uuid primary key default gen_random_uuid(),
  request_number bigserial unique,
  buyer_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 120),
  description text not null check (char_length(btrim(description)) between 1 and 5000),
  category_id uuid not null references public.categories (id) on delete restrict,
  subcategory_id uuid references public.categories (id) on delete restrict,
  max_budget_kwd numeric(12, 3) check (
    max_budget_kwd is null or (max_budget_kwd >= 0 and max_budget_kwd <= 999999999.999)
  ),
  condition public.listing_condition,
  status text not null default 'open' check (status in ('open', 'closed', 'expired')),
  expires_at timestamptz not null,
  closed_at timestamptz,
  closed_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  client_request_id uuid,
  check (subcategory_id is distinct from category_id),
  check (
    (status = 'open' and closed_at is null and closed_by is null)
    or (status = 'closed' and closed_at is not null)
    or (status = 'expired' and closed_at is not null and closed_by is null)
  )
);

create unique index buyer_requests_client_request_idx
  on public.buyer_requests (buyer_id, client_request_id)
  where client_request_id is not null;

create index buyer_requests_buyer_created_idx
  on public.buyer_requests (buyer_id, created_at desc, id desc);

create index buyer_requests_open_category_idx
  on public.buyer_requests (category_id, expires_at)
  where status = 'open';

create index buyer_requests_open_subcategory_idx
  on public.buyer_requests (subcategory_id, expires_at)
  where status = 'open' and subcategory_id is not null;

create index buyer_requests_status_expires_idx
  on public.buyer_requests (status, expires_at);

create index buyer_requests_due_idx
  on public.buyer_requests (expires_at)
  where status = 'open';

create table public.buyer_request_images (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.buyer_requests (id) on delete cascade,
  storage_path text not null,
  sort_order integer not null default 0 check (sort_order between 0 and 100),
  created_at timestamptz not null default now(),
  unique (request_id, storage_path)
);

create index buyer_request_images_request_idx
  on public.buyer_request_images (request_id, sort_order, created_at);

create table public.buyer_request_offers (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.buyer_requests (id) on delete cascade,
  seller_id uuid not null references public.profiles (id) on delete cascade,
  listing_id uuid references public.listings (id) on delete set null,
  price_kwd numeric(12, 3) not null check (price_kwd >= 0 and price_kwd <= 999999999.999),
  title text not null check (char_length(btrim(title)) between 3 and 120),
  description text not null default '' check (char_length(description) <= 5000),
  message text check (message is null or char_length(message) <= 1000),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'rejected', 'withdrawn')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  client_offer_id uuid
);

create unique index buyer_request_offers_one_pending
  on public.buyer_request_offers (request_id, seller_id)
  where status = 'pending';

create unique index buyer_request_offers_client_offer_idx
  on public.buyer_request_offers (seller_id, client_offer_id)
  where client_offer_id is not null;

create index buyer_request_offers_request_idx
  on public.buyer_request_offers (request_id, created_at desc, id desc);

create index buyer_request_offers_seller_idx
  on public.buyer_request_offers (seller_id, created_at desc, id desc);

create table public.buyer_request_offer_images (
  id uuid primary key default gen_random_uuid(),
  offer_id uuid not null references public.buyer_request_offers (id) on delete cascade,
  storage_path text not null,
  sort_order integer not null default 0 check (sort_order between 0 and 100),
  created_at timestamptz not null default now(),
  unique (offer_id, storage_path)
);

create index buyer_request_offer_images_offer_idx
  on public.buyer_request_offer_images (offer_id, sort_order, created_at);

-- ---------------------------------------------------------------------------
-- Matching and validation
-- ---------------------------------------------------------------------------

-- A live listing matches a request when it is still on the shelf.
-- A chosen subcategory matches that category id only.
-- A main category matches that category and every descendant category.
-- Depth is capped so a parent cycle cannot recurse forever.
create function private.listing_matches_buyer_request(
  p_listing_category uuid,
  p_listing_status public.listing_status,
  p_listing_expires timestamptz,
  p_category_id uuid,
  p_subcategory_id uuid
)
returns boolean
language sql
stable
set search_path = ''
as $$
  select p_listing_status in ('active', 'reserved')
     and p_listing_expires is not null
     and p_listing_expires > now()
     and (
       (p_subcategory_id is not null and p_listing_category = p_subcategory_id)
       or (
         p_subcategory_id is null
         and exists (
           with recursive tree as (
             select c.id, 0 as depth
             from public.categories c
             where c.id = p_category_id
             union all
             select child.id, tree.depth + 1
             from public.categories child
             join tree on child.parent_id = tree.id
             where tree.depth < 8
           )
           select 1
           from tree
           where tree.id = p_listing_category
         )
       )
     )
$$;

create function private.seller_matches_buyer_request(p_seller uuid, p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.buyer_requests r
    join public.listings l on l.owner_id = p_seller
    where r.id = p_request_id
      and private.listing_matches_buyer_request(
        l.category_id, l.status, l.expires_at, r.category_id, r.subcategory_id)
  )
$$;

create function private.buyer_request_seller_ids(p_request_id uuid)
returns table (seller_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select distinct l.owner_id as seller_id
  from public.buyer_requests r
  join public.listings l
    on l.owner_id is distinct from r.buyer_id
   and private.listing_matches_buyer_request(
        l.category_id, l.status, l.expires_at, r.category_id, r.subcategory_id)
  where r.id = p_request_id
    and private.is_active_user(l.owner_id)
    and not private.is_blocked_between(r.buyer_id, l.owner_id)
  order by l.owner_id
$$;

create function private.assert_buyer_request_category(
  p_category_id uuid,
  p_subcategory_id uuid
)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_category_id is null or not exists (
    select 1
    from public.categories c
    where c.id = p_category_id and c.is_active
  ) then
    raise exception 'invalid_category' using errcode = '23514';
  end if;
  if p_subcategory_id is not null and (
    p_subcategory_id = p_category_id
    or not exists (
      select 1
      from public.categories c
      where c.id = p_subcategory_id
        and c.parent_id = p_category_id
        and c.is_active
    )
  ) then
    raise exception 'invalid_category' using errcode = '23514';
  end if;
end
$$;

create function private.assert_buyer_request_image_path(p_owner uuid, p_path text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_owner is null
     or p_path is null
     or char_length(p_path) > 300
     or position('..' in p_path) > 0
     or position(chr(92) in p_path) > 0
     or split_part(p_path, '/', 1) is distinct from lower(p_owner::text)
     or p_path !~ (
       '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
       || '(/[A-Za-z0-9._-]{1,80})+$'
     )
     or p_path !~* '\.(jpg|jpeg|png|webp|heic)$'
  then
    raise exception 'invalid_image_path' using errcode = '23514';
  end if;
  if not private.storage_object_exists('buyer-request-images', p_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
end
$$;

create function private.can_read_buyer_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.buyer_requests r
    where r.id = p_request_id
      and auth.uid() is not null
      and (
        r.buyer_id = auth.uid()
        or private.is_admin()
        or (
          not private.is_blocked_between(auth.uid(), r.buyer_id)
          and (
            exists (
              select 1
              from public.buyer_request_offers o
              where o.request_id = r.id
                and o.seller_id = auth.uid()
            )
            or (
              r.status = 'open'
              and r.expires_at > now()
              and private.seller_matches_buyer_request(auth.uid(), r.id)
            )
          )
        )
      )
  )
$$;

create function private.can_read_buyer_request_offer(p_offer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.buyer_request_offers o
    join public.buyer_requests r on r.id = o.request_id
    where o.id = p_offer_id
      and auth.uid() is not null
      and (
        private.is_admin()
        or r.buyer_id = auth.uid()
        or (
          o.seller_id = auth.uid()
          and not private.is_blocked_between(auth.uid(), r.buyer_id)
        )
      )
  )
$$;

create function private.notify_buyer_request_sellers(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_title text;
  v_seller uuid;
begin
  select r.title into v_title
  from public.buyer_requests r
  where r.id = p_request_id;
  if v_title is null then
    return;
  end if;

  for v_seller in
    select s.seller_id
    from private.buyer_request_seller_ids(p_request_id) s
  loop
    perform private.notify(
      v_seller,
      'buyer_request',
      'New Find It For Me request',
      'طلب دَوّر لي جديد',
      v_title,
      v_title,
      jsonb_build_object('request_id', p_request_id, 'title', v_title),
      'buyer_request',
      p_request_id,
      'buyer_request:' || p_request_id::text || ':' || v_seller::text
    );
  end loop;
end
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create function private.buyer_requests_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.subcategory_id is not null and not exists (
    select 1
    from public.categories c
    where c.id = new.subcategory_id
      and c.parent_id = new.category_id
  ) then
    raise exception 'invalid_category' using errcode = '23514';
  end if;

  if tg_op = 'INSERT' and new.expires_at <= now() then
    raise exception 'invalid_expires_at' using errcode = '23514';
  end if;

  if tg_op = 'UPDATE' and (
    new.buyer_id is distinct from old.buyer_id
    or new.request_number is distinct from old.request_number
    or new.client_request_id is distinct from old.client_request_id
  ) then
    raise exception 'buyer_request_locked' using errcode = '23514';
  end if;

  if tg_op = 'UPDATE'
     and new.status is distinct from old.status
     and (old.status <> 'open' or new.status not in ('closed', 'expired')) then
    raise exception 'invalid_buyer_request_status' using errcode = '23514';
  end if;

  return new;
end
$$;

create function private.buyer_request_offers_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_buyer uuid;
  v_status text;
  v_expires timestamptz;
begin
  if tg_op = 'UPDATE' and (
    new.seller_id is distinct from old.seller_id
    or new.request_id is distinct from old.request_id
    or new.client_offer_id is distinct from old.client_offer_id
    or new.price_kwd is distinct from old.price_kwd
    or new.title is distinct from old.title
    or new.description is distinct from old.description
    or new.message is distinct from old.message
    or (new.listing_id is distinct from old.listing_id and new.listing_id is not null)
  ) then
    raise exception 'offer_locked' using errcode = '23514';
  end if;

  if tg_op = 'UPDATE'
     and new.status is distinct from old.status
     and (old.status <> 'pending' or new.status not in ('accepted', 'rejected', 'withdrawn')) then
    raise exception 'invalid_offer_status' using errcode = '23514';
  end if;

  if tg_op = 'INSERT' then
    select r.buyer_id, r.status, r.expires_at
      into v_buyer, v_status, v_expires
    from public.buyer_requests r
    where r.id = new.request_id
    for update;

    if v_buyer is null or v_status <> 'open' or v_expires <= now() then
      raise exception 'buyer_request_closed' using errcode = '23514';
    end if;
    if new.seller_id = v_buyer then
      raise exception 'cannot_offer_on_own_request' using errcode = '23514';
    end if;
    if new.listing_id is not null and not exists (
      select 1
      from public.listings l
      where l.id = new.listing_id
        and l.owner_id = new.seller_id
        and l.status = 'active'
        and l.expires_at > now()
    ) then
      raise exception 'invalid_listing' using errcode = '23514';
    end if;
  end if;

  return new;
end
$$;

create function private.buyer_request_images_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_buyer uuid;
  v_status text;
  v_expires timestamptz;
  v_count integer;
begin
  select r.buyer_id, r.status, r.expires_at
    into v_buyer, v_status, v_expires
  from public.buyer_requests r
  where r.id = new.request_id
  for update;

  if v_buyer is null or v_status <> 'open' or v_expires <= now() then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;
  perform private.assert_buyer_request_image_path(v_buyer, new.storage_path);
  select count(*) into v_count
  from public.buyer_request_images i
  where i.request_id = new.request_id;
  if v_count >= 10 then
    raise exception 'buyer_request_image_limit' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.buyer_request_offer_images_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_seller uuid;
  v_offer_status text;
  v_request uuid;
  v_status text;
  v_expires timestamptz;
  v_count integer;
begin
  select o.seller_id, o.status, o.request_id
    into v_seller, v_offer_status, v_request
  from public.buyer_request_offers o
  where o.id = new.offer_id
  for update;

  if v_seller is null or v_offer_status <> 'pending' then
    raise exception 'offer_not_open' using errcode = '23514';
  end if;

  select r.status, r.expires_at
    into v_status, v_expires
  from public.buyer_requests r
  where r.id = v_request
  for update;

  if v_status is null or v_status <> 'open' or v_expires <= now() then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;

  perform private.assert_buyer_request_image_path(v_seller, new.storage_path);
  select count(*) into v_count
  from public.buyer_request_offer_images i
  where i.offer_id = new.offer_id;
  if v_count >= 10 then
    raise exception 'buyer_request_image_limit' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.buyer_request_media_after_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.enqueue_storage_cleanup(
    'buyer-request-images', old.storage_path, 'buyer_request_image_deleted');
  return null;
end
$$;

create trigger buyer_requests_10_validate
  before insert or update on public.buyer_requests
  for each row execute function private.buyer_requests_validate();

create trigger buyer_requests_20_updated_at
  before update on public.buyer_requests
  for each row execute function private.set_updated_at();

create trigger buyer_request_offers_10_validate
  before insert or update on public.buyer_request_offers
  for each row execute function private.buyer_request_offers_validate();

create trigger buyer_request_offers_20_updated_at
  before update on public.buyer_request_offers
  for each row execute function private.set_updated_at();

create trigger buyer_request_images_10_validate
  before insert on public.buyer_request_images
  for each row execute function private.buyer_request_images_validate();

create trigger buyer_request_images_after_delete
  after delete on public.buyer_request_images
  for each row execute function private.buyer_request_media_after_delete();

create trigger buyer_request_offer_images_10_validate
  before insert on public.buyer_request_offer_images
  for each row execute function private.buyer_request_offer_images_validate();

create trigger buyer_request_offer_images_after_delete
  after delete on public.buyer_request_offer_images
  for each row execute function private.buyer_request_media_after_delete();

-- ---------------------------------------------------------------------------
-- Buyer requests
-- ---------------------------------------------------------------------------

create function public.create_buyer_request(
  p_title text,
  p_description text,
  p_category_id uuid,
  p_expires_at timestamptz,
  p_subcategory_id uuid default null,
  p_max_budget_kwd numeric default null,
  p_condition public.listing_condition default null,
  p_client_request_id uuid default null,
  p_image_paths text[] default null
)
returns public.buyer_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_row public.buyer_requests;
  v_title text := btrim(p_title);
  v_description text := btrim(p_description);
  v_budget numeric(12, 3);
  v_path text;
  v_index integer := 0;
begin
  perform private.assert_active_user();

  if p_client_request_id is not null then
    select * into v_row
    from public.buyer_requests r
    where r.buyer_id = v_uid
      and r.client_request_id = p_client_request_id;
    if found then
      return v_row;
    end if;
  end if;

  if v_title is null or char_length(v_title) < 3 or char_length(v_title) > 120
     or v_description is null or char_length(v_description) < 1
     or char_length(v_description) > 5000 then
    raise exception 'invalid_buyer_request' using errcode = '23514';
  end if;
  if p_expires_at is null or p_expires_at <= now() then
    raise exception 'invalid_expires_at' using errcode = '23514';
  end if;
  if p_max_budget_kwd is not null then
    v_budget := round(p_max_budget_kwd, 3);
    if v_budget < 0 or v_budget > 999999999.999 then
      raise exception 'invalid_budget' using errcode = '23514';
    end if;
  end if;
  if p_image_paths is not null and cardinality(p_image_paths) > 10 then
    raise exception 'buyer_request_image_limit' using errcode = '23514';
  end if;
  perform private.assert_buyer_request_category(p_category_id, p_subcategory_id);
  perform private.enforce_rate_limit('buyer_request_create', 20, interval '1 hour');

  begin
    insert into public.buyer_requests (
      buyer_id, title, description, category_id, subcategory_id,
      max_budget_kwd, condition, expires_at, client_request_id
    ) values (
      v_uid, v_title, v_description, p_category_id, p_subcategory_id,
      v_budget, p_condition, p_expires_at, p_client_request_id
    )
    returning * into v_row;
  exception
    when unique_violation then
      if p_client_request_id is not null then
        select * into v_row
        from public.buyer_requests r
        where r.buyer_id = v_uid
          and r.client_request_id = p_client_request_id;
        if found then
          return v_row;
        end if;
      end if;
      raise;
  end;

  if p_image_paths is not null then
    foreach v_path in array p_image_paths loop
      insert into public.buyer_request_images (request_id, storage_path, sort_order)
      values (v_row.id, v_path, v_index);
      v_index := v_index + 1;
    end loop;
  end if;

  perform private.notify_buyer_request_sellers(v_row.id);
  return v_row;
end
$$;

create function public.list_my_buyer_requests(
  p_status text default null,
  p_limit integer default 20,
  p_offset integer default 0
)
returns setof public.buyer_requests
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
begin
  if p_status is not null and p_status not in ('open', 'closed', 'expired') then
    raise exception 'invalid_status' using errcode = '23514';
  end if;
  return query
  select r.*
  from public.buyer_requests r
  where r.buyer_id = v_uid
    and (p_status is null or r.status = p_status)
  order by r.created_at desc, r.id desc
  limit v_limit offset v_offset;
end
$$;

create function public.get_buyer_request(p_request_id uuid)
returns public.buyer_requests
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_row public.buyer_requests;
begin
  perform private.require_user();
  if p_request_id is null or not private.can_read_buyer_request(p_request_id) then
    raise exception 'buyer_request_not_found' using errcode = 'PT404';
  end if;
  select * into v_row
  from public.buyer_requests r
  where r.id = p_request_id;
  return v_row;
end
$$;

create function public.list_matching_buyer_requests(
  p_limit integer default 20,
  p_offset integer default 0
)
returns setof public.buyer_requests
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
begin
  perform private.assert_active_user();
  return query
  select r.*
  from public.buyer_requests r
  where r.status = 'open'
    and r.expires_at > now()
    and r.buyer_id is distinct from v_uid
    and private.seller_matches_buyer_request(v_uid, r.id)
    and not private.is_blocked_between(v_uid, r.buyer_id)
  order by r.created_at desc, r.id desc
  limit v_limit offset v_offset;
end
$$;

create function public.update_buyer_request(
  p_request_id uuid,
  p_title text,
  p_description text,
  p_category_id uuid,
  p_expires_at timestamptz,
  p_subcategory_id uuid default null,
  p_max_budget_kwd numeric default null,
  p_condition public.listing_condition default null
)
returns public.buyer_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_row public.buyer_requests;
  v_title text := btrim(p_title);
  v_description text := btrim(p_description);
  v_budget numeric(12, 3);
begin
  perform private.assert_active_user();
  select * into v_row
  from public.buyer_requests r
  where r.id = p_request_id
  for update;
  if not found or v_row.buyer_id <> v_uid then
    raise exception 'buyer_request_not_found' using errcode = 'PT404';
  end if;
  if v_row.status <> 'open' then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;
  if v_title is null or char_length(v_title) < 3 or char_length(v_title) > 120
     or v_description is null or char_length(v_description) < 1
     or char_length(v_description) > 5000 then
    raise exception 'invalid_buyer_request' using errcode = '23514';
  end if;
  if p_expires_at is null or p_expires_at <= now() then
    raise exception 'invalid_expires_at' using errcode = '23514';
  end if;
  if p_max_budget_kwd is not null then
    v_budget := round(p_max_budget_kwd, 3);
    if v_budget < 0 or v_budget > 999999999.999 then
      raise exception 'invalid_budget' using errcode = '23514';
    end if;
  end if;
  perform private.assert_buyer_request_category(p_category_id, p_subcategory_id);
  perform private.enforce_rate_limit('buyer_request_update', 40, interval '1 hour');

  update public.buyer_requests
  set title = v_title,
      description = v_description,
      category_id = p_category_id,
      subcategory_id = p_subcategory_id,
      max_budget_kwd = v_budget,
      condition = p_condition,
      expires_at = p_expires_at
  where id = p_request_id
  returning * into v_row;
  return v_row;
end
$$;

create function public.close_buyer_request(p_request_id uuid)
returns public.buyer_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_row public.buyer_requests;
  v_seller uuid;
begin
  perform private.assert_active_user();
  select * into v_row
  from public.buyer_requests r
  where r.id = p_request_id
  for update;
  if not found or v_row.buyer_id <> v_uid then
    raise exception 'buyer_request_not_found' using errcode = 'PT404';
  end if;
  if v_row.status <> 'open' then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;

  update public.buyer_requests
  set status = 'closed',
      closed_at = now(),
      closed_by = v_uid
  where id = p_request_id
  returning * into v_row;

  for v_seller in
    select distinct o.seller_id
    from public.buyer_request_offers o
    where o.request_id = p_request_id
      and o.status = 'pending'
      and not private.is_blocked_between(v_uid, o.seller_id)
  loop
    perform private.notify(
      v_seller,
      'buyer_request',
      'A Find It For Me request was closed',
      'تم إغلاق طلب دَوّر لي',
      v_row.title,
      v_row.title,
      jsonb_build_object('request_id', p_request_id, 'status', 'closed'),
      'buyer_request',
      p_request_id,
      'buyer_request_closed:' || p_request_id::text || ':' || v_seller::text
    );
  end loop;
  return v_row;
end
$$;

create function public.add_buyer_request_image(
  p_request_id uuid,
  p_storage_path text,
  p_sort_order integer default 0
)
returns public.buyer_request_images
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_row public.buyer_request_images;
  v_request public.buyer_requests;
begin
  perform private.assert_active_user();
  select * into v_request
  from public.buyer_requests r
  where r.id = p_request_id
  for update;
  if not found or v_request.buyer_id <> v_uid then
    raise exception 'buyer_request_not_found' using errcode = 'PT404';
  end if;
  if v_request.status <> 'open' or v_request.expires_at <= now() then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;
  if p_sort_order is null or p_sort_order < 0 or p_sort_order > 100 then
    raise exception 'invalid_image_path' using errcode = '23514';
  end if;
  insert into public.buyer_request_images (request_id, storage_path, sort_order)
  values (p_request_id, p_storage_path, p_sort_order)
  returning * into v_row;
  return v_row;
end
$$;

create function public.remove_buyer_request_image(p_image_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_buyer uuid;
  v_status text;
  v_expires timestamptz;
begin
  perform private.assert_active_user();
  select r.buyer_id, r.status, r.expires_at
    into v_buyer, v_status, v_expires
  from public.buyer_request_images i
  join public.buyer_requests r on r.id = i.request_id
  where i.id = p_image_id
  for update;
  if not found or v_buyer is distinct from v_uid then
    raise exception 'image_not_found' using errcode = 'PT404';
  end if;
  if v_status <> 'open' or v_expires <= now() then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;
  delete from public.buyer_request_images where id = p_image_id;
end
$$;

-- ---------------------------------------------------------------------------
-- Offers
-- ---------------------------------------------------------------------------

create function public.create_buyer_request_offer(
  p_request_id uuid,
  p_price_kwd numeric,
  p_title text default null,
  p_description text default null,
  p_message text default null,
  p_listing_id uuid default null,
  p_client_offer_id uuid default null,
  p_image_paths text[] default null
)
returns public.buyer_request_offers
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_request public.buyer_requests;
  v_offer public.buyer_request_offers;
  v_listing public.listings;
  v_title text := nullif(btrim(p_title), '');
  v_description text := btrim(coalesce(p_description, ''));
  v_message text := nullif(btrim(p_message), '');
  v_price numeric(12, 3);
  v_path text;
  v_index integer := 0;
begin
  perform private.assert_active_user();

  if p_client_offer_id is not null then
    select * into v_offer
    from public.buyer_request_offers o
    where o.seller_id = v_uid
      and o.client_offer_id = p_client_offer_id;
    if found then
      return v_offer;
    end if;
  end if;

  select * into v_request
  from public.buyer_requests r
  where r.id = p_request_id
  for update;
  if not found then
    raise exception 'buyer_request_not_found' using errcode = 'PT404';
  end if;
  if v_request.buyer_id = v_uid then
    raise exception 'cannot_offer_on_own_request' using errcode = '23514';
  end if;
  if private.is_blocked_between(v_uid, v_request.buyer_id) then
    raise exception 'user_blocked' using errcode = '42501';
  end if;
  if v_request.status <> 'open' then
    raise exception 'buyer_request_closed' using errcode = '23514';
  end if;
  if v_request.expires_at <= now() then
    raise exception 'buyer_request_expired' using errcode = '23514';
  end if;
  if not private.seller_matches_buyer_request(v_uid, p_request_id) then
    raise exception 'seller_not_eligible' using errcode = '42501';
  end if;

  if p_listing_id is not null then
    select * into v_listing
    from public.listings l
    where l.id = p_listing_id
      and l.owner_id = v_uid
      and l.status = 'active'
      and l.expires_at > now();
    if not found then
      raise exception 'invalid_listing' using errcode = '23514';
    end if;
    v_title := coalesce(v_title, v_listing.title);
    if v_description = '' then
      v_description := left(v_listing.description, 5000);
    end if;
  end if;

  if v_title is null or char_length(v_title) < 3 or char_length(v_title) > 120
     or char_length(v_description) > 5000
     or (v_message is not null and char_length(v_message) > 1000) then
    raise exception 'invalid_offer' using errcode = '23514';
  end if;
  if p_price_kwd is null then
    raise exception 'invalid_price' using errcode = '23514';
  end if;
  v_price := round(p_price_kwd, 3);
  if v_price < 0 or v_price > 999999999.999 then
    raise exception 'invalid_price' using errcode = '23514';
  end if;
  if p_image_paths is not null and cardinality(p_image_paths) > 10 then
    raise exception 'buyer_request_image_limit' using errcode = '23514';
  end if;
  if exists (
    select 1
    from public.buyer_request_offers o
    where o.request_id = p_request_id
      and o.seller_id = v_uid
      and o.status = 'pending'
  ) then
    raise exception 'offer_already_pending' using errcode = '23514';
  end if;

  perform private.enforce_rate_limit('buyer_request_offer', 40, interval '1 hour');

  begin
    insert into public.buyer_request_offers (
      request_id, seller_id, listing_id, price_kwd, title, description, message, client_offer_id
    ) values (
      p_request_id, v_uid, p_listing_id, v_price, v_title, v_description, v_message, p_client_offer_id
    )
    returning * into v_offer;
  exception
    when unique_violation then
      if p_client_offer_id is not null then
        select * into v_offer
        from public.buyer_request_offers o
        where o.seller_id = v_uid
          and o.client_offer_id = p_client_offer_id;
        if found then
          return v_offer;
        end if;
      end if;
      raise exception 'offer_already_pending' using errcode = '23514';
  end;

  if p_image_paths is not null then
    foreach v_path in array p_image_paths loop
      insert into public.buyer_request_offer_images (offer_id, storage_path, sort_order)
      values (v_offer.id, v_path, v_index);
      v_index := v_index + 1;
    end loop;
  end if;

  perform private.notify(
    v_request.buyer_id,
    'buyer_request_offer',
    'New offer on your request',
    'عرض جديد على طلبك',
    v_offer.title,
    v_offer.title,
    jsonb_build_object(
      'request_id', p_request_id,
      'offer_id', v_offer.id,
      'price_kwd', v_offer.price_kwd
    ),
    'buyer_request',
    p_request_id,
    'buyer_request_offer:' || v_offer.id::text
  );
  return v_offer;
end
$$;

create function public.list_buyer_request_offers(p_request_id uuid)
returns setof public.buyer_request_offers
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_buyer uuid;
begin
  if p_request_id is null or not private.can_read_buyer_request(p_request_id) then
    raise exception 'buyer_request_not_found' using errcode = 'PT404';
  end if;
  select r.buyer_id into v_buyer
  from public.buyer_requests r
  where r.id = p_request_id;

  return query
  select o.*
  from public.buyer_request_offers o
  where o.request_id = p_request_id
    and (
      private.is_admin()
      or v_buyer = v_uid
      or o.seller_id = v_uid
    )
  order by o.created_at desc, o.id desc;
end
$$;

create function private.set_buyer_request_offer_status(
  p_offer_id uuid,
  p_status text
)
returns public.buyer_request_offers
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_offer public.buyer_request_offers;
  v_request public.buyer_requests;
  v_title_en text;
  v_title_ar text;
  v_recipient uuid;
begin
  perform private.assert_active_user();
  if p_status not in ('accepted', 'rejected', 'withdrawn') then
    raise exception 'invalid_offer_status' using errcode = '23514';
  end if;

  select * into v_offer
  from public.buyer_request_offers o
  where o.id = p_offer_id
  for update;
  if not found then
    raise exception 'offer_not_found' using errcode = 'PT404';
  end if;
  select * into v_request
  from public.buyer_requests r
  where r.id = v_offer.request_id
  for update;

  if p_status = 'withdrawn' then
    if v_offer.seller_id <> v_uid then
      raise exception 'offer_not_found' using errcode = 'PT404';
    end if;
  elsif v_request.buyer_id <> v_uid then
    raise exception 'offer_not_found' using errcode = 'PT404';
  end if;

  if v_offer.status <> 'pending' then
    raise exception 'invalid_offer_status' using errcode = '23514';
  end if;
  if p_status = 'accepted' and (v_request.status <> 'open' or v_request.expires_at <= now()) then
    if v_request.status <> 'open' then
      raise exception 'buyer_request_closed' using errcode = '23514';
    end if;
    raise exception 'buyer_request_expired' using errcode = '23514';
  end if;

  update public.buyer_request_offers
  set status = p_status
  where id = p_offer_id
  returning * into v_offer;

  if p_status = 'withdrawn' then
    v_recipient := v_request.buyer_id;
    v_title_en := 'An offer was withdrawn';
    v_title_ar := 'تم سحب عرض';
  elsif p_status = 'accepted' then
    v_recipient := v_offer.seller_id;
    v_title_en := 'Your offer was accepted';
    v_title_ar := 'تم قبول عرضك';
  else
    v_recipient := v_offer.seller_id;
    v_title_en := 'Your offer was declined';
    v_title_ar := 'تم رفض عرضك';
  end if;

  if not private.is_blocked_between(v_request.buyer_id, v_offer.seller_id) then
    perform private.notify(
      v_recipient,
      'buyer_request_offer_status',
      v_title_en,
      v_title_ar,
      v_offer.title,
      v_offer.title,
      jsonb_build_object(
        'request_id', v_offer.request_id,
        'offer_id', v_offer.id,
        'status', p_status
      ),
      'buyer_request',
      v_offer.request_id,
      'buyer_request_offer_status:' || v_offer.id::text || ':' || p_status
    );
  end if;
  return v_offer;
end
$$;

create function public.accept_buyer_request_offer(p_offer_id uuid)
returns public.buyer_request_offers
language plpgsql
security definer
set search_path = ''
as $$
begin
  return private.set_buyer_request_offer_status(p_offer_id, 'accepted');
end
$$;

create function public.reject_buyer_request_offer(p_offer_id uuid)
returns public.buyer_request_offers
language plpgsql
security definer
set search_path = ''
as $$
begin
  return private.set_buyer_request_offer_status(p_offer_id, 'rejected');
end
$$;

create function public.withdraw_buyer_request_offer(p_offer_id uuid)
returns public.buyer_request_offers
language plpgsql
security definer
set search_path = ''
as $$
begin
  return private.set_buyer_request_offer_status(p_offer_id, 'withdrawn');
end
$$;

create function public.add_buyer_request_offer_image(
  p_offer_id uuid,
  p_storage_path text,
  p_sort_order integer default 0
)
returns public.buyer_request_offer_images
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_offer public.buyer_request_offers;
  v_row public.buyer_request_offer_images;
begin
  perform private.assert_active_user();
  select * into v_offer
  from public.buyer_request_offers o
  where o.id = p_offer_id
  for update;
  if not found or v_offer.seller_id <> v_uid then
    raise exception 'offer_not_found' using errcode = 'PT404';
  end if;
  if p_sort_order is null or p_sort_order < 0 or p_sort_order > 100 then
    raise exception 'invalid_image_path' using errcode = '23514';
  end if;
  insert into public.buyer_request_offer_images (offer_id, storage_path, sort_order)
  values (p_offer_id, p_storage_path, p_sort_order)
  returning * into v_row;
  return v_row;
end
$$;

create function public.remove_buyer_request_offer_image(p_image_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_seller uuid;
begin
  perform private.assert_active_user();
  select o.seller_id into v_seller
  from public.buyer_request_offer_images i
  join public.buyer_request_offers o on o.id = i.offer_id
  where i.id = p_image_id;
  if not found or v_seller is distinct from v_uid then
    raise exception 'image_not_found' using errcode = 'PT404';
  end if;
  delete from public.buyer_request_offer_images where id = p_image_id;
end
$$;

-- ---------------------------------------------------------------------------
-- Expiry
-- ---------------------------------------------------------------------------

create function private.expire_buyer_requests(p_batch integer default 1000)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer := 0;
  v_row record;
begin
  for v_row in
    with due as (
      select r.id
      from public.buyer_requests r
      where r.status = 'open'
        and r.expires_at <= now()
      order by r.expires_at
      limit least(greatest(coalesce(p_batch, 1000), 1), 5000)
      for update skip locked
    )
    update public.buyer_requests r
    set status = 'expired',
        closed_at = now()
    from due
    where r.id = due.id
    returning r.id
  loop
    v_count := v_count + 1;
  end loop;
  return v_count;
end
$$;

-- Daily housekeeping already runs in production. Expiring requests from it
-- covers databases where a second cron entry cannot be created.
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
  v_expired := private.delete_listings_past_publication_month(200);
  v_requests := private.expire_buyer_requests(1000);
  return jsonb_build_object(
    'rate_limits', v_rate,
    'view_dedupe', v_dedupe,
    'outbox', v_outbox,
    'storage_cleanup', v_cleanup,
    'expired_listings', v_expired,
    'buyer_requests', v_requests
  );
end
$$;

do $$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule private.expire_buyer_requests externally.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  execute $cron$
    select cron.schedule(
      'foursale-expire-buyer-requests',
      '*/15 * * * *',
      'select private.expire_buyer_requests(1000)'
    )
  $cron$;
end
$$;

-- ---------------------------------------------------------------------------
-- Storage
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'buyer-request-images',
  'buyer-request-images',
  true,
  8388608,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "4sale buyer request images read"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'buyer-request-images');

create policy "4sale buyer request images insert"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'buyer-request-images'
    and private.path_segment(name, 1) = (select auth.uid())::text
  );

create policy "4sale buyer request images update"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'buyer-request-images'
    and private.path_segment(name, 1) = (select auth.uid())::text
  )
  with check (
    bucket_id = 'buyer-request-images'
    and private.path_segment(name, 1) = (select auth.uid())::text
  );

create policy "4sale buyer request images delete"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'buyer-request-images'
    and private.path_segment(name, 1) = (select auth.uid())::text
  );

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.buyer_requests enable row level security;
alter table public.buyer_request_images enable row level security;
alter table public.buyer_request_offers enable row level security;
alter table public.buyer_request_offer_images enable row level security;

revoke all on public.buyer_requests from public, anon, authenticated;
revoke all on public.buyer_request_images from public, anon, authenticated;
revoke all on public.buyer_request_offers from public, anon, authenticated;
revoke all on public.buyer_request_offer_images from public, anon, authenticated;

grant select on public.buyer_requests to authenticated;
grant select on public.buyer_request_images to authenticated;
grant select on public.buyer_request_offers to authenticated;
grant select on public.buyer_request_offer_images to authenticated;

revoke all on sequence public.buyer_requests_request_number_seq from public, anon, authenticated;

create policy "buyer request readers"
  on public.buyer_requests for select
  to authenticated
  using (private.can_read_buyer_request(id));

create policy "buyer request image readers"
  on public.buyer_request_images for select
  to authenticated
  using (private.can_read_buyer_request(request_id));

create policy "buyer request offer readers"
  on public.buyer_request_offers for select
  to authenticated
  using (private.can_read_buyer_request_offer(id));

create policy "buyer request offer image readers"
  on public.buyer_request_offer_images for select
  to authenticated
  using (private.can_read_buyer_request_offer(offer_id));

revoke all on function private.listing_matches_buyer_request(uuid, public.listing_status, timestamptz, uuid, uuid)
  from public, anon, authenticated;
revoke all on function private.seller_matches_buyer_request(uuid, uuid)
  from public, anon, authenticated;
revoke all on function private.buyer_request_seller_ids(uuid)
  from public, anon, authenticated;
revoke all on function private.assert_buyer_request_category(uuid, uuid)
  from public, anon, authenticated;
revoke all on function private.assert_buyer_request_image_path(uuid, text)
  from public, anon, authenticated;
revoke all on function private.notify_buyer_request_sellers(uuid)
  from public, anon, authenticated;
revoke all on function private.buyer_requests_validate()
  from public, anon, authenticated;
revoke all on function private.buyer_request_offers_validate()
  from public, anon, authenticated;
revoke all on function private.buyer_request_images_validate()
  from public, anon, authenticated;
revoke all on function private.buyer_request_offer_images_validate()
  from public, anon, authenticated;
revoke all on function private.buyer_request_media_after_delete()
  from public, anon, authenticated;
revoke all on function private.expire_buyer_requests(integer)
  from public, anon, authenticated;
revoke all on function private.set_buyer_request_offer_status(uuid, text)
  from public, anon, authenticated;

revoke all on function private.can_read_buyer_request(uuid) from public, anon, authenticated;
revoke all on function private.can_read_buyer_request_offer(uuid) from public, anon, authenticated;
grant execute on function private.can_read_buyer_request(uuid) to authenticated;
grant execute on function private.can_read_buyer_request_offer(uuid) to authenticated;

grant execute on function private.buyer_requests_validate() to service_role;
grant execute on function private.buyer_request_offers_validate() to service_role;
grant execute on function private.buyer_request_images_validate() to service_role;
grant execute on function private.buyer_request_offer_images_validate() to service_role;
grant execute on function private.buyer_request_media_after_delete() to service_role;
grant execute on function private.expire_buyer_requests(integer) to service_role;

revoke all on function public.create_buyer_request(text, text, uuid, timestamptz, uuid, numeric, public.listing_condition, uuid, text[])
  from public, anon;
revoke all on function public.list_my_buyer_requests(text, integer, integer) from public, anon;
revoke all on function public.get_buyer_request(uuid) from public, anon;
revoke all on function public.list_matching_buyer_requests(integer, integer) from public, anon;
revoke all on function public.update_buyer_request(uuid, text, text, uuid, timestamptz, uuid, numeric, public.listing_condition)
  from public, anon;
revoke all on function public.close_buyer_request(uuid) from public, anon;
revoke all on function public.add_buyer_request_image(uuid, text, integer) from public, anon;
revoke all on function public.remove_buyer_request_image(uuid) from public, anon;
revoke all on function public.create_buyer_request_offer(uuid, numeric, text, text, text, uuid, uuid, text[])
  from public, anon;
revoke all on function public.list_buyer_request_offers(uuid) from public, anon;
revoke all on function public.accept_buyer_request_offer(uuid) from public, anon;
revoke all on function public.reject_buyer_request_offer(uuid) from public, anon;
revoke all on function public.withdraw_buyer_request_offer(uuid) from public, anon;
revoke all on function public.add_buyer_request_offer_image(uuid, text, integer) from public, anon;
revoke all on function public.remove_buyer_request_offer_image(uuid) from public, anon;

grant execute on function public.create_buyer_request(text, text, uuid, timestamptz, uuid, numeric, public.listing_condition, uuid, text[])
  to authenticated;
grant execute on function public.list_my_buyer_requests(text, integer, integer) to authenticated;
grant execute on function public.get_buyer_request(uuid) to authenticated;
grant execute on function public.list_matching_buyer_requests(integer, integer) to authenticated;
grant execute on function public.update_buyer_request(uuid, text, text, uuid, timestamptz, uuid, numeric, public.listing_condition)
  to authenticated;
grant execute on function public.close_buyer_request(uuid) to authenticated;
grant execute on function public.add_buyer_request_image(uuid, text, integer) to authenticated;
grant execute on function public.remove_buyer_request_image(uuid) to authenticated;
grant execute on function public.create_buyer_request_offer(uuid, numeric, text, text, text, uuid, uuid, text[])
  to authenticated;
grant execute on function public.list_buyer_request_offers(uuid) to authenticated;
grant execute on function public.accept_buyer_request_offer(uuid) to authenticated;
grant execute on function public.reject_buyer_request_offer(uuid) to authenticated;
grant execute on function public.withdraw_buyer_request_offer(uuid) to authenticated;
grant execute on function public.add_buyer_request_offer_image(uuid, text, integer) to authenticated;
grant execute on function public.remove_buyer_request_offer_image(uuid) to authenticated;

-- Authenticated clients refresh open screens when a request or offer changes.
-- RLS still decides which rows each subscriber can see.
do $$
declare
  v_table text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping Realtime setup.';
    return;
  end if;
  foreach v_table in array array[
    'buyer_requests',
    'buyer_request_offers'
  ] loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = v_table
    ) then
      execute format(
        'alter publication supabase_realtime add table public.%I',
        v_table
      );
    end if;
  end loop;
end
$$;
