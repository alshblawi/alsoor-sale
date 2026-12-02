-- Permanent deletion of one digital store. Not applied from the app.
-- Hide and show stay on admin_save_external_store. This removes only the
-- chosen store, its own rows, and storage objects under that store's folder.
-- Store audit rows are append-only. A transaction-local setting lets this
-- command remove the rows of the store being deleted and no others.

create or replace function private.store_audit_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'DELETE'
     and current_setting('alsoor.purge_store', true) = old.store_id::text then
    return old;
  end if;
  raise exception 'append_only_table'
    using errcode = '42501',
          detail = format('%I is append-only.', tg_table_name);
end
$$;

drop trigger if exists store_audit_append_only on public.store_audit_logs;
create trigger store_audit_append_only
  before update or delete on public.store_audit_logs
  for each row execute function private.store_audit_guard();

revoke all on function private.store_audit_guard() from public, anon, authenticated;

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
