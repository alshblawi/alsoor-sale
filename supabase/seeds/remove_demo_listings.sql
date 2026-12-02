-- Removes ONLY the ALSOOR demo account and the sample listings it owns.
-- Run by hand in the Supabase SQL editor as the database owner.
-- Do not run as anon or authenticated.
--
-- The script stops if that account owns a listing without the
-- [ALSOOR-DEMO:...] marker, or owns any company other than alsoor-demo.
-- Customer listings are not updated or deleted.

begin;

do $remove$
declare
  v_owner uuid;
  v_company uuid;
  v_unmarked integer;
  v_other_companies integer;
begin
  if current_user in ('anon', 'authenticated', 'authenticator') then
    raise exception 'demo_removal_requires_database_owner'
      using errcode = '42501',
            detail = 'Run this script in the SQL editor as the database owner.';
  end if;

  select id into v_owner
  from auth.users
  where lower(email) = 'alsoor.demo@example.com';
  if v_owner is null then
    raise exception 'demo_account_not_found' using errcode = 'P0002';
  end if;

  if (select display_name from public.profiles where id = v_owner) is distinct from 'ALSOOR Demo'
     or lower((select username from public.profiles where id = v_owner)) is distinct from 'alsoor_demo' then
    raise exception 'refusing_to_delete_non_demo_account' using errcode = '42501',
      detail = 'The email is not the ALSOOR Demo profile, so nothing was deleted.';
  end if;

  select count(*) into v_unmarked
  from public.listings
  where owner_id = v_owner
    and description not like '%[ALSOOR-DEMO:%';
  if v_unmarked > 0 then
    raise exception 'demo_account_has_unmarked_listings'
      using errcode = '23514',
            detail = 'This account has listings without the ALSOOR-DEMO marker, so nothing was deleted.';
  end if;

  select count(*) into v_other_companies
  from public.companies
  where owner_id = v_owner
    and lower(slug) is distinct from 'alsoor-demo';
  if v_other_companies > 0 then
    raise exception 'demo_account_owns_another_company'
      using errcode = '23514',
            detail = 'This account owns a company other than alsoor-demo, so nothing was deleted.';
  end if;

  select id into v_company
  from public.companies
  where owner_id = v_owner
    and lower(slug) = 'alsoor-demo';

  -- Customer favorites, reactions, follows, reviews, and chats stay in place.
  -- If any of those rows point at the demo account, stop before the first delete.
  if exists (
       select 1
       from public.favorites f
       join public.listings l on l.id = f.listing_id
       where l.owner_id = v_owner
         and l.description like '%[ALSOOR-DEMO:%'
         and f.user_id <> v_owner
     )
     or exists (
       select 1
       from public.listing_reactions r
       join public.listings l on l.id = r.listing_id
       where l.owner_id = v_owner
         and l.description like '%[ALSOOR-DEMO:%'
         and r.user_id <> v_owner
     )
     or exists (
       select 1
       from public.follows f
       where f.follower_id <> v_owner
         and (
           f.followed_user_id = v_owner
           or (v_company is not null and f.followed_company_id = v_company)
         )
     )
     or exists (
       select 1
       from public.reviews r
       where r.reviewer_id is distinct from v_owner
         and (
           r.reviewed_user_id = v_owner
           or (v_company is not null and r.reviewed_company_id = v_company)
           or r.listing_id in (
             select l.id from public.listings l
             where l.owner_id = v_owner
               and l.description like '%[ALSOOR-DEMO:%'
           )
         )
     )
     or exists (
       select 1
       from public.conversation_participants mine
       join public.conversation_participants other
         on other.conversation_id = mine.conversation_id
        and other.user_id <> v_owner
       where mine.user_id = v_owner
     )
     or exists (
       select 1
       from public.company_members m
       where v_company is not null
         and m.company_id = v_company
         and m.user_id <> v_owner
     )
     or exists (
       select 1
       from public.notifications n
       where n.user_id <> v_owner
         and (
           (
             n.entity_type = 'listing'
             and n.entity_id in (
               select l.id from public.listings l
               where l.owner_id = v_owner
                 and l.description like '%[ALSOOR-DEMO:%'
             )
           )
           or (
             v_company is not null
             and n.entity_type = 'company'
             and n.entity_id = v_company
           )
         )
     ) then
    raise exception 'demo_removal_would_touch_customer_activity'
      using errcode = '23514',
            detail = 'A customer favorite, reaction, follow, review, chat, notification, or company membership points at this demo account, so nothing was deleted.';
  end if;

  delete from public.notifications n
  where n.user_id = v_owner;

  delete from private.event_outbox e
  where e.aggregate_id in (
    select l.id from public.listings l
    where l.owner_id = v_owner
      and l.description like '%[ALSOOR-DEMO:%'
  );

  delete from public.listings
  where owner_id = v_owner
    and description like '%[ALSOOR-DEMO:%';

  select id into v_company
  from public.companies
  where owner_id = v_owner
    and lower(slug) = 'alsoor-demo';
  if v_company is not null then
    if exists (select 1 from public.listings where company_id = v_company) then
      raise exception 'demo_company_still_has_listings' using errcode = '23514';
    end if;
    delete from public.companies
    where id = v_company
      and owner_id = v_owner
      and lower(slug) = 'alsoor-demo';
  end if;

  delete from auth.users where id = v_owner and lower(email) = 'alsoor.demo@example.com';
  raise notice 'ALSOOR demo account and its sample listings were removed.';
end
$remove$;

commit;
