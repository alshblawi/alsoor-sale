-- Allow the owner or an administrator to move a published listing to another
-- active category without deleting the row.
--
-- The listing id, owner, country, favorites, chats, and reports stay on the
-- same row. Country, company, and owner remain locked after the draft stage.
-- Attribute validation still runs against the new category, so the client must
-- send only attributes that belong to that category.
--
-- Rollback: restore private.listings_validate() from
-- 20261113230000_account_deletion_single_path.sql and restore the
-- "sellers edit listings" policy from 20261101000600_listings.sql.
-- Do not run this file from the app.

create or replace function private.listings_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fingerprint text;
  v_reassign boolean := current_setting('private.account_deletion', true) = 'reassign';
begin
  if new.city_id is not null and not exists (
    select 1 from public.cities c where c.id = new.city_id and c.country_id = new.country_id
  ) then
    raise exception 'city_not_in_country' using errcode = '23514';
  end if;
  if new.district_id is not null and (new.city_id is null or not exists (
    select 1 from public.districts d where d.id = new.district_id and d.city_id = new.city_id
  )) then
    raise exception 'district_not_in_city' using errcode = '23514';
  end if;
  new.latitude := round(new.latitude, 3);
  new.longitude := round(new.longitude, 3);

  if tg_op = 'INSERT' or new.category_id is distinct from old.category_id then
    if not exists (
      select 1 from public.categories c
      where c.id = new.category_id and c.is_active
    ) then
      raise exception 'category_not_available' using errcode = '23514';
    end if;
  end if;

  if tg_op = 'UPDATE' and old.status <> 'draft' and (
       new.country_id is distinct from old.country_id
       or new.company_id is distinct from old.company_id
       or (new.owner_id is distinct from old.owner_id and not v_reassign)) then
    raise exception 'listing_core_fields_locked' using errcode = '23514',
      detail = 'Country and seller can only change while the listing is a draft.';
  end if;

  perform private.validate_listing_attributes(
    new.category_id,
    new.attributes,
    new.status <> 'draft'
  );

  if new.status in ('draft', 'active', 'reserved', 'expired') and not v_reassign then
    v_fingerprint := md5(
      private.normalize_search_text(new.title)
      || '|'
      || private.normalize_search_text(new.description)
    );
    if exists (
      select 1 from public.listings o
      where o.owner_id = new.owner_id
        and o.id <> new.id
        and o.content_fingerprint = v_fingerprint
        and o.status in ('draft', 'active', 'reserved', 'expired')
    ) then
      raise exception 'duplicate_listing' using errcode = '23505',
        detail = 'You already have a listing with the same title and description.';
    end if;
  end if;

  if tg_op = 'INSERT' then
    perform private.assert_active_user(new.owner_id);
    perform private.enforce_rate_limit('listing_create', 30, interval '1 hour');
    if (
      select count(*) from public.listings o
      where o.owner_id = new.owner_id and o.status = 'draft'
    ) >= 50 then
      raise exception 'too_many_drafts' using errcode = '23514';
    end if;
    if new.company_id is not null and not private.company_can_publish(new.company_id) then
      raise exception 'company_cannot_publish' using errcode = '23514',
        detail = 'The company must be approved and hold an unexpired, verified license.';
    end if;
  else
    if old.status <> 'draft' and (
         new.category_id is distinct from old.category_id
         or row(
           new.title, new.description, new.price_kwd, new.is_negotiable,
           new.condition, new.attributes, new.city_id, new.district_id,
           new.latitude, new.longitude
         ) is distinct from row(
           old.title, old.description, old.price_kwd, old.is_negotiable,
           old.condition, old.attributes, old.city_id, old.district_id,
           old.latitude, old.longitude
         )
       ) then
      new.edited_at := now();
    end if;
    if new.status is distinct from old.status then
      new.status_changed_at := now();
      if new.status = 'sold' then
        new.sold_at := now();
      elsif new.status = 'removed' then
        new.removed_at := now();
      end if;
    end if;
  end if;

  if new.status in ('active', 'reserved')
     and (tg_op = 'INSERT' or old.status not in ('active', 'reserved')) then
    perform private.assert_listing_publishable(new.owner_id, new.company_id, new.id);
  end if;
  return new;
end
$$;

revoke all on function private.listings_validate() from public, anon, authenticated;

drop policy if exists "sellers edit listings" on public.listings;

create policy "sellers edit listings" on public.listings for update
  to authenticated
  using (
    status not in ('suspended', 'removed')
    and (
      (select private.is_admin())
      or (company_id is null and owner_id = (select auth.uid()))
      or (
        company_id is not null
        and (
          (owner_id = (select auth.uid()) and private.is_company_member(company_id))
          or private.has_company_permission(company_id, 'edit_listings')
        )
      )
    )
  )
  with check (
    (select private.is_admin())
    or (company_id is null and owner_id = (select auth.uid()))
    or (
      company_id is not null
      and (
        (owner_id = (select auth.uid()) and private.is_company_member(company_id))
        or private.has_company_permission(company_id, 'edit_listings')
      )
    )
  );
