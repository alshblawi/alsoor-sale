-- Local only. Not deployed.
-- Approval notices use the congratulatory wording, and only when verification
-- actually changes from unverified to verified. Removal wording is unchanged.
-- Profiles and companies join the existing realtime publication so an open
-- app can refresh a badge without a manual reload.

create or replace function public.admin_set_profile_verification(
  p_user_id uuid,
  p_verified boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.user_status;
  v_was boolean;
begin
  perform private.assert_admin();
  select status, is_verified into v_status, v_was
  from public.profiles
  where id = p_user_id
  for update;
  if not found then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;
  if p_verified and v_status <> 'active' then
    raise exception 'profile_not_eligible' using errcode = '23514';
  end if;
  update public.profiles
  set is_verified = p_verified
  where id = p_user_id;
  perform private.record_moderation_action(
    null,
    case when p_verified then 'profile_verified' else 'profile_unverified' end,
    'profile',
    p_user_id,
    null
  );
  if p_verified is not distinct from v_was then
    return;
  end if;
  begin
    perform private.notify(
      p_user_id,
      'account_status',
      case when p_verified then 'Congratulations, your account has been verified' else 'Your verification was removed' end,
      case when p_verified then 'مبروك، تم توثيق حسابك' else 'تمت إزالة التوثيق' end,
      null,
      null,
      jsonb_build_object('verified', p_verified),
      'profile',
      p_user_id,
      case
        when p_verified then 'profile_verified:'
        else 'profile_unverified:'
      end || p_user_id::text || ':' || clock_timestamp()::text
    );
  exception
    when unique_violation then
      null;
  end;
end
$$;

create or replace function public.admin_set_company_verification(
  p_company_id uuid,
  p_verified boolean
)
returns public.companies
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company public.companies;
  v_was boolean;
begin
  perform private.assert_admin();
  select * into v_company
  from public.companies
  where id = p_company_id
  for update;
  if not found then
    raise exception 'company_not_eligible' using errcode = '23514';
  end if;
  if p_verified and v_company.status <> 'approved' then
    raise exception 'company_not_eligible' using errcode = '23514';
  end if;
  v_was := v_company.is_verified;
  update public.companies
  set is_verified = p_verified,
      verified_at = case when p_verified then now() end
  where id = p_company_id
  returning * into v_company;
  perform private.record_moderation_action(
    null,
    case when p_verified then 'company_verified' else 'company_unverified' end,
    'company',
    p_company_id,
    null
  );
  if p_verified is not distinct from v_was then
    return v_company;
  end if;
  begin
    perform private.notify(
      v_company.owner_id,
      'company_status',
      case when p_verified then 'Congratulations, your account has been verified' else 'Your company verification was removed' end,
      case when p_verified then 'مبروك، تم توثيق حسابك' else 'تمت إزالة توثيق الشركة' end,
      coalesce(v_company.name_en, v_company.name_ar),
      coalesce(v_company.name_ar, v_company.name_en),
      jsonb_build_object('company_id', p_company_id, 'verified', p_verified),
      'company',
      p_company_id,
      case
        when p_verified then 'company_verified:'
        else 'company_unverified:'
      end || p_company_id::text || ':' || clock_timestamp()::text
    );
  exception
    when unique_violation then
      null;
  end;
  return v_company;
end
$$;

do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication missing; profiles and companies were not added';
    return;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profiles'
  ) then
    alter publication supabase_realtime add table public.profiles;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'companies'
  ) then
    alter publication supabase_realtime add table public.companies;
  end if;
end
$$;
