-- Local only. Not deployed.
-- One calendar month of verification, a public commercial-license number,
-- company verification documents, archival, and review history.
-- Approval notification text is left in admin_set_profile_verification.

begin;

alter table public.profiles
  add column if not exists verification_approved_at timestamptz,
  add column if not exists verification_expires_at timestamptz;

alter table public.companies
  add column if not exists verification_approved_at timestamptz,
  add column if not exists verification_expires_at timestamptz,
  add column if not exists public_license_number text;

alter table public.companies
  drop constraint if exists companies_public_license_number_check;
alter table public.companies
  add constraint companies_public_license_number_check
  check (
    public_license_number is null
    or char_length(btrim(public_license_number)) between 1 and 60
  );

create index if not exists profiles_verification_expiry_idx
  on public.profiles (verification_expires_at)
  where is_verified and verification_expires_at is not null;

create index if not exists companies_verification_expiry_idx
  on public.companies (verification_expires_at)
  where is_verified and verification_expires_at is not null;

drop trigger if exists profiles_protect_columns on public.profiles;
create trigger profiles_protect_columns before update on public.profiles
  for each row execute function private.protect_columns(
    'id', 'status', 'suspended_until', 'is_verified', 'rating_avg', 'rating_count',
    'follower_count', 'created_at', 'user_number',
    'verification_approved_at', 'verification_expires_at');

drop trigger if exists companies_20_protect_columns on public.companies;
create trigger companies_20_protect_columns before update on public.companies
  for each row execute function private.protect_columns(
    'id', 'slug', 'status', 'status_reason', 'is_verified', 'verified_at', 'approved_at',
    'license_expires_at', 'owner_id', 'created_by', 'rating_avg', 'rating_count',
    'follower_count', 'created_at', 'public_license_number',
    'verification_approved_at', 'verification_expires_at');

create or replace function private.verification_term_end(p_from timestamptz)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select (timezone('Asia/Kuwait', p_from) + interval '1 month') at time zone 'Asia/Kuwait'
$$;

revoke all on function private.verification_term_end(timestamptz)
  from public, anon, authenticated;

create or replace function private.stamp_verification_month()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_now timestamptz := now();
begin
  if new.is_verified is true and old.is_verified is distinct from true then
    new.verification_approved_at := v_now;
    new.verification_expires_at := private.verification_term_end(v_now);
  elsif new.is_verified is true
    and old.is_verified is true
    and new.verification_expires_at is distinct from old.verification_expires_at
    and new.verification_expires_at > v_now
  then
    new.verification_approved_at := v_now;
  elsif new.is_verified is not true and old.is_verified is true then
    if coalesce(current_setting('alsoor.verification_reason', true), '') is distinct from 'expired'
      and (new.verification_expires_at is null or new.verification_expires_at > v_now)
    then
      new.verification_expires_at := v_now;
    end if;
  end if;
  return new;
end
$$;

revoke all on function private.stamp_verification_month()
  from public, anon, authenticated;

drop trigger if exists profiles_stamp_verification_month on public.profiles;
create trigger profiles_stamp_verification_month
  before update on public.profiles
  for each row execute function private.stamp_verification_month();

drop trigger if exists companies_25_stamp_verification_month on public.companies;
create trigger companies_25_stamp_verification_month
  before update on public.companies
  for each row execute function private.stamp_verification_month();

create or replace function private.publish_commercial_license_number()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.companies
  set public_license_number = btrim(new.license_number)
  where id = new.company_id
    and public_license_number is distinct from btrim(new.license_number);
  return new;
end
$$;

revoke all on function private.publish_commercial_license_number()
  from public, anon, authenticated;

drop trigger if exists company_licenses_publish_number on public.company_licenses;
create trigger company_licenses_publish_number
  after insert or update of license_number on public.company_licenses
  for each row execute function private.publish_commercial_license_number();

update public.companies company
set public_license_number = picked.license_number
from (
  select distinct on (license.company_id)
    license.company_id,
    btrim(license.license_number) as license_number
  from public.company_licenses license
  where char_length(btrim(license.license_number)) between 1 and 60
  order by license.company_id, license.created_at desc
) picked
where company.id = picked.company_id
  and company.public_license_number is null;

create or replace function public.expire_due_verifications()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer := 0;
  v_id uuid;
  v_owner uuid;
  v_noted uuid[] := array[]::uuid[];
begin
  perform set_config('alsoor.verification_reason', 'expired', true);
  for v_id in
    select profile.id
    from public.profiles profile
    where profile.is_verified
      and profile.verification_expires_at is not null
      and profile.verification_expires_at <= now()
    order by profile.id
    for update
  loop
    update public.profiles
    set is_verified = false
    where id = v_id
      and is_verified
      and verification_expires_at <= now();
    if found then
      v_count := v_count + 1;
      v_noted := array_append(v_noted, v_id);
    end if;
  end loop;
  for v_owner in
    select company.owner_id
    from public.companies company
    where company.is_verified
      and company.verification_expires_at is not null
      and company.verification_expires_at <= now()
    order by company.id
    for update of company
  loop
    update public.companies
    set is_verified = false
    where owner_id = v_owner
      and is_verified
      and verification_expires_at <= now();
    if found then
      v_count := v_count + 1;
      if not v_owner = any(v_noted) then
        v_noted := array_append(v_noted, v_owner);
      end if;
    end if;
  end loop;
  if to_regclass('public.verification_request_events') is not null then
    insert into public.verification_request_events (request_id, actor_id, event_type, reason)
    select distinct on (request.user_id)
      request.id, auth.uid(), 'expired', 'verification_term_elapsed'
    from public.verification_requests request
    where request.user_id = any(v_noted)
      and request.status = 'approved'
      and request.archived_at is null
    order by request.user_id, request.decided_at desc nulls last;
  end if;
  perform set_config('alsoor.verification_reason', '', true);
  return v_count;
end
$$;

revoke all on function public.expire_due_verifications() from public, anon, authenticated;
grant execute on function public.expire_due_verifications() to authenticated;

create or replace function public.my_commercial_license_number()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    nullif(btrim(company.public_license_number), ''),
    (
      select btrim(license.license_number)
      from public.company_licenses license
      where license.company_id = company.id
      order by license.created_at desc
      limit 1
    )
  )
  from public.companies company
  where company.owner_id = auth.uid()
  order by company.created_at desc
  limit 1
$$;

revoke all on function public.my_commercial_license_number() from public, anon, authenticated;
grant execute on function public.my_commercial_license_number() to authenticated;

do $extend$
begin
  if to_regclass('public.verification_requests') is null then
    raise notice 'verification requests are not installed; term and license columns still apply';
    return;
  end if;

  execute $sql$
    alter table public.verification_requests
      add column if not exists license_path text,
      add column if not exists license_number text,
      add column if not exists expires_at timestamptz,
      add column if not exists archived_at timestamptz,
      add column if not exists archived_by uuid
  $sql$;

  execute $sql$
    alter table public.verification_requests
      drop constraint if exists verification_requests_license_path_check
  $sql$;
  execute $sql$
    alter table public.verification_requests
      add constraint verification_requests_license_path_check
      check (
        license_path is null
        or (
          license_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/license\.(pdf|jpg|jpeg|png|webp)$'
          and split_part(license_path, '/', 1) = user_id::text
          and split_part(license_path, '/', 2) = id::text
        )
      )
  $sql$;
  execute $sql$
    alter table public.verification_requests
      drop constraint if exists verification_requests_license_number_check
  $sql$;
  execute $sql$
    alter table public.verification_requests
      add constraint verification_requests_license_number_check
      check (license_number is null or char_length(btrim(license_number)) between 1 and 60)
  $sql$;

  execute 'drop index if exists public.verification_requests_one_pending';
  execute $sql$
    create unique index verification_requests_one_pending
      on public.verification_requests (user_id)
      where status = 'pending' and archived_at is null
  $sql$;
  execute 'drop index if exists public.verification_requests_queue_idx';
  execute $sql$
    create index verification_requests_queue_idx
      on public.verification_requests (submitted_at desc)
      where status = 'pending' and submitted_at is not null and archived_at is null
  $sql$;

  execute $sql$
    do $constraint$
    declare
      v_name text;
    begin
      for v_name in
        select con.conname
        from pg_constraint con
        join pg_class rel on rel.oid = con.conrelid
        join pg_namespace nsp on nsp.oid = rel.relnamespace
        where nsp.nspname = 'public'
          and rel.relname = 'verification_request_events'
          and con.contype = 'c'
          and pg_get_constraintdef(con.oid) ilike '%event_type%'
      loop
        execute format(
          'alter table public.verification_request_events drop constraint %I',
          v_name
        );
      end loop;
      alter table public.verification_request_events
        add constraint verification_request_events_event_type_check
        check (event_type in (
          'submitted', 'approved', 'rejected', 'resubmission_required', 'documents_purged',
          'renewed', 'revoked', 'expired', 'archived'
        ));
    end
    $constraint$
  $sql$;
end
$extend$;

commit;
