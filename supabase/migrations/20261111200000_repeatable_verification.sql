-- Local only. Not deployed.
-- Verification can be granted and removed any number of times. A duplicate
-- notification never rolls the administrator's decision back.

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
begin
  perform private.assert_admin();
  select status into v_status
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
  begin
    perform private.notify(
      p_user_id,
      'account_status',
      case when p_verified then 'Your account is verified' else 'Your verification was removed' end,
      case when p_verified then 'تم توثيق حسابك' else 'تمت إزالة التوثيق' end,
      null,
      null,
      jsonb_build_object('verified', p_verified),
      'profile',
      p_user_id,
      'profile_verification:' || p_user_id::text || ':' || gen_random_uuid()::text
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
  begin
    perform private.notify(
      v_company.owner_id,
      'company_status',
      case when p_verified then 'Your company is verified' else 'Your company verification was removed' end,
      case when p_verified then 'تم توثيق شركتك' else 'تمت إزالة توثيق الشركة' end,
      coalesce(v_company.name_en, v_company.name_ar),
      coalesce(v_company.name_ar, v_company.name_en),
      jsonb_build_object('company_id', p_company_id, 'verified', p_verified),
      'company',
      p_company_id,
      'company_verification:' || p_company_id::text || ':' || gen_random_uuid()::text
    );
  exception
    when unique_violation then
      null;
  end;
  return v_company;
end
$$;

revoke all on function public.admin_set_profile_verification(uuid, boolean)
  from public, anon, authenticated, service_role;
revoke all on function public.admin_set_company_verification(uuid, boolean)
  from public, anon, authenticated, service_role;
grant execute on function public.admin_set_profile_verification(uuid, boolean)
  to authenticated;
grant execute on function public.admin_set_company_verification(uuid, boolean)
  to authenticated;
