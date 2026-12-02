-- New listings, profiles, and companies use Kuwait.
-- Existing rows are not updated, and country records are not deleted.

create or replace function public.force_kuwait_country()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  kuwait uuid;
begin
  select id into kuwait from public.countries where code = 'KW' limit 1;
  if kuwait is not null then
    new.country_id := kuwait;
  end if;
  return new;
end;
$$;

drop trigger if exists listings_force_kuwait on public.listings;
create trigger listings_force_kuwait
before insert on public.listings
for each row execute function public.force_kuwait_country();

drop trigger if exists profiles_force_kuwait on public.profiles;
create trigger profiles_force_kuwait
before insert on public.profiles
for each row execute function public.force_kuwait_country();

drop trigger if exists companies_force_kuwait on public.companies;
create trigger companies_force_kuwait
before insert on public.companies
for each row execute function public.force_kuwait_country();

revoke all on function public.force_kuwait_country() from public, anon;
grant execute on function public.force_kuwait_country() to authenticated, service_role;
