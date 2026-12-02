-- Account deletion follow-up. Not executed. Do not run until approved.
--
-- 20261113200000 is already recorded in the linked project's
-- supabase_migrations.schema_migrations, and private.prepare_auth_user_delete()
-- is already installed. This file is the correction. It is safe to apply once.
--
-- Live catalog, read on 2026-11-13:
--   * The only RESTRICT foreign key to public.profiles is
--     companies_owner_id_fkey. Every other user/profile foreign key is
--     CASCADE or SET NULL.
--   * storage.protect_delete() rejects DELETE FROM storage.objects unless
--     storage.allow_delete_query is true. It is a BEFORE DELETE statement
--     trigger, so it fires even when no row matches.
--   * public.delete_own_account(text) deletes storage.objects and does not
--     set that flag, so the application path fails before auth.users is
--     deleted.
--   * The dashboard path calls the trigger, which does set the flag.
--     A company owner is refused with owns_company before any write.
--     An administrator is not refused by the trigger. This file makes the
--     dashboard use the same account_is_admin refusal as the application.
--
-- One transaction: the trigger performs the cleanup, then the auth delete
-- continues. Any error rolls the database and storage-metadata changes back.

create or replace function private.prepare_auth_user_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_created_by_not_null boolean := false;
begin
  if exists (
    select 1 from private.admin_users a where a.user_id = old.id
  ) then
    raise exception 'account_is_admin'
      using errcode = '23514',
            detail = 'An administrator account cannot be deleted.';
  end if;

  if to_regclass('public.companies') is not null
     and exists (
       select 1 from public.companies c where c.owner_id = old.id
     ) then
    raise exception 'owns_company'
      using errcode = '23503',
            detail = 'A company owner cannot be deleted. Transfer ownership first.';
  end if;

  perform set_config('private.account_deletion', 'reassign', true);
  if to_regclass('public.listings') is not null
     and to_regclass('public.companies') is not null then
    update public.listings l
    set owner_id = c.owner_id
    from public.companies c
    where l.company_id = c.id
      and l.owner_id = old.id
      and c.owner_id is distinct from old.id;
  end if;

  if to_regclass('public.official_stories') is not null then
    select a.attnotnull
      into v_created_by_not_null
    from pg_catalog.pg_attribute a
    where a.attrelid = 'public.official_stories'::pg_catalog.regclass
      and a.attname = 'created_by'
      and not a.attisdropped;

    if to_regclass('storage.objects') is not null then
      perform set_config('storage.allow_delete_query', 'true', true);
      delete from storage.objects o
      using public.official_stories s
      where s.official_user_id = old.id
        and s.media_path is not null
        and o.bucket_id = 'official-stories'
        and o.name = s.media_path
        and not exists (
          select 1
          from public.official_stories kept
          where kept.media_path = s.media_path
            and kept.official_user_id is distinct from old.id
        );
    end if;

    delete from public.official_stories
    where official_user_id = old.id;

    if coalesce(v_created_by_not_null, false) then
      update public.official_stories
      set created_by = official_user_id
      where created_by = old.id
        and official_user_id is distinct from old.id;
    else
      update public.official_stories
      set created_by = null
      where created_by = old.id;
    end if;

    delete from public.official_stories
    where created_by = old.id
       or official_user_id = old.id;
  end if;

  if to_regclass('storage.objects') is not null then
    perform set_config('storage.allow_delete_query', 'true', true);

    delete from storage.objects o
    where o.bucket_id = 'avatars'
      and split_part(o.name, '/', 1) = old.id::text;

    delete from storage.objects o
    where o.bucket_id = 'cv-files'
      and split_part(o.name, '/', 1) = old.id::text;

    delete from storage.objects o
    where o.bucket_id = 'verification-documents'
      and split_part(o.name, '/', 1) = old.id::text;

    if to_regclass('public.listing_media') is not null
       and to_regclass('public.listings') is not null then
      delete from storage.objects o
      using public.listing_media m
      join public.listings l on l.id = m.listing_id
      where l.owner_id = old.id
        and o.name = m.storage_path
        and o.bucket_id = case m.media_type
          when 'image' then 'listing-images'
          when 'video' then 'listing-videos'
          else null
        end
        and not exists (
          select 1
          from public.listing_media other_media
          join public.listings other_listing
            on other_listing.id = other_media.listing_id
          where other_media.storage_path = m.storage_path
            and other_listing.owner_id is distinct from old.id
            and other_media.media_type = m.media_type
        );
    end if;

    if to_regclass('public.listing_inspections') is not null
       and to_regclass('public.listings') is not null then
      delete from storage.objects o
      using public.listing_inspections report
      join public.listings l on l.id = report.listing_id
      where l.owner_id = old.id
        and o.bucket_id = 'listing-inspections'
        and o.name = report.storage_path
        and not exists (
          select 1
          from public.listing_inspections other_report
          join public.listings other_listing
            on other_listing.id = other_report.listing_id
          where other_report.storage_path = report.storage_path
            and other_listing.owner_id is distinct from old.id
        );
    end if;

    if to_regclass('public.support_tickets') is not null then
      delete from storage.objects o
      using public.support_tickets t
      where t.user_id = old.id
        and o.bucket_id = 'support-attachments'
        and split_part(o.name, '/', 1) = t.id::text;
    end if;

    if exists (
      select 1
      from information_schema.columns
      where table_schema = 'storage'
        and table_name = 'objects'
        and column_name = 'owner'
        and coalesce(is_generated, 'NEVER') = 'NEVER'
    ) then
      execute 'update storage.objects set owner = null where owner = $1'
        using old.id;
    end if;

    if exists (
      select 1
      from information_schema.columns
      where table_schema = 'storage'
        and table_name = 'objects'
        and column_name = 'owner_id'
        and coalesce(is_generated, 'NEVER') = 'NEVER'
    ) then
      execute 'update storage.objects set owner_id = null where owner_id = $1'
        using old.id::text;
    end if;
  end if;

  if to_regclass('storage.s3_multipart_uploads') is not null
     and exists (
       select 1
       from information_schema.columns
       where table_schema = 'storage'
         and table_name = 's3_multipart_uploads'
         and column_name = 'owner_id'
         and coalesce(is_generated, 'NEVER') = 'NEVER'
     ) then
    execute
      'update storage.s3_multipart_uploads set owner_id = null where owner_id = $1'
      using old.id::text;
  end if;

  if to_regclass('storage.s3_multipart_uploads_parts') is not null
     and exists (
       select 1
       from information_schema.columns
       where table_schema = 'storage'
         and table_name = 's3_multipart_uploads_parts'
         and column_name = 'owner_id'
         and coalesce(is_generated, 'NEVER') = 'NEVER'
     ) then
    execute
      'update storage.s3_multipart_uploads_parts set owner_id = null where owner_id = $1'
      using old.id::text;
  end if;

  return old;
end
$$;

alter function private.prepare_auth_user_delete() owner to postgres;
revoke all on function private.prepare_auth_user_delete()
  from public, anon, authenticated, service_role;

do $$
begin
  if exists (select 1 from pg_catalog.pg_roles where rolname = 'supabase_auth_admin') then
    grant usage on schema private to supabase_auth_admin;
    grant execute on function private.prepare_auth_user_delete() to supabase_auth_admin;
  end if;
end
$$;

drop trigger if exists on_auth_user_deleted on auth.users;
create trigger on_auth_user_deleted
  before delete on auth.users
  for each row execute function private.prepare_auth_user_delete();

-- Company-listing reassignment keeps the advertisement. The duplicate-content
-- guard would otherwise abort the whole deletion and roll the move back.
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
    if not exists (select 1 from public.categories c where c.id = new.category_id and c.is_active) then
      raise exception 'category_not_available' using errcode = '23514';
    end if;
  end if;

  if tg_op = 'UPDATE' and old.status <> 'draft' and (
       new.category_id is distinct from old.category_id
       or new.country_id is distinct from old.country_id
       or new.company_id is distinct from old.company_id
       or (new.owner_id is distinct from old.owner_id and not v_reassign)) then
    raise exception 'listing_core_fields_locked' using errcode = '23514',
      detail = 'Category, country and seller can only change while the listing is a draft.';
  end if;

  perform private.validate_listing_attributes(new.category_id, new.attributes, new.status <> 'draft');

  if new.status in ('draft', 'active', 'reserved', 'expired') and not v_reassign then
    v_fingerprint := md5(private.normalize_search_text(new.title) || '|' || private.normalize_search_text(new.description));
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
    if (select count(*) from public.listings o where o.owner_id = new.owner_id and o.status = 'draft') >= 50 then
      raise exception 'too_many_drafts' using errcode = '23514';
    end if;
    if new.company_id is not null and not private.company_can_publish(new.company_id) then
      raise exception 'company_cannot_publish' using errcode = '23514',
        detail = 'The company must be approved and hold an unexpired, verified license.';
    end if;
  else
    if old.status <> 'draft' and row(new.title, new.description, new.price_kwd, new.is_negotiable,
           new.condition, new.attributes, new.city_id, new.district_id, new.latitude, new.longitude)
         is distinct from row(old.title, old.description, old.price_kwd, old.is_negotiable,
           old.condition, old.attributes, old.city_id, old.district_id, old.latitude, old.longitude) then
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

-- The application only proves the password and refuses an administrator or a
-- company owner. Storage, stories, and listing moves happen in the trigger
-- above, after storage.allow_delete_query is set.
create or replace function public.delete_own_account(p_password text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_constraint text;
begin
  if v_uid is null or coalesce(auth.role(), '') is distinct from 'authenticated' then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if p_password is null or char_length(p_password) < 1 or char_length(p_password) > 72
     or not exists (
       select 1 from auth.users u
       where u.id = v_uid
         and u.encrypted_password is not null
         and u.encrypted_password = extensions.crypt(p_password, u.encrypted_password)
     ) then
    raise exception 'invalid_credentials' using errcode = '42501';
  end if;
  if exists (select 1 from private.admin_users a where a.user_id = v_uid) then
    raise exception 'account_is_admin' using errcode = '23514';
  end if;
  if exists (select 1 from public.companies c where c.owner_id = v_uid) then
    raise exception 'owns_company' using errcode = '23503';
  end if;

  delete from auth.users where id = v_uid;
  if not found then
    raise exception 'account_missing' using errcode = 'P0002';
  end if;
exception
  when foreign_key_violation then
    get stacked diagnostics v_constraint = constraint_name;
    if v_constraint = 'companies_owner_id_fkey' then
      raise exception 'owns_company' using errcode = '23503';
    end if;
    raise;
end
$$;

alter function public.delete_own_account(text) owner to postgres;
revoke all on function public.delete_own_account(text)
  from public, anon, authenticated, service_role;
grant execute on function public.delete_own_account(text) to authenticated;
