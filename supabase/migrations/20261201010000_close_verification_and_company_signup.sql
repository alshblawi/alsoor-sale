-- Close public account verification and public company registration.
--
-- Existing profiles, companies, stores, car businesses, agencies, listings,
-- likes, and favorites are left in place. Authentication and email OTP are
-- unchanged. An administrator JWT can still create a company row and can
-- still change an existing profile to a company account. Everyone else who
-- inserts a company account type is stored as personal, and a later change
-- to company is rejected. New verification requests and new verified flags
-- are rejected. A like stays one permanent row per user and listing.

create or replace function private.keep_personal_signup()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    if new.account_type = 'company' and not private.is_admin() then
      new.account_type := 'personal';
    end if;
    return new;
  end if;

  if new.account_type = 'company'
    and old.account_type is distinct from 'company'
    and not private.is_admin()
  then
    raise exception 'company_registration_closed' using errcode = '42501';
  end if;
  return new;
end
$$;

drop trigger if exists profiles_90_keep_personal on public.profiles;
create trigger profiles_90_keep_personal
  before insert or update of account_type on public.profiles
  for each row execute function private.keep_personal_signup();

revoke all on function private.keep_personal_signup()
  from public, anon, authenticated, service_role;

create or replace function private.reject_public_company_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.is_admin() then
    raise exception 'company_registration_closed' using errcode = '42501';
  end if;
  return new;
end
$$;

drop trigger if exists companies_05_registration_closed on public.companies;
create trigger companies_05_registration_closed
  before insert on public.companies
  for each row execute function private.reject_public_company_insert();

revoke all on function private.reject_public_company_insert()
  from public, anon, authenticated, service_role;

drop policy if exists "users register companies" on public.companies;
create policy "admins register companies" on public.companies
  for insert to authenticated
  with check ((select private.is_admin()));

create or replace function private.reject_new_verification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'verification_closed' using errcode = '42501';
end
$$;

drop trigger if exists verification_requests_closed on public.verification_requests;
create trigger verification_requests_closed
  before insert on public.verification_requests
  for each row execute function private.reject_new_verification();

revoke all on function private.reject_new_verification()
  from public, anon, authenticated, service_role;

create or replace function private.freeze_new_verification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.is_verified is true and old.is_verified is distinct from true then
    raise exception 'verification_closed' using errcode = '42501';
  end if;
  return new;
end
$$;

drop trigger if exists profiles_91_freeze_verification on public.profiles;
create trigger profiles_91_freeze_verification
  before update of is_verified on public.profiles
  for each row execute function private.freeze_new_verification();

drop trigger if exists companies_91_freeze_verification on public.companies;
create trigger companies_91_freeze_verification
  before update of is_verified on public.companies
  for each row execute function private.freeze_new_verification();

revoke all on function private.freeze_new_verification()
  from public, anon, authenticated, service_role;

create or replace function public.start_verification_request(p_consent boolean)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'verification_closed' using errcode = '42501';
end
$$;

create or replace function public.complete_verification_request(
  p_request_id uuid,
  p_identity_path text,
  p_selfie_path text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'verification_closed' using errcode = '42501';
end
$$;

create or replace function public.admin_verify_account_by_number(
  p_user_id uuid,
  p_query text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  raise exception 'verification_closed' using errcode = '42501';
end
$$;

revoke all on function public.start_verification_request(boolean)
  from public, anon;
revoke all on function public.complete_verification_request(uuid, text, text)
  from public, anon;
revoke all on function public.admin_verify_account_by_number(uuid, text)
  from public, anon;
grant execute on function public.start_verification_request(boolean) to authenticated;
grant execute on function public.complete_verification_request(uuid, text, text) to authenticated;
grant execute on function public.admin_verify_account_by_number(uuid, text) to authenticated;

-- Client deletes of a like are rejected even when the trigger runs as its
-- owner. Account and listing deletion have no client JWT and still cascade.
create or replace function private.listing_reactions_block_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text := coalesce(
    nullif(current_setting('request.jwt.claim.role', true), ''),
    coalesce(auth.jwt() ->> 'role', '')
  );
begin
  if v_role in ('anon', 'authenticated') then
    raise exception 'like_is_permanent' using errcode = '42501';
  end if;
  return old;
end
$$;

revoke update, delete on public.listing_reactions from authenticated, anon;
revoke all on function private.listing_reactions_block_delete()
  from public, anon, authenticated, service_role;
