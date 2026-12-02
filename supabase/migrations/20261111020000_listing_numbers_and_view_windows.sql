-- Public listing numbers and a rolling 24-hour view window.
--
-- Not deployed. Apply once, in the Supabase SQL editor, after review.
-- Existing listing ids, created_at, published_at, ownership, photos, and
-- view totals are not updated. The number backfill disables user triggers
-- so validation, updated_at, price history, and notifications do not run.
--
-- The local test runner commits each statement on its own, so this file
-- opens one transaction. Run the whole file together.

begin;

-- ---------------------------------------------------------------------------
-- Preflight. Abort before any change when the live schema does not match
-- the objects this file replaces.
-- ---------------------------------------------------------------------------

do $$
declare
  v_pk text;
  v_type text;
  v_duplicates boolean;
begin
  if to_regclass('public.listings') is null then
    raise exception 'public.listings is missing';
  end if;
  if to_regclass('private.listing_view_dedupe') is null then
    raise exception 'private.listing_view_dedupe is missing';
  end if;
  if to_regprocedure('public.record_listing_view(uuid, text)') is null then
    raise exception 'public.record_listing_view(uuid, text) is missing';
  end if;
  if to_regprocedure('private.listing_viewer_key(text)') is null then
    raise exception 'private.listing_viewer_key(text) is missing';
  end if;
  if to_regprocedure('private.bump_listing_stat(uuid, text, integer)') is null then
    raise exception 'private.bump_listing_stat(uuid, text, integer) is missing';
  end if;

  select string_agg(a.attname, ',' order by k.ord)
    into v_pk
  from pg_constraint c
  join lateral unnest(c.conkey) with ordinality as k(attnum, ord) on true
  join pg_attribute a
    on a.attrelid = c.conrelid
   and a.attnum = k.attnum
  where c.conrelid = 'private.listing_view_dedupe'::regclass
    and c.contype = 'p';
  if v_pk is distinct from 'listing_id,viewer_key,day' then
    raise exception
      'listing_view_dedupe primary key is %, expected listing_id,viewer_key,day',
      coalesce(v_pk, '<none>');
  end if;

  select data_type into v_type
  from information_schema.columns
  where table_schema = 'public'
    and table_name = 'listings'
    and column_name = 'listing_number';
  if v_type is not null and v_type <> 'bigint' then
    raise exception 'listings.listing_number has type %, expected bigint', v_type;
  end if;
  -- Planned only when the column is already present. A static query would
  -- fail on the first apply, before the column is added.
  if v_type is not null then
    execute $dup$
      select exists (
        select 1
        from public.listings
        group by listing_number
        having listing_number is not null and count(*) > 1
      )
    $dup$ into v_duplicates;
    if v_duplicates then
      raise exception 'duplicate listing_number values already exist';
    end if;
  end if;
end
$$;

lock table public.listings in share row exclusive mode;

create sequence if not exists public.listing_public_number_seq as bigint;

alter table public.listings
  add column if not exists listing_number bigint;

-- User triggers would rewrite updated_at and could reject historical rows.
alter table public.listings disable trigger user;

-- New numbers start at the later of the next sequence value and one past the
-- highest number still stored. A deleted high number stays retired because
-- the sequence has already moved past it.
do $$
declare
  v_next bigint;
  v_start bigint;
begin
  select case when is_called then last_value + 1 else last_value end
    into v_next
  from public.listing_public_number_seq;
  select greatest(v_next, coalesce(max(listing_number), 0) + 1)
    into v_start
  from public.listings;

  update public.listings as listing
  set listing_number = numbered.assigned_number
  from (
    select
      id,
      v_start + row_number() over (order by created_at asc, id asc) - 1
        as assigned_number
    from public.listings
    where listing_number is null
  ) as numbered
  where listing.id = numbered.id
    and listing.listing_number is null;
end
$$;

alter table public.listings enable trigger user;

-- One forward step. No setval at all when the sequence is already at or
-- beyond the next safe number, so a deleted listing cannot pull it backward.
create or replace function private.sync_listing_public_number_seq()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_max bigint;
  v_last bigint;
  v_called boolean;
  v_next bigint;
  v_needed bigint;
begin
  select max(listing_number) into v_max from public.listings;
  select last_value, is_called into v_last, v_called
  from public.listing_public_number_seq;
  v_next := case when v_called then v_last + 1 else v_last end;
  v_needed := greatest(coalesce(v_max, 0) + 1, v_next);
  if v_needed > v_next then
    perform setval('public.listing_public_number_seq', v_needed, false);
  end if;
end
$$;

revoke all on function private.sync_listing_public_number_seq()
  from public, anon, authenticated, service_role;

select private.sync_listing_public_number_seq();

alter table public.listings
  alter column listing_number set not null;

create unique index if not exists listings_listing_number_key
  on public.listings (listing_number);

comment on column public.listings.listing_number is
  'Permanent public listing number. Assigned once, never reused, and not changed by edits or category moves.';

revoke all on sequence public.listing_public_number_seq
  from public, anon, authenticated, service_role;

-- current_user inside this security-definer function is the owner, so the
-- caller's SET ROLE is read from the role GUC. A client-supplied number is
-- discarded. A privileged insert that omits the number still receives one.
create or replace function private.assign_listing_number()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text := current_setting('role', true);
begin
  if tg_op = 'INSERT' then
    if new.listing_number is null
       or v_role in ('anon', 'authenticated')
       or session_user in ('anon', 'authenticated') then
      new.listing_number := nextval('public.listing_public_number_seq');
    end if;
    return new;
  end if;
  if new.listing_number is distinct from old.listing_number then
    raise exception 'listing_number_is_permanent'
      using errcode = '42501',
            detail = 'A listing number cannot be changed or reused.';
  end if;
  return new;
end
$$;

revoke all on function private.assign_listing_number()
  from public, anon, authenticated, service_role;

drop trigger if exists listings_15_assign_number on public.listings;
create trigger listings_15_assign_number
  before insert or update on public.listings
  for each row execute function private.assign_listing_number();

-- Runs after listings_15. Client updates that do not name listing_number
-- leave it unchanged; naming it is already rejected by the column grant.
drop trigger if exists listings_20_protect_columns on public.listings;
create trigger listings_20_protect_columns
  before update on public.listings
  for each row execute function private.protect_columns(
    'id', 'owner_id', 'company_id', 'status', 'published_at', 'ranked_at', 'expires_at',
    'last_renewed_at', 'renewal_count', 'status_changed_at', 'sold_at', 'removed_at',
    'edited_at', 'fraud_status', 'fraud_score', 'moderation_reason', 'created_at',
    'listing_number');

alter table private.listing_view_dedupe
  add column if not exists recorded_at timestamptz;

-- Existing rows keep their calendar day. The production database TimeZone is
-- UTC, and current_date was stored in that zone, so the day is read as UTC
-- even if the SQL editor session uses another zone. The result is the end of
-- that UTC day, capped at now(), so today's rows are not stored in the future.
-- This does not change listing_stats. A view already counted stays inside the
-- window until 24 hours after that timestamp. Older days can count again once
-- that interval has passed. Share and contact rows receive the same timestamp
-- default and keep their own viewer_key prefix.
update private.listing_view_dedupe
set recorded_at = least(
  now(),
  (((day + 1)::timestamp - interval '1 microsecond') at time zone 'UTC')
)
where recorded_at is null;

alter table private.listing_view_dedupe
  alter column recorded_at set default now();

alter table private.listing_view_dedupe
  alter column recorded_at set not null;

create index if not exists listing_view_dedupe_recent_idx
  on private.listing_view_dedupe (listing_id, viewer_key, recorded_at desc);

-- One counted view per viewer per listing inside a rolling 24-hour window.
-- The primary key is still (listing_id, viewer_key, day). A new calendar day
-- does not count when yesterday's recorded_at is less than 24 hours old.
-- The advisory lock serializes overlapping calls for the same viewer.
-- Owner opens are ignored. Drafts, expired, removed, suspended, and sold
-- listings outside the public 30-day window are ignored.
create or replace function public.record_listing_view(
  p_listing_id uuid,
  p_session_id text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := private.listing_viewer_key(p_session_id);
  v_owner uuid;
  v_viewer text;
  v_counted integer;
begin
  if v_key is null then
    return;
  end if;
  select l.owner_id into v_owner
  from public.listings l
  where l.id = p_listing_id
    and (
      (l.status in ('active', 'reserved') and l.expires_at > now())
      or (l.status = 'sold' and l.sold_at > now() - interval '30 days')
    );
  if not found or v_owner is not distinct from auth.uid() then
    return;
  end if;

  v_viewer := 'view:' || v_key;
  perform pg_advisory_xact_lock(
    hashtextextended(p_listing_id::text || ':' || v_viewer, 0)
  );

  if exists (
    select 1
    from private.listing_view_dedupe d
    where d.listing_id = p_listing_id
      and d.viewer_key = v_viewer
      and d.recorded_at > now() - interval '24 hours'
  ) then
    return;
  end if;

  with changed as (
    insert into private.listing_view_dedupe as saved
      (listing_id, viewer_key, day, recorded_at)
    values (p_listing_id, v_viewer, current_date, now())
    on conflict (listing_id, viewer_key, day) do update
      set recorded_at = excluded.recorded_at
      where saved.recorded_at <= now() - interval '24 hours'
    returning listing_id
  )
  select count(*)::integer into v_counted from changed;

  if v_counted > 0 then
    perform private.bump_listing_stat(p_listing_id, 'views', 1);
  end if;
end
$$;

grant execute on function public.record_listing_view(uuid, text)
  to anon, authenticated;

commit;
