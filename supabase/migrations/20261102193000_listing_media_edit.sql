-- Atomic photo reorder and video replacement for a seller's own listing.
--
-- listing_media_image_position_key stays the partial unique index
--   (listing_id, position) WHERE media_type = 'image'.
-- listing_media_one_video_key stays the partial unique index
--   (listing_id) WHERE media_type = 'video'.
-- Neither index is dropped or replaced. A direct assignment that swaps two
-- image positions raises 23505, because that index is checked for each row.
--
-- Kept images are therefore moved in two steps. Their current positions are
-- inside 0..9, so adding 10 parks them on 10..19 without colliding with each
-- other or with the final slots. The same rows are then assigned the final
-- positions. CHECK constraints cannot be deferred, so the table check allows
-- the temporary park (0..19) and a deferrable constraint trigger still
-- rejects an image position outside 0..9. This function defers that trigger
-- for the park, then makes it immediate before returning. Kept rows are
-- updated in place, so their storage files are not queued for cleanup. Rows
-- that are actually removed still enqueue storage cleanup, and that queue
-- insert rolls back when this function fails.
--
-- Apply this file in the Supabase SQL editor. Do not treat it as deployed.

do $$
declare
  v_name text;
  v_count integer;
begin
  select count(*), min(c.conname)
    into v_count, v_name
  from pg_constraint c
  join pg_class t on t.oid = c.conrelid
  join pg_namespace n on n.oid = t.relnamespace
  where n.nspname = 'public'
    and t.relname = 'listing_media'
    and c.contype = 'c'
    and pg_get_constraintdef(c.oid) like '%position%'
    and pg_get_constraintdef(c.oid) like '%image%'
    and pg_get_constraintdef(c.oid) like '%video%';
  if v_count <> 1 then
    raise exception 'listing_media_position_check_missing (% found)', v_count;
  end if;
  execute format('alter table public.listing_media drop constraint %I', v_name);
end
$$;

-- 10..19 is only a parking range for the reorder below. The constraint
-- trigger rejects those positions before a statement commits.
alter table public.listing_media
  add constraint listing_media_type_shape_check
  check (
    (media_type = 'image' and position between 0 and 19 and mime_type like 'image/%')
    or (media_type = 'video' and position is null and mime_type like 'video/%')
  );

create function private.listing_media_position_check()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Read the current row. A deferred park event still runs after the final
  -- position has been written, so NEW from the park statement is stale.
  if exists (
    select 1
    from public.listing_media m
    where m.id = new.id
      and m.media_type = 'image'
      and m.position not between 0 and 9
  ) then
    raise exception 'listing_media_type_position_check' using errcode = '23514';
  end if;
  return null;
end
$$;

revoke all on function private.listing_media_position_check() from public, anon, authenticated;
grant execute on function private.listing_media_position_check() to authenticated, service_role;

create constraint trigger listing_media_type_position_check
after insert or update of position, media_type on public.listing_media
deferrable initially immediate
for each row
execute function private.listing_media_position_check();

create function public.apply_listing_media(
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
begin
  if v_listing.status in ('suspended', 'removed') then
    raise exception 'listing_locked' using errcode = '23514';
  end if;
  if jsonb_typeof(p_images) <> 'array'
     or jsonb_array_length(p_images) < 1
     or jsonb_array_length(p_images) > 10 then
    raise exception 'invalid_media_order' using errcode = '23514';
  end if;

  -- Hold this listing's media rows, in a stable order, for the whole change.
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

  delete from public.listing_media m
  where m.listing_id = p_listing_id
    and m.media_type = 'image'
    and not (m.id = any (v_keep));

  if cardinality(v_keep) > 0 then
    -- Park kept images outside 0..9, then assign the final order. Both
    -- writes touch the same rows and leave the partial unique indexes valid
    -- after every row.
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
       or (v_duration is not null and (v_duration <= 0 or v_duration > 180)) then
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

-- CREATE FUNCTION grants EXECUTE to PUBLIC. Supabase also grants new
-- functions to anon and authenticated through default privileges. Leave
-- this callable by signed-in users and service_role only.
revoke all on function public.apply_listing_media(uuid, jsonb, jsonb)
  from public, anon, authenticated;
grant execute on function public.apply_listing_media(uuid, jsonb, jsonb) to authenticated;
grant execute on function public.apply_listing_media(uuid, jsonb, jsonb) to service_role;
