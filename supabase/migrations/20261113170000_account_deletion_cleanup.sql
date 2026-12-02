-- Account deletion was failing for ordinary users after the password check.
-- delete_own_account removes auth.users, and hosted storage.objects.owner
-- references auth.users with no cascade. Any avatar, listing file, chat
-- attachment, CV, or verification document owned by the user blocked the
-- delete. The exception handler only renamed the company-owner violation, so
-- the app showed the generic failure.
--
-- This keeps the same function signature, owner, and search_path. Company
-- owners and administrators are still refused. Company listings already
-- reassigned to the company owner keep their files. Personal files are
-- removed. Files that must stay (chat attachments and reassigned listing
-- media) have their owner cleared so the auth row can be deleted.
-- Official stories are not left pointing at a deleted profile.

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

  perform set_config('private.account_deletion', 'reassign', true);
  update public.listings l
  set owner_id = c.owner_id
  from public.companies c
  where l.company_id = c.id
    and l.owner_id = v_uid
    and c.owner_id is distinct from v_uid;

  -- A story published for another official account keeps that account.
  -- Stories this user owns are removed with the account.
  if to_regclass('public.official_stories') is not null then
    update public.official_stories
    set created_by = official_user_id
    where created_by = v_uid
      and official_user_id is distinct from v_uid;
    delete from public.official_stories
    where official_user_id = v_uid
       or created_by = v_uid;
  end if;

  if to_regclass('storage.objects') is not null
     and exists (
       select 1 from information_schema.columns
       where table_schema = 'storage'
         and table_name = 'objects'
         and column_name = 'owner'
     ) then
    delete from storage.objects o
    where o.bucket_id = 'avatars'
      and split_part(o.name, '/', 1) = v_uid::text;

    delete from storage.objects o
    where o.bucket_id in ('cv-files', 'verification-documents')
      and (
        o.owner = v_uid
        or split_part(o.name, '/', 1) = v_uid::text
      );

    delete from storage.objects o
    using public.listing_media m
    join public.listings l on l.id = m.listing_id
    where l.owner_id = v_uid
      and o.name = m.storage_path
      and o.bucket_id = case m.media_type
        when 'image' then 'listing-images'
        else 'listing-videos'
      end;

    update storage.objects
    set owner = null
    where owner = v_uid;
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
revoke all on function public.delete_own_account(text) from public, anon, authenticated, service_role;
grant execute on function public.delete_own_account(text) to authenticated;

-- created_by can outlive the author when the story belongs to another
-- official account. official_user_id still removes that account's stories.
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
