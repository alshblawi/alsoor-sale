-- Assign the existing Auth account alshblawi92@gmail.com as the single
-- administrator. The requested hmail.com address is not in auth.users;
-- this is the one existing account for that name. This does not create an
-- Auth user and does not add a client-callable way to write private.admin_users.
-- Apply this file in the Supabase SQL editor. Do not deploy it from the app.

create function public.current_user_is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_admin();
$$;

revoke all on function public.current_user_is_admin() from public, anon;
grant execute on function public.current_user_is_admin() to authenticated;

do $$
declare
  v_user uuid;
  v_current uuid;
  v_count integer;
  v_admins integer;
  v_updated integer;
begin
  select count(*) into v_count
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;

  if v_count > 1 then
    raise exception 'admin_email_ambiguous' using errcode = '23505';
  end if;

  if v_count = 0 then
    raise notice 'auth.users has no row for alshblawi92@gmail.com; no administrator was assigned and no user was created';
    return;
  end if;

  select u.id into v_user
  from auth.users u
  where u.email = 'alshblawi92@gmail.com'
    and u.deleted_at is null;

  select count(*) into v_admins from private.admin_users;
  if v_admins > 1 then
    raise exception 'admin_row_count' using errcode = '23514';
  end if;

  if v_admins = 1 then
    select a.user_id into v_current from private.admin_users a;
    if v_current = v_user then
      return;
    end if;
    update private.admin_users
    set user_id = v_user
    where user_id = v_current;
    get diagnostics v_updated = row_count;
    if v_updated <> 1 then
      raise exception 'admin_assignment_row_count' using errcode = '23514';
    end if;
    return;
  end if;

  insert into private.admin_users (user_id, note)
  values (v_user, 'Existing Auth account alshblawi92@gmail.com');
  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'admin_assignment_row_count' using errcode = '23514';
  end if;
end
$$;
