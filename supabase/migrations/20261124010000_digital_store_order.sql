-- Unlimited administrator ordering for every digital store.
-- Existing stores, logos, owners, links, subscriptions, and media stay.
-- Visible order is display_order, then id. Names never decide the rank.
-- Positions are parked above 1000000000 before they are written back to
-- 1..N, so the unique index is never violated during an update.
-- This file is not applied automatically.

create or replace function private.pause_store_order_triggers()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  alter table public.digital_stores disable trigger digital_stores_protect;
  alter table public.digital_stores disable trigger digital_stores_updated;
end
$$;

create or replace function private.resume_store_order_triggers()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  alter table public.digital_stores enable trigger digital_stores_protect;
  alter table public.digital_stores enable trigger digital_stores_updated;
end
$$;

create or replace function private.freeze_digital_store_positions()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.digital_stores
    where display_order >= 1000000000
  ) then
    raise exception 'store_order_range' using errcode = '23514';
  end if;

  update public.digital_stores as store
  set display_order = ranked.position + 1000000000
  from (
    select id,
           row_number() over (order by display_order, id) as position
    from public.digital_stores
  ) as ranked
  where store.id = ranked.id;

  update public.digital_stores
  set display_order = display_order - 1000000000
  where display_order >= 1000000000;
end
$$;

revoke all on function private.pause_store_order_triggers() from public, anon, authenticated;
revoke all on function private.resume_store_order_triggers() from public, anon, authenticated;
revoke all on function private.freeze_digital_store_positions() from public, anon, authenticated;

do $rank$
begin
  perform private.pause_store_order_triggers();
  alter table public.digital_stores
    drop constraint if exists digital_stores_display_order_check;
  perform private.freeze_digital_store_positions();
  perform private.resume_store_order_triggers();
exception
  when others then
    perform private.resume_store_order_triggers();
    raise;
end
$rank$;

alter table public.digital_stores
  drop constraint if exists digital_stores_display_order_check;

alter table public.digital_stores
  add constraint digital_stores_display_order_check
  check (display_order >= 1);

create unique index if not exists digital_stores_display_order_key
  on public.digital_stores (display_order);

create or replace function private.assign_digital_store_position()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' and new.display_order < 1 then
    perform pg_advisory_xact_lock(hashtextextended('alsoor.digital_store_order', 0));
    select coalesce(max(display_order), 0) + 1
      into new.display_order
    from public.digital_stores;
  end if;
  return new;
end
$$;

drop trigger if exists digital_stores_assign_position on public.digital_stores;
create trigger digital_stores_assign_position
  before insert on public.digital_stores
  for each row execute function private.assign_digital_store_position();

revoke all on function private.assign_digital_store_position() from public, anon, authenticated;

create or replace function public.admin_set_store_position(
  p_id uuid,
  p_position integer
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old integer;
  v_count integer;
begin
  perform private.assert_admin();
  perform pg_advisory_xact_lock(hashtextextended('alsoor.digital_store_order', 0));
  if p_id is null then
    raise exception 'store_unavailable' using errcode = 'P0002';
  end if;
  if exists (
    select 1 from public.digital_stores where display_order >= 1000000000
  ) then
    raise exception 'store_order_range' using errcode = '23514';
  end if;
  perform id from public.digital_stores order by id for update;
  select count(*) into v_count from public.digital_stores;
  select ranked.pos
    into v_old
  from (
    select id, row_number() over (order by display_order, id) as pos
    from public.digital_stores
  ) as ranked
  where ranked.id = p_id;
  if v_old is null then
    raise exception 'store_unavailable' using errcode = 'P0002';
  end if;
  if p_position is null or p_position < 1 or p_position > v_count then
    raise exception 'store_order' using errcode = '23514';
  end if;
  if p_position = v_old then
    return;
  end if;

  update public.digital_stores
  set display_order = display_order + 1000000000;

  update public.digital_stores as store
  set display_order = moved.new_pos
  from (
    select ranked.id,
      case
        when ranked.id = p_id then p_position
        when v_old < p_position
             and ranked.pos > v_old
             and ranked.pos <= p_position then ranked.pos - 1
        when v_old > p_position
             and ranked.pos >= p_position
             and ranked.pos < v_old then ranked.pos + 1
        else ranked.pos
      end as new_pos
    from (
      select id, row_number() over (order by display_order, id) as pos
      from public.digital_stores
    ) as ranked
  ) as moved
  where store.id = moved.id;
end
$$;

revoke all on function public.admin_set_store_position(uuid, integer) from public, anon;
grant execute on function public.admin_set_store_position(uuid, integer) to authenticated;

create or replace function public.admin_save_external_store(
  p_id uuid,
  p_name text,
  p_url text,
  p_logo text,
  p_published boolean,
  p_order integer
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := private.assert_admin();
  v_name text := btrim(p_name);
  v_url text := btrim(p_url);
  v_status public.digital_store_status;
  v_slug text;
  v_order integer;
begin
  if p_id is null then
    raise exception 'store_id' using errcode = '23514';
  end if;
  if v_name is null or char_length(v_name) < 2 or char_length(v_name) > 80 then
    raise exception 'store_name' using errcode = '23514';
  end if;
  if not private.is_public_https_url(v_url) then
    raise exception 'invalid_store_website' using errcode = '23514';
  end if;
  if p_logo is null
    or p_logo !~ ('^' || p_id::text || '/logo-[A-Za-z0-9._-]{1,80}\.(jpg|jpeg|png|webp)$')
  then
    raise exception 'store_logo_path' using errcode = '23514';
  end if;
  if not private.storage_object_exists('store-images', p_logo) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  -- Older clients still send p_order. Position changes go through
  -- admin_set_store_position so a save cannot skip the shift.
  v_status := case
    when coalesce(p_published, false) then 'active'::public.digital_store_status
    else 'suspended'::public.digital_store_status
  end;
  if exists (select 1 from public.digital_stores where id = p_id) then
    update public.digital_stores
      set name = v_name,
          external_website_url = v_url,
          logo_path = p_logo,
          status = v_status,
          store_type = 'external',
          updated_at = now()
      where id = p_id;
  else
    perform pg_advisory_xact_lock(hashtextextended('alsoor.digital_store_order', 0));
    select coalesce(max(display_order), 0) + 1
      into v_order
    from public.digital_stores;
    v_slug := 'store-' || substr(replace(p_id::text, '-', ''), 1, 12);
    insert into public.digital_stores (
      id, owner_id, slug, name, description, logo_path, status, is_open,
      created_by, store_type, external_website_url, display_order
    ) values (
      p_id, null, v_slug, v_name, '', p_logo, v_status, true,
      v_admin, 'external', v_url, v_order
    );
  end if;
  return p_id;
end
$$;

revoke all on function public.admin_save_external_store(uuid, text, text, text, boolean, integer) from public;
grant execute on function public.admin_save_external_store(uuid, text, text, text, boolean, integer) to authenticated;

create or replace function public.admin_delete_store(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := private.assert_admin();
  v_name text;
  v_slug text;
  v_type text;
begin
  if p_id is null then
    raise exception 'store_unavailable' using errcode = 'P0002';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('alsoor.digital_store_order', 0));

  select name, slug, store_type
    into v_name, v_slug, v_type
  from public.digital_stores
  where id = p_id
  for update;
  if not found then
    raise exception 'store_unavailable' using errcode = 'P0002';
  end if;

  delete from storage.objects as object
  where object.bucket_id in ('store-images', 'store-videos')
    and object.name like p_id::text || '/%'
    and position('..' in object.name) = 0
    and not exists (
      select 1
      from public.digital_stores store
      where store.id <> p_id
        and (
          store.logo_path = object.name
          or store.banner_path = object.name
        )
    )
    and not exists (
      select 1
      from public.store_product_media media
      where media.store_id <> p_id
        and media.storage_path = object.name
    );

  delete from public.store_orders
  where store_id = p_id;

  perform set_config('alsoor.purge_store', p_id::text, true);
  delete from public.store_audit_logs
  where store_id = p_id;

  delete from public.digital_stores
  where id = p_id;

  if exists (
    select 1 from public.digital_stores where display_order >= 1000000000
  ) then
    raise exception 'store_order_range' using errcode = '23514';
  end if;

  update public.digital_stores
  set display_order = display_order + 1000000000;

  update public.digital_stores as store
  set display_order = ranked.position
  from (
    select id, row_number() over (order by display_order, id) as position
    from public.digital_stores
  ) as ranked
  where store.id = ranked.id;

  perform private.log_admin_action(
    'store_deleted',
    'digital_store',
    p_id,
    jsonb_build_object(
      'admin_id', v_admin,
      'name', v_name,
      'slug', v_slug,
      'store_type', v_type
    )
  );
end
$$;

revoke all on function public.admin_delete_store(uuid) from public, anon;
grant execute on function public.admin_delete_store(uuid) to authenticated;
