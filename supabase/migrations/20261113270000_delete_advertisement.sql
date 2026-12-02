-- Local migration. Not applied to the remote database in this change.
--
-- Admin "remove" only set listings.status to 'removed'. The row and its
-- pinned_at value stayed, and RLS allows DELETE only for drafts, so a pinned
-- advertisement could not be removed from the database. This deletes that one
-- listing, its pin, and its own media. Other listings are not touched.
-- Suspend, restore, and pin remain on their existing functions.

create or replace function private.purge_listing(p_listing_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if to_regclass('storage.objects') is not null then
    perform set_config('storage.allow_delete_query', 'true', true);

    if to_regclass('public.listing_media') is not null then
      delete from storage.objects o
      using public.listing_media m
      where m.listing_id = p_listing_id
        and o.name = m.storage_path
        and o.bucket_id = case m.media_type
          when 'image' then 'listing-images'
          when 'video' then 'listing-videos'
          else null
        end
        and not exists (
          select 1
          from public.listing_media other_media
          where other_media.storage_path = m.storage_path
            and other_media.listing_id is distinct from p_listing_id
        );
    end if;

    if to_regclass('public.listing_inspections') is not null then
      delete from storage.objects o
      using public.listing_inspections report
      where report.listing_id = p_listing_id
        and o.bucket_id = 'listing-inspections'
        and o.name = report.storage_path
        and not exists (
          select 1
          from public.listing_inspections other_report
          where other_report.storage_path = report.storage_path
            and other_report.listing_id is distinct from p_listing_id
        );
    end if;
  end if;

  -- Favorites record a daily stat on delete. Doing that while the listing
  -- row is itself being deleted fails the stats foreign key, so clear them
  -- first, while this listing still exists.
  delete from public.favorites where listing_id = p_listing_id;
  delete from private.listing_view_dedupe where listing_id = p_listing_id;
  delete from public.listings where id = p_listing_id;
end
$$;

revoke all on function private.purge_listing(uuid)
  from public, anon, authenticated, service_role;

create or replace function public.delete_advertisement(p_listing_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
begin
  if auth.uid() is null
     or coalesce(auth.role(), '') is distinct from 'authenticated' then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if not private.is_admin() then
    perform private.assert_active_user();
  end if;

  select * into v_listing
  from public.listings
  where id = p_listing_id
  for update;
  if not found
     or (
       v_listing.owner_id is distinct from auth.uid()
       and not private.is_admin()
     ) then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;

  if private.is_admin() and v_listing.owner_id is distinct from auth.uid() then
    perform private.record_moderation_action(
      null, 'listing_remove', 'listing', p_listing_id, null);
    perform private.notify(
      v_listing.owner_id,
      'listing_moderated',
      'Listing moderation update',
      'تحديث بشأن إعلانك',
      null,
      null,
      jsonb_build_object('listing_id', p_listing_id, 'status', 'removed'),
      'listing',
      p_listing_id);
  end if;

  perform private.purge_listing(p_listing_id);
end
$$;

revoke all on function public.delete_advertisement(uuid)
  from public, anon, authenticated, service_role;
grant execute on function public.delete_advertisement(uuid) to authenticated;

-- Drafts stay deletable by their owner or an administrator. A published row
-- can be removed only through the functions above.
drop policy if exists "sellers delete drafts" on public.listings;
create policy "sellers delete drafts" on public.listings
  for delete
  to authenticated
  using (
    status = 'draft'
    and (
      owner_id = (select auth.uid())
      or (select private.is_admin())
    )
  );

create or replace function public.remove_listing(p_listing_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.delete_advertisement(p_listing_id);
end
$$;

create or replace function public.admin_moderate_listing(
  p_listing_id uuid,
  p_action text,
  p_reason text default null,
  p_case_id uuid default null
)
returns public.listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
begin
  perform private.assert_admin();
  select * into v_listing
  from public.listings
  where id = p_listing_id
  for update;
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;

  if p_action = 'remove' then
    perform private.record_moderation_action(
      p_case_id, 'listing_remove', 'listing', p_listing_id, p_reason);
    perform private.notify(
      v_listing.owner_id,
      'listing_moderated',
      'Listing moderation update',
      'تحديث بشأن إعلانك',
      p_reason,
      p_reason,
      jsonb_build_object('listing_id', p_listing_id, 'status', 'removed'),
      'listing',
      p_listing_id);
    perform private.purge_listing(p_listing_id);
    return v_listing;
  end if;

  case p_action
    when 'suspend' then
      update public.listings
      set status = 'suspended', moderation_reason = left(p_reason, 1000)
      where id = p_listing_id;
    when 'restore' then
      if v_listing.status <> 'suspended' then
        raise exception 'listing_not_suspended' using errcode = '23514';
      end if;
      perform private.restore_listing(p_listing_id);
    else
      raise exception 'invalid_action' using errcode = '22023';
  end case;

  select * into v_listing from public.listings where id = p_listing_id;
  perform private.record_moderation_action(
    p_case_id, 'listing_' || p_action, 'listing', p_listing_id, p_reason);
  perform private.notify(
    v_listing.owner_id,
    'listing_moderated',
    'Listing moderation update',
    'تحديث بشأن إعلانك',
    p_reason,
    p_reason,
    jsonb_build_object('listing_id', p_listing_id, 'status', v_listing.status),
    'listing',
    p_listing_id);
  return v_listing;
end
$$;
