-- forsale · 1400 · Storage buckets and policies
--
-- Bucket            Access   Path layout                               Writers
-- avatars           public   <user_id>/<file>                          the user
--                            companies/<company_id>/<file>             manage_company
-- listing-images    public   <listing_id>/<file>                       listing managers
-- listing-videos    public   <listing_id>/<file>                       listing managers
-- banner-images     public   <any>/<file>                              administrator
-- company-documents private  <company_id>/<file>                       manage_company (read: + admin)
-- chat-attachments  private  <conversation_id>/<sender_id>/<file>      conversation senders
-- cv-files          private  <user_id>/<file>                          the user (read: + employers applied to)
-- support-attachments private <ticket_id>/<uploader_id>/<file>         ticket owner, admin
--
-- Public buckets serve files by URL without RLS, so only non-sensitive media
-- may be stored there. Always use random (UUID) file names.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp']),
  ('listing-images', 'listing-images', true, 8388608, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('listing-videos', 'listing-videos', true, 104857600, array['video/mp4', 'video/quicktime']),
  ('banner-images', 'banner-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('company-documents', 'company-documents', false, 10485760, array['application/pdf', 'image/jpeg', 'image/png']),
  ('chat-attachments', 'chat-attachments', false, 26214400, array[
     'image/jpeg', 'image/png', 'image/webp', 'image/heic',
     'video/mp4', 'video/quicktime',
     'audio/mp4', 'audio/aac', 'audio/mpeg', 'audio/ogg', 'audio/webm',
     'application/pdf', 'application/msword',
     'application/vnd.openxmlformats-officedocument.wordprocessingml.document']),
  ('cv-files', 'cv-files', false, 5242880, array[
     'application/pdf', 'application/msword',
     'application/vnd.openxmlformats-officedocument.wordprocessingml.document']),
  ('support-attachments', 'support-attachments', false, 10485760, array[
     'image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create function private.path_segment(p_name text, p_index integer)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(split_part(p_name, '/', p_index), '')
$$;

create function private.can_write_listing_media(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.listings l
    where l.id = private.try_uuid(private.path_segment(p_name, 1))
      and l.status not in ('suspended', 'removed')
      and private.can_manage_listing(l.id, 'edit_listings')
  )
$$;

create function private.storage_object_deleted(p_bucket text, p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.storage_cleanup_queue q where q.bucket_id = p_bucket and q.object_name = p_name
  )
$$;

create function private.can_write_support_attachment(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.path_segment(p_name, 2) = auth.uid()::text
     and (private.is_admin() or exists (
       select 1 from public.support_tickets t
       where t.id = private.try_uuid(private.path_segment(p_name, 1))
         and t.user_id = auth.uid()
         and t.status <> 'closed'))
$$;

-- ---------------------------------------------------------------------------
-- Policies on storage.objects
-- ---------------------------------------------------------------------------

-- Public media buckets: readable by everyone through the API as well.
create policy "4sale public media read" on storage.objects for select
  to anon, authenticated
  using (bucket_id in ('avatars', 'listing-images', 'listing-videos', 'banner-images'));

-- avatars
create policy "4sale avatars insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'avatars' and (
    private.path_segment(name, 1) = (select auth.uid())::text
    or (private.path_segment(name, 1) = 'companies'
        and private.has_company_permission(private.try_uuid(private.path_segment(name, 2)), 'manage_company'))));
create policy "4sale avatars update" on storage.objects for update
  to authenticated
  using (bucket_id = 'avatars' and (
    private.path_segment(name, 1) = (select auth.uid())::text
    or (private.path_segment(name, 1) = 'companies'
        and private.has_company_permission(private.try_uuid(private.path_segment(name, 2)), 'manage_company'))))
  with check (bucket_id = 'avatars' and (
    private.path_segment(name, 1) = (select auth.uid())::text
    or (private.path_segment(name, 1) = 'companies'
        and private.has_company_permission(private.try_uuid(private.path_segment(name, 2)), 'manage_company'))));
create policy "4sale avatars delete" on storage.objects for delete
  to authenticated
  using (bucket_id = 'avatars' and (
    private.path_segment(name, 1) = (select auth.uid())::text
    or (private.path_segment(name, 1) = 'companies'
        and private.has_company_permission(private.try_uuid(private.path_segment(name, 2)), 'manage_company'))));

-- listing-images / listing-videos
create policy "4sale listing media insert" on storage.objects for insert
  to authenticated
  with check (bucket_id in ('listing-images', 'listing-videos') and private.can_write_listing_media(name));
create policy "4sale listing media update" on storage.objects for update
  to authenticated
  using (bucket_id in ('listing-images', 'listing-videos') and private.can_write_listing_media(name))
  with check (bucket_id in ('listing-images', 'listing-videos') and private.can_write_listing_media(name));
create policy "4sale listing media delete" on storage.objects for delete
  to authenticated
  using (bucket_id in ('listing-images', 'listing-videos')
         and private.can_manage_listing(private.try_uuid(private.path_segment(name, 1)), 'edit_listings'));

-- banner-images (administrator only)
create policy "4sale banner images insert" on storage.objects for insert
  to authenticated with check (bucket_id = 'banner-images' and (select private.is_admin()));
create policy "4sale banner images update" on storage.objects for update
  to authenticated
  using (bucket_id = 'banner-images' and (select private.is_admin()))
  with check (bucket_id = 'banner-images' and (select private.is_admin()));
create policy "4sale banner images delete" on storage.objects for delete
  to authenticated using (bucket_id = 'banner-images' and (select private.is_admin()));

-- company-documents (private; no updates; only the administrator deletes)
create policy "4sale company documents read" on storage.objects for select
  to authenticated
  using (bucket_id = 'company-documents' and (
    private.has_company_permission(private.try_uuid(private.path_segment(name, 1)), 'manage_company')
    or (select private.is_admin())));
create policy "4sale company documents insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'company-documents'
              and private.has_company_permission(private.try_uuid(private.path_segment(name, 1)), 'manage_company'));
create policy "4sale company documents delete" on storage.objects for delete
  to authenticated using (bucket_id = 'company-documents' and (select private.is_admin()));

-- chat-attachments (private)
create policy "4sale chat attachments read" on storage.objects for select
  to authenticated
  using (bucket_id = 'chat-attachments'
         and private.can_read_conversation(private.try_uuid(private.path_segment(name, 1)))
         and not private.storage_object_deleted(bucket_id, name));
create policy "4sale chat attachments insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'chat-attachments'
              and private.path_segment(name, 2) = (select auth.uid())::text
              and private.can_send_in_conversation(private.try_uuid(private.path_segment(name, 1))));
create policy "4sale chat attachments delete" on storage.objects for delete
  to authenticated
  using (bucket_id = 'chat-attachments' and private.path_segment(name, 2) = (select auth.uid())::text);

-- cv-files (private)
create policy "4sale cv files read" on storage.objects for select
  to authenticated
  using (bucket_id = 'cv-files' and (
    private.path_segment(name, 1) = (select auth.uid())::text
    or private.employer_can_read_cv(name)
    or (select private.is_admin())));
create policy "4sale cv files insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'cv-files' and private.path_segment(name, 1) = (select auth.uid())::text);
create policy "4sale cv files update" on storage.objects for update
  to authenticated
  using (bucket_id = 'cv-files' and private.path_segment(name, 1) = (select auth.uid())::text)
  with check (bucket_id = 'cv-files' and private.path_segment(name, 1) = (select auth.uid())::text);
create policy "4sale cv files delete" on storage.objects for delete
  to authenticated
  using (bucket_id = 'cv-files' and private.path_segment(name, 1) = (select auth.uid())::text);

-- support-attachments (private)
create policy "4sale support attachments read" on storage.objects for select
  to authenticated
  using (bucket_id = 'support-attachments' and (
    private.is_ticket_owner(private.try_uuid(private.path_segment(name, 1)))
    or (select private.is_admin())));
create policy "4sale support attachments insert" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'support-attachments' and private.can_write_support_attachment(name));
create policy "4sale support attachments delete" on storage.objects for delete
  to authenticated using (bucket_id = 'support-attachments' and (select private.is_admin()));
