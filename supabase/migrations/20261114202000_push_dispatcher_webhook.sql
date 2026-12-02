-- Asks the push-dispatcher Edge Function to drain pending notifications.
--
-- The function is not deployed by this migration. Delivery starts only after
-- all of the following exist outside the database:
--   supabase functions deploy push-dispatcher
--   FIREBASE_SERVICE_ACCOUNT set as an Edge Function secret
--   vault secret push_dispatcher_url
--     (https://<project>.supabase.co/functions/v1/push-dispatcher)
--   vault secret push_dispatcher_bearer
--     (the service-role key; never put it in the Flutter app or this file)
--
-- A notification insert wakes one HTTP call for the whole statement. A
-- one-minute job retries rows whose lease expired. If pg_net or the vault
-- secrets are missing, the function returns without changing push_status.
-- claim_push_notifications still marks a row failed after five attempts.
--
-- Rollback: unschedule alsoor-push-dispatch, drop the trigger, and drop
-- private.dispatch_pending_pushes(). Do not run this file from the app.

create or replace function private.dispatch_pending_pushes()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_bearer text;
begin
  if not exists (select 1 from pg_extension where extname = 'pg_net') then
    raise notice 'pg_net is not available; pending pushes stay queued.';
    return;
  end if;
  if to_regclass('vault.decrypted_secrets') is null then
    raise notice 'vault.decrypted_secrets is not available; pending pushes stay queued.';
    return;
  end if;
  if not exists (
    select 1
    from public.notifications
    where push_status = 'pending'
      and push_attempt_count < 5
      and (push_lease_until is null or push_lease_until <= now())
  ) then
    return;
  end if;

  select decrypted_secret into v_url
  from vault.decrypted_secrets
  where name = 'push_dispatcher_url';
  select decrypted_secret into v_bearer
  from vault.decrypted_secrets
  where name = 'push_dispatcher_bearer';
  if v_url is null or v_url !~ '^https://' or v_bearer is null or length(v_bearer) < 20 then
    raise notice 'push dispatcher secrets are missing; pending pushes stay queued.';
    return;
  end if;

  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_bearer
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 8000
  );
end
$$;

revoke all on function private.dispatch_pending_pushes() from public, anon, authenticated;

create or replace function private.notifications_queue_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.dispatch_pending_pushes();
  return null;
end
$$;

revoke all on function private.notifications_queue_push() from public, anon, authenticated;

do $migration$
declare
  v_trigger text;
begin
  if to_regprocedure('private.dispatch_pending_pushes()') is not null
    and (
      pg_get_function_identity_arguments(
        to_regprocedure('private.dispatch_pending_pushes()')
      ) is distinct from ''
      or pg_get_function_result(
        to_regprocedure('private.dispatch_pending_pushes()')
      ) is distinct from 'void'
    )
  then
    raise exception
      'private.dispatch_pending_pushes() signature does not match 20261114202000';
  end if;

  if to_regprocedure('private.notifications_queue_push()') is not null
    and (
      pg_get_function_identity_arguments(
        to_regprocedure('private.notifications_queue_push()')
      ) is distinct from ''
      or pg_get_function_result(
        to_regprocedure('private.notifications_queue_push()')
      ) is distinct from 'trigger'
    )
  then
    raise exception
      'private.notifications_queue_push() signature does not match 20261114202000';
  end if;

  select pg_get_triggerdef(t.oid)
  into v_trigger
  from pg_trigger t
  where t.tgrelid = 'public.notifications'::regclass
    and t.tgname = 'notifications_queue_push'
    and not t.tgisinternal;

  if v_trigger is null then
    create trigger notifications_queue_push
    after insert on public.notifications
    for each statement
    execute function private.notifications_queue_push();
  elsif v_trigger is distinct from
    'CREATE TRIGGER notifications_queue_push AFTER INSERT ON public.notifications FOR EACH STATEMENT EXECUTE FUNCTION private.notifications_queue_push()'
  then
    raise exception
      'trigger notifications_queue_push does not match 20261114202000 (%)',
      v_trigger;
  end if;
end
$migration$;

do $$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_net') then
    raise notice 'pg_net is not available; the push webhook cannot call the Edge Function.';
  else
    execute 'create extension if not exists pg_net';
  end if;
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule private.dispatch_pending_pushes() every minute.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  if not exists (select 1 from cron.job where jobname = 'alsoor-push-dispatch') then
    perform cron.schedule(
      'alsoor-push-dispatch',
      '* * * * *',
      'select private.dispatch_pending_pushes()'
    );
  end if;
end
$$;
