-- Represents the designated official support administrator as a company.
-- Not deployed. Does not create an account, change verification, or grant
-- administrator access. Other administrators stay personal accounts.

create or replace function private.apply_official_support_company()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_country uuid;
  v_slug text;
begin
  select a.user_id into v_user
  from private.admin_users a
  join auth.users u on u.id = a.user_id
  where a.support_recipient
    and u.email_confirmed_at is not null
    and not coalesce(u.is_anonymous, false)
    and (u.banned_until is null or u.banned_until <= now())
    and u.deleted_at is null
  limit 1;

  if v_user is null then
    raise notice 'official support account is not designated; company identity was not changed';
    return;
  end if;

  update public.profiles
  set account_type = 'company'
  where id = v_user
    and account_type is distinct from 'company';

  if exists (select 1 from public.companies c where c.owner_id = v_user) then
    return;
  end if;

  select p.country_id into v_country
  from public.profiles p
  where p.id = v_user;
  if v_country is null then
    raise notice 'official support profile has no country; company row was not created';
    return;
  end if;

  v_slug := 'alsoor-official';
  if exists (select 1 from public.companies c where lower(c.slug) = v_slug) then
    v_slug := 'alsoor-official-' || left(replace(v_user::text, '-', ''), 8);
  end if;

  insert into public.companies (
    slug, name_en, name_ar, country_id, owner_id, created_by, status, approved_at
  )
  values (
    v_slug, 'ALSOOR', 'السور', v_country, v_user, v_user, 'approved', now()
  );
end
$$;

revoke all on function private.apply_official_support_company()
  from public, anon, authenticated;

select private.apply_official_support_company();
