-- Local only. Not deployed.
-- Permanent public user numbers, administrator user search, pending-section
-- counts, and statistics. Does not change listing numbers, auth ids, stories,
-- verification wording, or existing rows except to fill a null user number.
-- A deleted account's number is never issued again.

begin;

do $$
declare
  v_type text;
  v_duplicates boolean;
begin
  if to_regclass('public.profiles') is null then
    raise exception 'public.profiles is missing';
  end if;
  select data_type into v_type
  from information_schema.columns
  where table_schema = 'public'
    and table_name = 'profiles'
    and column_name = 'user_number';
  if v_type is not null and v_type <> 'bigint' then
    raise exception 'profiles.user_number has type %, expected bigint', v_type;
  end if;
  if v_type is not null then
    execute $dup$
      select exists (
        select 1
        from public.profiles
        group by user_number
        having user_number is not null and count(*) > 1
      )
    $dup$ into v_duplicates;
    if v_duplicates then
      raise exception 'duplicate user_number values already exist';
    end if;
  end if;
end
$$;

lock table public.profiles in share row exclusive mode;

create sequence if not exists public.user_public_number_seq as bigint;

alter table public.profiles
  add column if not exists user_number bigint;

alter table public.profiles disable trigger user;

do $$
declare
  v_next bigint;
  v_start bigint;
begin
  select case when is_called then last_value + 1 else last_value end
    into v_next
  from public.user_public_number_seq;
  select greatest(v_next, coalesce(max(user_number), 0) + 1)
    into v_start
  from public.profiles;

  update public.profiles as profile
  set user_number = numbered.assigned_number
  from (
    select
      id,
      v_start + row_number() over (order by created_at asc, id asc) - 1
        as assigned_number
    from public.profiles
    where user_number is null
  ) as numbered
  where profile.id = numbered.id
    and profile.user_number is null;
end
$$;

alter table public.profiles enable trigger user;

create or replace function private.sync_user_public_number_seq()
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
  select max(user_number) into v_max from public.profiles;
  select last_value, is_called into v_last, v_called
  from public.user_public_number_seq;
  v_next := case when v_called then v_last + 1 else v_last end;
  v_needed := greatest(coalesce(v_max, 0) + 1, v_next);
  if v_needed > v_next then
    perform setval('public.user_public_number_seq', v_needed, false);
  end if;
end
$$;

revoke all on function private.sync_user_public_number_seq()
  from public, anon, authenticated, service_role;

select private.sync_user_public_number_seq();

alter table public.profiles
  alter column user_number set not null;

create unique index if not exists profiles_user_number_key
  on public.profiles (user_number);

comment on column public.profiles.user_number is
  'Permanent public user number. Assigned once, never reused, and separate from listing numbers and auth ids.';

revoke all on sequence public.user_public_number_seq
  from public, anon, authenticated, service_role;

revoke insert (user_number), update (user_number)
  on public.profiles from public, anon, authenticated;

-- The function owner assigns the number. A client-supplied value is discarded.
create or replace function private.assign_user_number()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text := current_setting('role', true);
begin
  if tg_op = 'INSERT' then
    if new.user_number is null
       or v_role in ('anon', 'authenticated')
       or session_user in ('anon', 'authenticated') then
      new.user_number := nextval('public.user_public_number_seq');
    end if;
    return new;
  end if;
  if new.user_number is distinct from old.user_number then
    raise exception 'user_number_is_permanent'
      using errcode = '42501',
            detail = 'A user number cannot be changed or reused.';
  end if;
  return new;
end
$$;

revoke all on function private.assign_user_number()
  from public, anon, authenticated, service_role;

drop trigger if exists profiles_15_assign_number on public.profiles;
create trigger profiles_15_assign_number
  before insert or update on public.profiles
  for each row execute function private.assign_user_number();

drop trigger if exists profiles_protect_columns on public.profiles;
create trigger profiles_protect_columns before update on public.profiles
  for each row execute function private.protect_columns(
    'id', 'status', 'suspended_until', 'is_verified', 'rating_avg', 'rating_count',
    'follower_count', 'created_at', 'user_number');

-- The designated support account. Same rules as the official account, so the
-- profile label does not depend on a hardcoded email.
create or replace function public.support_recipient_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select a.user_id
  from private.admin_users a
  join public.profiles p on p.id = a.user_id
  join auth.users u on u.id = a.user_id
  where a.support_recipient
    and p.status = 'active'
    and p.is_verified
    and (p.suspended_until is null or p.suspended_until <= now())
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
  order by a.created_at
  limit 1
$$;

revoke all on function public.support_recipient_id()
  from public, anon, authenticated;
grant execute on function public.support_recipient_id() to anon, authenticated;

create or replace function public.admin_search_users(
  p_query text default '',
  p_account_type text default null,
  p_verified boolean default null,
  p_status text default null,
  p_limit integer default 20,
  p_offset integer default 0
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_query text := btrim(coalesce(p_query, ''));
  v_like text;
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 40);
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_total integer;
  v_matched integer;
  v_users jsonb;
begin
  perform private.assert_admin();
  if p_account_type is not null and p_account_type not in ('personal', 'company') then
    raise exception 'invalid_user_filter' using errcode = '22023';
  end if;
  if p_status is not null and p_status not in ('active', 'suspended', 'banned') then
    raise exception 'invalid_user_filter' using errcode = '22023';
  end if;
  v_like := '%' || replace(replace(replace(v_query, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  select count(*)::integer into v_total from public.profiles;
  select count(*)::integer into v_matched
  from public.profiles p
  where (p_account_type is null or p.account_type::text = p_account_type)
    and (p_verified is null or p.is_verified = p_verified)
    and (p_status is null or p.status::text = p_status)
    and (
      v_query = ''
      or p.display_name ilike v_like escape '\'
      or coalesce(p.username, '') ilike v_like escape '\'
      or p.user_number::text = v_query
    );
  select coalesce(jsonb_agg(to_jsonb(picked) order by picked.display_name, picked.id), '[]'::jsonb)
    into v_users
  from (
    select
      p.id,
      p.display_name,
      p.username,
      p.user_number,
      p.account_type,
      p.status,
      p.is_verified,
      p.avatar_path
    from public.profiles p
    where (p_account_type is null or p.account_type::text = p_account_type)
      and (p_verified is null or p.is_verified = p_verified)
      and (p_status is null or p.status::text = p_status)
      and (
        v_query = ''
        or p.display_name ilike v_like escape '\'
        or coalesce(p.username, '') ilike v_like escape '\'
        or p.user_number::text = v_query
      )
    order by p.display_name, p.id
    limit v_limit
    offset v_offset
  ) as picked;
  return jsonb_build_object('total', v_total, 'matched', v_matched, 'users', v_users);
end
$$;

revoke all on function public.admin_search_users(text, text, boolean, text, integer, integer)
  from public, anon, authenticated;
grant execute on function public.admin_search_users(text, text, boolean, text, integer, integer)
  to authenticated;

create or replace function public.admin_pending_counts()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return jsonb_build_object(
    'verification-requests', (select count(*) from public.verification_requests where status = 'pending'),
    'reports', (select count(*) from public.reports where status in ('open', 'in_review')),
    'appeals', (select count(*) from public.appeals where status = 'pending'),
    'companies', (select count(*) from public.companies where status = 'pending'),
    'documents', (select count(*) from public.company_documents where status = 'pending'),
    'licenses', (select count(*) from public.company_licenses where status = 'pending'),
    'cases', (
      (select count(*) from public.moderation_cases where status in ('open', 'investigating'))
      + (select count(*) from public.listing_fraud_flags where status = 'open')
    ),
    'advertising', (
      select count(*) from public.support_tickets
      where category = 'advertising' and status in ('open', 'in_progress')
    )
  );
end
$$;

revoke all on function public.admin_pending_counts() from public, anon, authenticated;
grant execute on function public.admin_pending_counts() to authenticated;

create or replace function public.admin_statistics(p_from timestamptz, p_to timestamptz)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_now timestamptz := now();
  v_today timestamptz := date_trunc('day', timezone('Asia/Kuwait', v_now)) at time zone 'Asia/Kuwait';
  v_week timestamptz := date_trunc('week', timezone('Asia/Kuwait', v_now)) at time zone 'Asia/Kuwait';
  v_month timestamptz := date_trunc('month', timezone('Asia/Kuwait', v_now)) at time zone 'Asia/Kuwait';
  v_stories jsonb;
begin
  perform private.assert_admin();
  if p_from is null or p_to is null or p_to <= p_from or p_to - p_from > interval '366 days' then
    raise exception 'invalid_statistics_range' using errcode = '22023';
  end if;
  if to_regclass('public.official_stories') is null then
    v_stories := null;
  else
    execute $stories$
      select jsonb_build_object(
        'total', count(*) filter (where deleted_at is null),
        'active', count(*) filter (where deleted_at is null and expires_at > now()),
        'expired', count(*) filter (where deleted_at is null and expires_at <= now())
      )
      from public.official_stories
    $stories$ into v_stories;
  end if;
  return jsonb_build_object(
    'users', jsonb_build_object(
      'total', (select count(*) from public.profiles),
      'today', (select count(*) from public.profiles where created_at >= v_today and created_at < v_today + interval '1 day'),
      'week', (select count(*) from public.profiles where created_at >= v_week and created_at < v_now),
      'month', (select count(*) from public.profiles where created_at >= v_month and created_at < v_now),
      'period', (select count(*) from public.profiles where created_at >= p_from and created_at < p_to),
      'personal', (select count(*) from public.profiles where account_type = 'personal'),
      'company', (select count(*) from public.profiles where account_type = 'company'),
      'verified', (select count(*) from public.profiles where is_verified),
      'unverified', (select count(*) from public.profiles where not is_verified),
      'suspended', (select count(*) from public.profiles where status = 'suspended')
    ),
    'verification', jsonb_build_object(
      'total', (select count(*) from public.verification_requests),
      'pending', (select count(*) from public.verification_requests where status = 'pending'),
      'approved', (select count(*) from public.verification_requests where status = 'approved'),
      'rejected', (select count(*) from public.verification_requests where status = 'rejected'),
      'expired', null,
      'verified_individuals', (select count(*) from public.profiles where is_verified and account_type = 'personal'),
      'verified_companies', (select count(*) from public.companies where is_verified and status = 'approved')
    ),
    'listings', jsonb_build_object(
      'total', (select count(*) from public.listings),
      'active', (select count(*) from public.listings where status = 'active' and expires_at > v_now),
      'sold', (select count(*) from public.listings where status = 'sold'),
      'expired', (select count(*) from public.listings where status = 'expired'),
      'removed', (select count(*) from public.listings where status = 'removed'),
      'period', (select count(*) from public.listings where created_at >= p_from and created_at < p_to),
      'pinned', (select count(*) from public.listings where pinned_at is not null),
      'by_country', (
        select coalesce(jsonb_agg(jsonb_build_object(
          'label_en', c.name_en, 'label_ar', c.name_ar, 'count', s.n
        ) order by s.n desc), '[]'::jsonb)
        from (
          select country_id, count(*) as n
          from public.listings
          where country_id is not null
          group by country_id
        ) s
        join public.countries c on c.id = s.country_id
      ),
      'by_category', (
        select coalesce(jsonb_agg(jsonb_build_object(
          'label_en', c.name_en, 'label_ar', c.name_ar, 'count', s.n
        ) order by s.n desc), '[]'::jsonb)
        from (
          select coalesce(parent.id, child.id) as category_id, count(*) as n
          from public.listings listing
          join public.categories child on child.id = listing.category_id
          left join public.categories parent on parent.id = child.parent_id
          group by 1
        ) s
        join public.categories c on c.id = s.category_id
      )
    ),
    'moderation', jsonb_build_object(
      'reports_open', (select count(*) from public.reports where status = 'open'),
      'reports_in_review', (select count(*) from public.reports where status = 'in_review'),
      'reports_resolved', (select count(*) from public.reports where status = 'resolved'),
      'reports_dismissed', (select count(*) from public.reports where status = 'dismissed'),
      'pending_appeals', (select count(*) from public.appeals where status = 'pending'),
      'conversations', (select count(*) from public.conversations),
      'support_inquiries', (
        select count(*) from public.support_tickets where category <> 'advertising'
      )
    ),
    'advertising', jsonb_build_object(
      'total', (select count(*) from public.banners),
      'active', (
        select count(*) from public.banners
        where is_active and starts_at <= v_now and ends_at > v_now
      ),
      'expired', (select count(*) from public.banners where ends_at <= v_now),
      'scheduled', (select count(*) from public.banners where starts_at > v_now)
    ),
    'stories', v_stories
  );
end
$$;

revoke all on function public.admin_statistics(timestamptz, timestamptz)
  from public, anon, authenticated;
grant execute on function public.admin_statistics(timestamptz, timestamptz)
  to authenticated;

commit;
