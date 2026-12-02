-- New listing photos stop at 5, and a new or replaced listing video stops
-- at 30 seconds. Rows already stored are not deleted and are not rewritten.
-- An older listing may still keep up to 10 images in positions 0–9, and a
-- video already stored may stay longer than 30 seconds until its duration
-- changes. One video per listing is unchanged. Story videos stay at 60
-- seconds. The column check still allows durations up to 180 so an existing
-- longer video remains valid.

create or replace function private.listing_media_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.listing_status;
  v_images integer;
begin
  if auth.uid() is not null and not private.can_manage_listing(new.listing_id, 'edit_listings') then
    raise exception 'listing_not_found' using errcode = '42501';
  end if;
  select l.status into v_status from public.listings l where l.id = new.listing_id for update;
  if v_status in ('suspended', 'removed') then
    raise exception 'listing_locked' using errcode = '23514';
  end if;
  if new.media_type = 'image' then
    select count(*) into v_images from public.listing_media m
    where m.listing_id = new.listing_id and m.media_type = 'image';
    if v_images >= 5 then
      raise exception 'listing_image_limit_reached' using errcode = '23514',
        detail = 'A listing can have at most 5 new images.';
    end if;
  elsif exists (select 1 from public.listing_media m where m.listing_id = new.listing_id and m.media_type = 'video') then
    raise exception 'listing_video_limit_reached' using errcode = '23514',
      detail = 'A listing can have at most 1 video.';
  end if;
  if not private.storage_object_exists(
       case new.media_type when 'image' then 'listing-images' else 'listing-videos' end,
       new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  return new;
end
$$;

create or replace function private.enforce_listing_video_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.media_type <> 'video' then
    return new;
  end if;
  -- Keeping a stored video does not change its duration, so an older clip
  -- longer than 30 seconds can stay.
  if tg_op = 'UPDATE' and new.duration_seconds is not distinct from old.duration_seconds then
    return new;
  end if;
  if new.duration_seconds is null
     or new.duration_seconds <= 0
     or new.duration_seconds > 30 then
    raise exception 'video_too_long' using errcode = '23514';
  end if;
  return new;
end
$$;

create or replace function public.apply_listing_media(
  p_listing_id uuid,
  p_images jsonb,
  p_video jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings := private.lock_managed_listing(p_listing_id, 'edit_listings');
  v_item jsonb;
  v_index integer := 0;
  v_id uuid;
  v_keep uuid[] := array[]::uuid[];
  v_keep_position smallint[] := array[]::smallint[];
  v_new_path text[] := array[]::text[];
  v_new_mime text[] := array[]::text[];
  v_new_size bigint[] := array[]::bigint[];
  v_new_position smallint[] := array[]::smallint[];
  v_path text;
  v_mime text;
  v_size bigint;
  v_action text;
  v_duration numeric;
  v_updated integer;
  v_existing_images integer;
begin
  if v_listing.status in ('suspended', 'removed') then
    raise exception 'listing_locked' using errcode = '23514';
  end if;
  if jsonb_typeof(p_images) <> 'array'
     or jsonb_array_length(p_images) < 1
     or jsonb_array_length(p_images) > 10 then
    raise exception 'invalid_media_order' using errcode = '23514';
  end if;

  perform 1
  from public.listing_media
  where listing_id = p_listing_id
  order by id
  for update;

  for v_item in select value from jsonb_array_elements(p_images) loop
    if v_item ? 'id' then
      if (v_item ->> 'id') !~* '^[0-9a-f-]{36}$' then
        raise exception 'invalid_media_order' using errcode = '23514';
      end if;
      v_id := (v_item ->> 'id')::uuid;
      if v_id = any (v_keep) or not exists (
        select 1 from public.listing_media m
        where m.id = v_id
          and m.listing_id = p_listing_id
          and m.media_type = 'image'
      ) then
        raise exception 'invalid_media_order' using errcode = '23514';
      end if;
      v_keep := v_keep || v_id;
      v_keep_position := v_keep_position || v_index::smallint;
    else
      v_path := v_item ->> 'storage_path';
      v_mime := v_item ->> 'mime_type';
      v_size := (v_item ->> 'size_bytes')::bigint;
      if v_path is null
         or v_path not like (p_listing_id::text || '/%')
         or position('..' in v_path) > 0
         or v_mime not in ('image/jpeg', 'image/png', 'image/webp', 'image/heic')
         or v_size is null
         or v_size <= 0
         or v_size > 8388608 then
        raise exception 'invalid_media_order' using errcode = '23514';
      end if;
      v_new_path := v_new_path || v_path;
      v_new_mime := v_new_mime || v_mime;
      v_new_size := v_new_size || v_size;
      v_new_position := v_new_position || v_index::smallint;
    end if;
    v_index := v_index + 1;
  end loop;

  select count(*)::integer into v_existing_images
  from public.listing_media m
  where m.listing_id = p_listing_id and m.media_type = 'image';
  if coalesce(array_length(v_new_path, 1), 0) > 0 and v_index > 5 then
    raise exception 'listing_image_limit_reached' using errcode = '23514';
  end if;
  if v_index > greatest(5, v_existing_images) then
    raise exception 'listing_image_limit_reached' using errcode = '23514';
  end if;

  delete from public.listing_media m
  where m.listing_id = p_listing_id
    and m.media_type = 'image'
    and not (m.id = any (v_keep));

  if cardinality(v_keep) > 0 then
    set constraints public.listing_media_type_position_check deferred;

    update public.listing_media
    set position = position + 10
    where listing_id = p_listing_id
      and media_type = 'image'
      and id = any (v_keep);
    get diagnostics v_updated = row_count;
    if v_updated <> cardinality(v_keep) then
      raise exception 'invalid_media_order' using errcode = '23514';
    end if;

    update public.listing_media m
    set position = u.position
    from unnest(v_keep, v_keep_position) as u(id, position)
    where m.id = u.id
      and m.listing_id = p_listing_id
      and m.media_type = 'image';
    get diagnostics v_updated = row_count;
    if v_updated <> cardinality(v_keep) then
      raise exception 'invalid_media_order' using errcode = '23514';
    end if;

    set constraints public.listing_media_type_position_check immediate;
  end if;

  if cardinality(v_new_path) > 0 then
    insert into public.listing_media (
      listing_id, media_type, storage_path, position, size_bytes, mime_type
    )
    select
      p_listing_id,
      'image',
      n.path,
      n.position,
      n.size_bytes,
      n.mime_type
    from unnest(v_new_path, v_new_mime, v_new_size, v_new_position)
      as n(path, mime_type, size_bytes, position);
  end if;

  v_action := coalesce(p_video ->> 'action', 'keep');
  if v_action = 'delete' then
    delete from public.listing_media m
    where m.listing_id = p_listing_id and m.media_type = 'video';
  elsif v_action = 'set' then
    v_path := p_video ->> 'storage_path';
    v_mime := p_video ->> 'mime_type';
    v_size := (p_video ->> 'size_bytes')::bigint;
    v_duration := nullif(p_video ->> 'duration_seconds', '')::numeric;
    if v_path is null
       or v_path not like (p_listing_id::text || '/%')
       or position('..' in v_path) > 0
       or v_mime not in ('video/mp4', 'video/quicktime')
       or v_size is null
       or v_size <= 0
       or v_size > 104857600
       or v_duration is null
       or v_duration <= 0
       or v_duration > 30 then
      raise exception 'invalid_media_order' using errcode = '23514';
    end if;
    delete from public.listing_media m
    where m.listing_id = p_listing_id and m.media_type = 'video';
    insert into public.listing_media (
      listing_id, media_type, storage_path, size_bytes, mime_type, duration_seconds
    ) values (
      p_listing_id, 'video', v_path, v_size, v_mime, v_duration
    );
  elsif v_action <> 'keep' then
    raise exception 'invalid_media_order' using errcode = '23514';
  end if;
end
$$;
