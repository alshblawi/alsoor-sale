-- Account deletion cleanup. Not applied. Do not run this until it is approved.
--
-- Linked project metadata reports Storage v1.84.25, migration
-- unlock-object-versioning. On that release:
--   * storage migration 0017 drops storage.objects.objects_owner_fkey.
--   * storage migration 0018 adds owner_id text and does not reference auth.users.
--   * storage migration 0055 blocks DELETE FROM storage.objects unless
--     storage.allow_delete_query is true.
-- Auth v2.197.0 foreign keys to auth.users use ON DELETE CASCADE or SET NULL.
-- They do not block a user delete.
--
-- The blockers that remain in this schema are:
--   * public.companies.owner_id ON DELETE RESTRICT (companies_owner_id_fkey).
--     A company owner is refused. The company, its documents, and its logo stay.
--   * public.official_stories.created_by and official_user_id, which were
--     created without an ON DELETE action. This migration makes created_by
--     nullable ON DELETE SET NULL and official_user_id ON DELETE CASCADE.
--     official_user_id is never rewritten onto another account.
--
-- Private files removed for the deleted user only:
--   avatars/<user_id>/..., cv-files/<user_id>/..., verification-documents/<user_id>/...,
--   listing-images, listing-videos, and listing-inspections of listings that
--   still belong to that user after company listings are reassigned,
--   official-stories objects whose media_path belongs only to that user's
--   stories, and support-attachments stored under that user's tickets.
--
-- Left in place, with owner / owner_id cleared when those columns are real:
--   avatars/companies/<company_id>/..., company-documents, chat-attachments,
--   banner-images, category-images, and stories that belong to another
--   official account.

create or replace function private.prepare_auth_user_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_created_by_not_null boolean := false;
begin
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

do $$
begin
  if to_regclass('public.official_stories') is null then
    return;
  end if;

  alter table public.official_stories
    alter column created_by drop not null;

  alter table public.official_stories
    drop constraint if exists official_stories_created_by_fkey;
  alter table public.official_stories
    add constraint official_stories_created_by_fkey
    foreign key (created_by) references public.profiles (id) on delete set null;

  alter table public.official_stories
    drop constraint if exists official_stories_official_user_id_fkey;
  alter table public.official_stories
    add constraint official_stories_official_user_id_fkey
    foreign key (official_user_id) references public.profiles (id) on delete cascade;
end
$$;
