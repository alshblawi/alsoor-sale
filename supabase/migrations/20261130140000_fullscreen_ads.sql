-- Remote full-screen ads. The app reads the live row after the splash, so a
-- campaign change does not need an App Store release. Only an administrator
-- can upload or edit a campaign. Visitors can read one eligible ad and
-- record an impression or a click.

create type public.fullscreen_ad_frequency as enum ('session', 'daily');

create table public.fullscreen_ads (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 1 and 120),
  image_path text not null check (image_path !~ '\.\.'),
  destination_url text check (
    destination_url is null or destination_url ~ '^https://[^\s]+$'
  ),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  priority integer not null default 0 check (priority between 0 and 1000),
  frequency public.fullscreen_ad_frequency not null default 'session',
  is_active boolean not null default true,
  created_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create index fullscreen_ads_live_idx
  on public.fullscreen_ads (priority desc, starts_at, ends_at)
  where is_active;

create table public.fullscreen_ad_daily_stats (
  ad_id uuid not null references public.fullscreen_ads (id) on delete cascade,
  day date not null,
  impressions bigint not null default 0 check (impressions >= 0),
  clicks bigint not null default 0 check (clicks >= 0),
  primary key (ad_id, day)
);

create table public.fullscreen_ad_user_views (
  user_id uuid not null,
  ad_id uuid not null references public.fullscreen_ads (id) on delete cascade,
  seen_on date not null,
  primary key (user_id, ad_id, seen_on)
);

create function private.fullscreen_ads_guard()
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

revoke all on function private.fullscreen_ads_guard() from public, anon, authenticated;

create trigger fullscreen_ads_10_guard
  before insert on public.fullscreen_ads
  for each row execute function private.fullscreen_ads_guard();
create trigger fullscreen_ads_20_protect
  before update on public.fullscreen_ads
  for each row execute function private.protect_columns('created_by', 'created_at');
create trigger fullscreen_ads_updated_at
  before update on public.fullscreen_ads
  for each row execute function private.set_updated_at();

-- One live campaign. Highest priority wins. Equal priorities rotate toward
-- the campaign with fewer impressions today. p_exclude carries campaigns
-- this visitor already saw for the configured frequency.
create function public.next_fullscreen_ad(p_exclude uuid[] default '{}')
returns table (
  id uuid,
  image_path text,
  destination_url text,
  frequency public.fullscreen_ad_frequency
)
language sql
stable
security definer
set search_path = ''
as $$
  with live as (
    select a.id, a.image_path, a.destination_url, a.frequency, a.priority
    from public.fullscreen_ads a
    where a.is_active
      and now() >= a.starts_at
      and now() < a.ends_at
      and not (a.id = any (coalesce(p_exclude, '{}')))
      and not (
        a.frequency = 'daily'
        and auth.uid() is not null
        and exists (
          select 1 from public.fullscreen_ad_user_views v
          where v.ad_id = a.id
            and v.user_id = auth.uid()
            and v.seen_on = current_date
        )
      )
  ),
  top as (
    select max(priority) as priority from live
  )
  select live.id, live.image_path, live.destination_url, live.frequency
  from live
  join top on live.priority = top.priority
  left join public.fullscreen_ad_daily_stats s
    on s.ad_id = live.id and s.day = current_date
  order by coalesce(s.impressions, 0), live.id
  limit 1
$$;

create function public.record_fullscreen_ad_event(p_ad_id uuid, p_event text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_frequency public.fullscreen_ad_frequency;
begin
  if p_event not in ('impression', 'click') then
    raise exception 'invalid_fullscreen_ad_event' using errcode = '22023';
  end if;
  select a.frequency into v_frequency
  from public.fullscreen_ads a
  where a.id = p_ad_id
    and a.is_active
    and now() >= a.starts_at
    and now() < a.ends_at;
  if not found then
    return;
  end if;
  perform private.enforce_rate_limit('fullscreen_ad_' || p_event, 120, interval '1 hour');
  insert into public.fullscreen_ad_daily_stats as s (ad_id, day, impressions, clicks)
  values (
    p_ad_id,
    current_date,
    case when p_event = 'impression' then 1 else 0 end,
    case when p_event = 'click' then 1 else 0 end
  )
  on conflict (ad_id, day) do update
    set impressions = s.impressions + excluded.impressions,
        clicks = s.clicks + excluded.clicks;
  if p_event = 'impression' and auth.uid() is not null and v_frequency = 'daily' then
    insert into public.fullscreen_ad_user_views (user_id, ad_id, seen_on)
    values (auth.uid(), p_ad_id, current_date)
    on conflict do nothing;
  end if;
end
$$;

alter table public.fullscreen_ads enable row level security;
alter table public.fullscreen_ad_daily_stats enable row level security;
alter table public.fullscreen_ad_user_views enable row level security;

revoke all on public.fullscreen_ads from anon, authenticated;
revoke all on public.fullscreen_ad_daily_stats from anon, authenticated;
revoke all on public.fullscreen_ad_user_views from anon, authenticated;

grant select on public.fullscreen_ads to authenticated;
grant insert (
  title, image_path, destination_url, starts_at, ends_at, priority, frequency, is_active
) on public.fullscreen_ads to authenticated;
grant update (
  title, image_path, destination_url, starts_at, ends_at, priority, frequency, is_active
) on public.fullscreen_ads to authenticated;
grant delete on public.fullscreen_ads to authenticated;
grant select on public.fullscreen_ad_daily_stats to authenticated;

create policy "admin reads fullscreen ads" on public.fullscreen_ads
  for select to authenticated
  using ((select private.is_admin()));
create policy "admin inserts fullscreen ads" on public.fullscreen_ads
  for insert to authenticated
  with check ((select private.is_admin()));
create policy "admin updates fullscreen ads" on public.fullscreen_ads
  for update to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));
create policy "admin deletes fullscreen ads" on public.fullscreen_ads
  for delete to authenticated
  using ((select private.is_admin()));
create policy "admin reads fullscreen ad stats" on public.fullscreen_ad_daily_stats
  for select to authenticated
  using ((select private.is_admin()));

revoke all on function public.next_fullscreen_ad(uuid[]) from public;
grant execute on function public.next_fullscreen_ad(uuid[]) to anon, authenticated;
revoke all on function public.record_fullscreen_ad_event(uuid, text) from public;
grant execute on function public.record_fullscreen_ad_event(uuid, text) to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'fullscreen-ads',
  'fullscreen-ads',
  true,
  8388608,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

drop policy if exists "4sale fullscreen ads read" on storage.objects;
create policy "4sale fullscreen ads read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'fullscreen-ads');
drop policy if exists "4sale fullscreen ads insert" on storage.objects;
drop policy if exists "4sale fullscreen ads update" on storage.objects;
drop policy if exists "4sale fullscreen ads delete" on storage.objects;
create policy "4sale fullscreen ads insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'fullscreen-ads' and (select private.is_admin()));
create policy "4sale fullscreen ads update" on storage.objects
  for update to authenticated
  using (bucket_id = 'fullscreen-ads' and (select private.is_admin()))
  with check (bucket_id = 'fullscreen-ads' and (select private.is_admin()));
create policy "4sale fullscreen ads delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'fullscreen-ads' and (select private.is_admin()));
