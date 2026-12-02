-- Retired public user numbers stay retired, and an administrator can read
-- one saved profile phone. Existing assigned numbers are not rewritten.

begin;

create table if not exists private.retired_user_numbers (
  user_number bigint primary key,
  retired_at timestamptz not null default now()
);

comment on table private.retired_user_numbers is
  'Public user numbers that must never be issued again, including numbers of deleted accounts.';

revoke all on table private.retired_user_numbers
  from public, anon, authenticated, service_role;

insert into private.retired_user_numbers (user_number)
select gap.user_number
from generate_series(
  1,
  coalesce((select max(user_number) from public.profiles), 0)
) as gap(user_number)
where gap.user_number > 0
  and not exists (
    select 1
    from public.profiles profile
    where profile.user_number = gap.user_number
  )
on conflict (user_number) do nothing;

create or replace function private.retire_user_number()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.user_number is not null then
    insert into private.retired_user_numbers (user_number)
    values (old.user_number)
    on conflict (user_number) do nothing;
  end if;
  return old;
end
$$;

revoke all on function private.retire_user_number()
  from public, anon, authenticated, service_role;

drop trigger if exists profiles_10_retire_number on public.profiles;
create trigger profiles_10_retire_number
  before delete on public.profiles
  for each row execute function private.retire_user_number();

create or replace function private.assign_user_number()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text := current_setting('role', true);
  v_guard integer := 0;
begin
  if tg_op = 'INSERT' then
    if new.user_number is null
       or v_role in ('anon', 'authenticated')
       or session_user in ('anon', 'authenticated') then
      loop
        v_guard := v_guard + 1;
        if v_guard > 1000 then
          raise exception 'user_number_unavailable'
            using errcode = '55000';
        end if;
        new.user_number := nextval('public.user_public_number_seq');
        exit when not exists (
          select 1
          from public.profiles profile
          where profile.user_number = new.user_number
        ) and not exists (
          select 1
          from private.retired_user_numbers retired
          where retired.user_number = new.user_number
        );
      end loop;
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

create or replace function public.admin_profile_phone(p_user_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_phone text;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if not private.is_admin() then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  if p_user_id is null then
    return null;
  end if;
  select settings.phone
    into v_phone
  from public.user_contact_settings settings
  where settings.user_id = p_user_id;
  if v_phone is null or btrim(v_phone) = '' then
    return null;
  end if;
  return v_phone;
end
$$;

comment on function public.admin_profile_phone(uuid) is
  'Returns one saved profile phone to an administrator. A missing number is null. Other callers are rejected without the number.';

revoke all on function public.admin_profile_phone(uuid)
  from public, anon, authenticated;

grant execute on function public.admin_profile_phone(uuid) to authenticated;

commit;
