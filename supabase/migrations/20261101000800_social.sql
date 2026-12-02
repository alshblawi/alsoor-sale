-- forsale · 0800 · Favorites, following, saved searches and reviews

create type public.review_status as enum ('pending', 'published', 'hidden', 'rejected');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  listing_id uuid not null references public.listings (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, listing_id)
);

create index favorites_user_idx on public.favorites (user_id, created_at desc);
create index favorites_listing_idx on public.favorites (listing_id);

create table public.follows (
  id uuid primary key default gen_random_uuid(),
  follower_id uuid not null references public.profiles (id) on delete cascade,
  followed_user_id uuid references public.profiles (id) on delete cascade,
  followed_company_id uuid references public.companies (id) on delete cascade,
  created_at timestamptz not null default now(),
  check (num_nonnulls(followed_user_id, followed_company_id) = 1),
  check (follower_id is distinct from followed_user_id)
);

create unique index follows_user_key on public.follows (follower_id, followed_user_id)
  where followed_user_id is not null;
create unique index follows_company_key on public.follows (follower_id, followed_company_id)
  where followed_company_id is not null;
create index follows_followed_user_idx on public.follows (followed_user_id) where followed_user_id is not null;
create index follows_followed_company_idx on public.follows (followed_company_id) where followed_company_id is not null;

-- filters keys: category_id, country_id, city_id, district_id (uuid strings),
-- min_price, max_price (numbers, KWD), condition (listing_condition),
-- attributes (object, containment match).
create table public.saved_searches (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 80),
  query text check (char_length(query) <= 200),
  filters jsonb not null default '{}'::jsonb check (jsonb_typeof(filters) = 'object'),
  notify_new_listings boolean not null default true,
  last_notified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index saved_searches_user_idx on public.saved_searches (user_id);
create index saved_searches_alert_idx on public.saved_searches ((filters ->> 'category_id'), (filters ->> 'country_id'))
  where notify_new_listings;

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  reviewer_id uuid not null references public.profiles (id) on delete cascade,
  reviewed_user_id uuid references public.profiles (id) on delete cascade,
  reviewed_company_id uuid references public.companies (id) on delete cascade,
  listing_id uuid references public.listings (id) on delete set null,
  conversation_id uuid references public.conversations (id) on delete set null,
  rating smallint not null check (rating between 1 and 5),
  title text check (char_length(title) <= 120),
  body text check (char_length(body) <= 2000),
  status public.review_status not null default 'published',
  moderation_reason text check (char_length(moderation_reason) <= 1000),
  moderated_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (num_nonnulls(reviewed_user_id, reviewed_company_id) = 1),
  check (reviewer_id is distinct from reviewed_user_id)
);

create unique index reviews_user_key on public.reviews (reviewer_id, reviewed_user_id)
  where reviewed_user_id is not null;
create unique index reviews_company_key on public.reviews (reviewer_id, reviewed_company_id)
  where reviewed_company_id is not null;
create index reviews_user_published_idx on public.reviews (reviewed_user_id, created_at desc)
  where status = 'published';
create index reviews_company_published_idx on public.reviews (reviewed_company_id, created_at desc)
  where status = 'published';

-- ---------------------------------------------------------------------------
-- Favorites
-- ---------------------------------------------------------------------------

create function private.set_user_id_from_auth()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.user_id := auth.uid();
  end if;
  return new;
end
$$;

create function private.favorites_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
begin
  select l.owner_id into v_owner from public.listings l
  where l.id = new.listing_id and l.status in ('active', 'reserved') and l.expires_at > now();
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  if v_owner = new.user_id then
    raise exception 'cannot_favorite_own_listing' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('favorite_add', 200, interval '1 hour');
  if (select count(*) from public.favorites f where f.user_id = new.user_id) >= 500 then
    raise exception 'favorite_limit_reached' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.favorites_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    perform private.bump_listing_stat(new.listing_id, 'favorites', 1);
  else
    perform private.bump_listing_stat(old.listing_id, 'favorites', -1);
  end if;
  return null;
end
$$;

create trigger favorites_10_set_owner before insert on public.favorites
  for each row execute function private.set_user_id_from_auth();
create trigger favorites_20_validate before insert on public.favorites
  for each row execute function private.favorites_validate();
create trigger favorites_after_write after insert or delete on public.favorites
  for each row execute function private.favorites_after_write();

-- ---------------------------------------------------------------------------
-- Follows
-- ---------------------------------------------------------------------------

create function private.follows_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.follower_id := auth.uid();
  end if;
  return new;
end
$$;

create function private.follows_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.followed_user_id is not null and not private.is_active_user(new.followed_user_id) then
    raise exception 'user_not_available' using errcode = '23514';
  end if;
  if new.followed_company_id is not null and not exists (
    select 1 from public.companies c where c.id = new.followed_company_id and c.status = 'approved'
  ) then
    raise exception 'company_not_available' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('follow', 100, interval '1 hour');
  if (select count(*) from public.follows f where f.follower_id = new.follower_id) >= 1000 then
    raise exception 'follow_limit_reached' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.follows_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.follows := case when tg_op = 'INSERT' then new else old end;
  v_delta integer := case when tg_op = 'INSERT' then 1 else -1 end;
begin
  if v_row.followed_user_id is not null then
    update public.profiles set follower_count = greatest(0, follower_count + v_delta)
    where id = v_row.followed_user_id;
  else
    update public.companies set follower_count = greatest(0, follower_count + v_delta)
    where id = v_row.followed_company_id;
  end if;
  return null;
end
$$;

create trigger follows_10_guard before insert on public.follows
  for each row execute function private.follows_guard();
create trigger follows_20_validate before insert on public.follows
  for each row execute function private.follows_validate();
create trigger follows_after_write after insert or delete on public.follows
  for each row execute function private.follows_after_write();

-- ---------------------------------------------------------------------------
-- Saved searches
-- ---------------------------------------------------------------------------

create function private.saved_searches_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text;
begin
  for v_key in select jsonb_object_keys(new.filters) loop
    if v_key not in ('category_id', 'country_id', 'city_id', 'district_id',
                     'min_price', 'max_price', 'condition', 'attributes') then
      raise exception 'invalid_saved_search_filter' using errcode = '23514',
        detail = format('Unsupported filter "%s".', v_key);
    end if;
  end loop;
  if (new.filters ? 'category_id' and private.try_uuid(new.filters ->> 'category_id') is null)
     or (new.filters ? 'country_id' and private.try_uuid(new.filters ->> 'country_id') is null)
     or (new.filters ? 'city_id' and private.try_uuid(new.filters ->> 'city_id') is null)
     or (new.filters ? 'district_id' and private.try_uuid(new.filters ->> 'district_id') is null)
     or (new.filters ? 'min_price' and jsonb_typeof(new.filters -> 'min_price') <> 'number')
     or (new.filters ? 'max_price' and jsonb_typeof(new.filters -> 'max_price') <> 'number')
     or (new.filters ? 'attributes' and jsonb_typeof(new.filters -> 'attributes') <> 'object')
     or (new.filters ? 'condition' and (new.filters ->> 'condition') not in (
           select unnest(enum_range(null::public.listing_condition))::text)) then
    raise exception 'invalid_saved_search_filter' using errcode = '23514';
  end if;
  if tg_op = 'INSERT' and (select count(*) from public.saved_searches s where s.user_id = new.user_id) >= 20 then
    raise exception 'saved_search_limit_reached' using errcode = '23514';
  end if;
  return new;
end
$$;

create trigger saved_searches_10_set_owner before insert on public.saved_searches
  for each row execute function private.set_user_id_from_auth();
create trigger saved_searches_20_validate before insert or update on public.saved_searches
  for each row execute function private.saved_searches_validate();
create trigger saved_searches_updated_at before update on public.saved_searches
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------------
-- Reviews
-- ---------------------------------------------------------------------------

-- A review requires a conversation with the target in which both sides have
-- sent at least one message. Companies can only be reviewed by buyers.
create function private.has_qualifying_contact(
  p_reviewer uuid,
  p_user uuid,
  p_company uuid,
  p_conversation uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.conversations c
    where (p_conversation is null or c.id = p_conversation)
      and (
        (p_company is not null and c.company_id = p_company and c.buyer_id = p_reviewer)
        or (p_user is not null and c.company_id is null and (
              (c.buyer_id = p_reviewer and c.seller_id = p_user)
              or (c.seller_id = p_reviewer and c.buyer_id = p_user)))
      )
      and exists (select 1 from public.messages m
                  where m.conversation_id = c.id and m.sender_id = p_reviewer and m.deleted_at is null)
      and exists (select 1 from public.messages m
                  where m.conversation_id = c.id and m.sender_id is not null
                    and m.sender_id <> p_reviewer and m.deleted_at is null)
  )
$$;

create function private.reviews_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.reviewer_id := auth.uid();
    new.status := 'published';
    new.moderation_reason := null;
    new.moderated_at := null;
  end if;
  return new;
end
$$;

create function private.reviews_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_active_user(new.reviewer_id);
  perform private.enforce_rate_limit('review_create', 10, interval '1 day');
  if new.reviewed_user_id = new.reviewer_id then
    raise exception 'cannot_review_self' using errcode = '23514';
  end if;
  if new.reviewed_company_id is not null and exists (
    select 1 from public.company_members m
    where m.company_id = new.reviewed_company_id and m.user_id = new.reviewer_id and m.status = 'active'
  ) then
    raise exception 'cannot_review_own_company' using errcode = '23514';
  end if;
  if exists (
    select 1 from public.reviews r
    where r.reviewer_id = new.reviewer_id
      and (r.reviewed_user_id = new.reviewed_user_id or r.reviewed_company_id = new.reviewed_company_id)
  ) then
    raise exception 'already_reviewed' using errcode = '23505';
  end if;
  if not private.has_qualifying_contact(new.reviewer_id, new.reviewed_user_id,
                                        new.reviewed_company_id, new.conversation_id) then
    raise exception 'review_requires_prior_contact' using errcode = '23514',
      detail = 'You can review a seller after exchanging messages with them.';
  end if;
  return new;
end
$$;

create function private.refresh_rating(p_user_id uuid, p_company_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_user_id is not null then
    update public.profiles p
    set rating_avg = coalesce(s.avg, 0), rating_count = coalesce(s.cnt, 0)
    from (select round(avg(r.rating)::numeric, 2) as avg, count(*)::integer as cnt
          from public.reviews r
          where r.reviewed_user_id = p_user_id and r.status = 'published') s
    where p.id = p_user_id;
  end if;
  if p_company_id is not null then
    update public.companies c
    set rating_avg = coalesce(s.avg, 0), rating_count = coalesce(s.cnt, 0)
    from (select round(avg(r.rating)::numeric, 2) as avg, count(*)::integer as cnt
          from public.reviews r
          where r.reviewed_company_id = p_company_id and r.status = 'published') s
    where c.id = p_company_id;
  end if;
end
$$;

create function private.reviews_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_target uuid;
begin
  if tg_op = 'DELETE' then
    perform private.refresh_rating(old.reviewed_user_id, old.reviewed_company_id);
    return null;
  end if;
  perform private.refresh_rating(new.reviewed_user_id, new.reviewed_company_id);
  if tg_op = 'INSERT' then
    v_target := coalesce(new.reviewed_user_id,
      (select c.owner_id from public.companies c where c.id = new.reviewed_company_id));
    perform private.notify(v_target, 'review_received', 'You received a new review', 'لديك تقييم جديد',
      p_data => jsonb_build_object('review_id', new.id, 'rating', new.rating),
      p_entity_type => 'review', p_entity_id => new.id);
  end if;
  return null;
end
$$;

create trigger reviews_10_client_guard before insert on public.reviews
  for each row execute function private.reviews_client_guard();
create trigger reviews_20_protect_columns before update on public.reviews
  for each row execute function private.protect_columns(
    'reviewer_id', 'reviewed_user_id', 'reviewed_company_id', 'listing_id', 'conversation_id',
    'status', 'moderation_reason', 'moderated_at', 'created_at');
create trigger reviews_30_validate before insert on public.reviews
  for each row execute function private.reviews_validate();
create trigger reviews_40_updated_at before update on public.reviews
  for each row execute function private.set_updated_at();
create trigger reviews_after_write after insert or update or delete on public.reviews
  for each row execute function private.reviews_after_write();

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.favorites enable row level security;
alter table public.follows enable row level security;
alter table public.saved_searches enable row level security;
alter table public.reviews enable row level security;

revoke all on public.favorites, public.follows, public.saved_searches, public.reviews from anon, authenticated;

grant select, delete on public.favorites to authenticated;
grant insert (listing_id) on public.favorites to authenticated;
grant select, delete on public.follows to authenticated;
grant insert (followed_user_id, followed_company_id) on public.follows to authenticated;
grant select, delete on public.saved_searches to authenticated;
grant insert (name, query, filters, notify_new_listings) on public.saved_searches to authenticated;
grant update (name, query, filters, notify_new_listings) on public.saved_searches to authenticated;
grant select on public.reviews to anon, authenticated;
grant insert (reviewed_user_id, reviewed_company_id, listing_id, conversation_id, rating, title, body)
  on public.reviews to authenticated;
grant update (rating, title, body) on public.reviews to authenticated;
grant delete on public.reviews to authenticated;

create policy "users read own favorites" on public.favorites for select
  to authenticated using (user_id = (select auth.uid()));
create policy "users add favorites" on public.favorites for insert
  to authenticated with check (user_id = (select auth.uid()));
create policy "users remove favorites" on public.favorites for delete
  to authenticated using (user_id = (select auth.uid()));

create policy "follow relationships visible to the parties" on public.follows for select
  to authenticated
  using (follower_id = (select auth.uid())
         or followed_user_id = (select auth.uid())
         or (followed_company_id is not null and private.has_company_permission(followed_company_id, 'view_analytics'))
         or (select private.is_admin()));
create policy "users follow" on public.follows for insert
  to authenticated with check (follower_id = (select auth.uid()));
create policy "users unfollow" on public.follows for delete
  to authenticated using (follower_id = (select auth.uid()));

create policy "users manage saved searches" on public.saved_searches for all
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "published reviews are public" on public.reviews for select
  to anon, authenticated
  using (status = 'published' or reviewer_id = (select auth.uid()) or (select private.is_admin()));
create policy "users write reviews" on public.reviews for insert
  to authenticated with check (reviewer_id = (select auth.uid()));
create policy "reviewers edit visible reviews" on public.reviews for update
  to authenticated
  using (reviewer_id = (select auth.uid()) and status in ('published', 'pending'))
  with check (reviewer_id = (select auth.uid()));
create policy "reviewers delete reviews" on public.reviews for delete
  to authenticated using (reviewer_id = (select auth.uid()));
