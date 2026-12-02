-- forsale · 1200 · Banners
-- Admin-managed image banners with placement, country/category/language
-- targeting, scheduling, manual ordering and priority, rotation metadata,
-- and aggregated impression / click analytics (CTR).

create type public.banner_placement as enum (
  'home_top', 'home_inline', 'categories_top', 'category_top', 'listing_detail', 'search_results'
);
create type public.banner_link_type as enum ('none', 'listing', 'category', 'company', 'url');

create table public.banners (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 1 and 120),
  -- Object paths in the public `banner-images` bucket.
  image_path_en text not null check (image_path_en !~ '\.\.'),
  image_path_ar text check (image_path_ar !~ '\.\.'),
  alt_text_en text check (char_length(alt_text_en) <= 200),
  alt_text_ar text check (char_length(alt_text_ar) <= 200),
  link_type public.banner_link_type not null default 'none',
  link_value text check (char_length(link_value) <= 500),
  placement public.banner_placement not null,
  target_country_ids uuid[] not null default '{}',
  target_category_ids uuid[] not null default '{}',
  target_language text check (target_language in ('ar', 'en')),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  priority integer not null default 0 check (priority between 0 and 1000),
  sort_order integer not null default 0,
  rotation_weight smallint not null default 1 check (rotation_weight between 1 and 100),
  rotation_interval_seconds smallint not null default 6 check (rotation_interval_seconds between 3 and 60),
  is_active boolean not null default true,
  created_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at > starts_at),
  check ((link_type = 'none') = (link_value is null)),
  check (link_type <> 'url' or link_value ~ '^https://[^\s]+$'),
  check (link_type not in ('listing', 'category', 'company')
         or link_value ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')
);

create index banners_live_idx on public.banners (placement, priority desc, sort_order, starts_at, ends_at)
  where is_active;

create table public.banner_daily_stats (
  id uuid primary key default gen_random_uuid(),
  banner_id uuid not null references public.banners (id) on delete cascade,
  day date not null,
  impressions bigint not null default 0 check (impressions >= 0),
  clicks bigint not null default 0 check (clicks >= 0),
  unique (banner_id, day)
);

create function private.banners_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') and tg_op = 'INSERT' then
    new.created_by := auth.uid();
  end if;
  return new;
end
$$;

create trigger banners_10_guard before insert on public.banners
  for each row execute function private.banners_guard();
create trigger banners_20_protect before update on public.banners
  for each row execute function private.protect_columns('created_by', 'created_at');
create trigger banners_updated_at before update on public.banners
  for each row execute function private.set_updated_at();

-- Live banners for a placement, ordered by priority then manual order.
-- Clients rotate through the result using rotation_weight and
-- rotation_interval_seconds. SECURITY INVOKER (RLS applies).
create function public.get_banners(
  p_placement public.banner_placement,
  p_country_id uuid default null,
  p_category_id uuid default null,
  p_language text default null
)
returns setof public.banners
language sql
stable
set search_path = ''
as $$
  select b.*
  from public.banners b
  where b.placement = p_placement
    and b.is_active
    and now() >= b.starts_at and now() < b.ends_at
    and (cardinality(b.target_country_ids) = 0 or p_country_id = any (b.target_country_ids))
    and (cardinality(b.target_category_ids) = 0 or p_category_id = any (b.target_category_ids))
    and (b.target_language is null or b.target_language = p_language)
  order by b.priority desc, b.sort_order, b.starts_at
  limit 20
$$;

-- Counts an impression or click for a live banner. Anonymous traffic cannot
-- be rate-limited in the database; protect these endpoints at the edge.
create function public.record_banner_event(p_banner_id uuid, p_event text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_event not in ('impression', 'click') then
    raise exception 'invalid_banner_event' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.banners b
    where b.id = p_banner_id and b.is_active and now() >= b.starts_at and now() < b.ends_at
  ) then
    return;
  end if;
  perform private.enforce_rate_limit('banner_' || p_event, 600, interval '1 hour');
  insert into public.banner_daily_stats as s (banner_id, day, impressions, clicks)
  values (p_banner_id, current_date,
          case when p_event = 'impression' then 1 else 0 end,
          case when p_event = 'click' then 1 else 0 end)
  on conflict (banner_id, day) do update
    set impressions = s.impressions + excluded.impressions,
        clicks = s.clicks + excluded.clicks;
end
$$;

-- Admin analytics: impressions, clicks and CTR per banner over a date range.
create function public.admin_banner_performance(p_from date, p_to date)
returns table (banner_id uuid, title text, impressions bigint, clicks bigint, ctr numeric)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return query
    select b.id, b.title, coalesce(sum(s.impressions), 0)::bigint, coalesce(sum(s.clicks), 0)::bigint,
           case when coalesce(sum(s.impressions), 0) = 0 then 0
                else round(sum(s.clicks)::numeric * 100 / sum(s.impressions), 2) end
    from public.banners b
    left join public.banner_daily_stats s
      on s.banner_id = b.id and s.day between p_from and p_to
    group by b.id, b.title
    order by 3 desc;
end
$$;

alter table public.banners enable row level security;
alter table public.banner_daily_stats enable row level security;

revoke all on public.banners, public.banner_daily_stats from anon, authenticated;
grant select on public.banners to anon, authenticated;
grant insert (title, image_path_en, image_path_ar, alt_text_en, alt_text_ar, link_type, link_value, placement,
              target_country_ids, target_category_ids, target_language, starts_at, ends_at, priority,
              sort_order, rotation_weight, rotation_interval_seconds, is_active)
  on public.banners to authenticated;
grant update (title, image_path_en, image_path_ar, alt_text_en, alt_text_ar, link_type, link_value, placement,
              target_country_ids, target_category_ids, target_language, starts_at, ends_at, priority,
              sort_order, rotation_weight, rotation_interval_seconds, is_active)
  on public.banners to authenticated;
grant delete on public.banners to authenticated;
grant select on public.banner_daily_stats to authenticated;

create policy "live banners are public" on public.banners for select
  to anon, authenticated
  using ((is_active and now() >= starts_at and now() < ends_at) or (select private.is_admin()));
create policy "admin manages banners" on public.banners for all
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "admin reads banner stats" on public.banner_daily_stats for select
  to authenticated using ((select private.is_admin()));
