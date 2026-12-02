-- Lease pending push notifications without marking them sent.
-- Preferences, mute, and dedupe stay in private.notify. This file only
-- lets the push dispatcher claim a row, then settle it after FCM answers.

alter table public.notifications
  add column push_lease_until timestamptz,
  add column push_attempt_count integer not null default 0,
  add column push_claim_token uuid,
  add constraint notifications_push_attempt_count_check
    check (push_attempt_count between 0 and 20);

-- Service role only. A row stays pending until complete_push_notification
-- records sent, skipped, or failed. An expired lease can be claimed again.
create function public.claim_push_notifications(p_limit integer default 20)
returns table (
  id uuid,
  user_id uuid,
  type public.notification_type,
  title_en text,
  title_ar text,
  body_en text,
  body_ar text,
  entity_type text,
  entity_id uuid,
  claim_token uuid,
  attempt_count integer
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 20);
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  return query
  with locked as (
    select n.id
    from public.notifications n
    where n.push_status = 'pending'
      and n.push_attempt_count < 5
      and (n.push_lease_until is null or n.push_lease_until <= now())
    order by n.created_at, n.id
    limit v_limit
    for update skip locked
  ),
  updated as (
    update public.notifications n
    set push_lease_until = now() + interval '3 minutes',
        push_attempt_count = n.push_attempt_count + 1,
        push_claim_token = gen_random_uuid()
    from locked
    where n.id = locked.id
    returning n.id, n.user_id, n.type, n.title_en, n.title_ar, n.body_en, n.body_ar,
      n.entity_type, n.entity_id, n.push_claim_token, n.push_attempt_count
  )
  select
    updated.id,
    updated.user_id,
    updated.type,
    updated.title_en,
    updated.title_ar,
    updated.body_en,
    updated.body_ar,
    updated.entity_type,
    updated.entity_id,
    updated.push_claim_token,
    updated.push_attempt_count
  from updated;
end
$$;

-- p_result: renew, sent, skipped, or retry. sent is stored only when this
-- call still holds the claim. retry keeps the row pending until the backoff
-- passes, and the fifth attempt is stored as failed.
create function public.complete_push_notification(
  p_id uuid,
  p_claim_token uuid,
  p_result text
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_attempts integer;
  v_count integer;
begin
  if coalesce(auth.role(), '') is distinct from 'service_role' then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_result is null or p_result not in ('renew', 'sent', 'skipped', 'retry') then
    raise exception 'invalid_push_result' using errcode = '23514';
  end if;

  if p_result = 'renew' then
    update public.notifications
    set push_lease_until = now() + interval '3 minutes'
    where id = p_id
      and push_claim_token = p_claim_token
      and push_status = 'pending';
    get diagnostics v_count = row_count;
    if v_count = 1 then
      return 'renewed';
    end if;
    return 'lost';
  end if;

  if p_result = 'retry' then
    select n.push_attempt_count into v_attempts
    from public.notifications n
    where n.id = p_id
      and n.push_claim_token = p_claim_token
      and n.push_status = 'pending'
    for update;
    if v_attempts is null then
      return 'lost';
    end if;
    if v_attempts >= 5 then
      update public.notifications
      set push_status = 'failed',
          push_lease_until = null,
          push_claim_token = null
      where id = p_id
        and push_claim_token = p_claim_token
        and push_status = 'pending';
      return 'failed';
    end if;
    update public.notifications
    set push_claim_token = null,
        push_lease_until = now() + make_interval(secs => least(300, 20 * v_attempts))
    where id = p_id
      and push_claim_token = p_claim_token
      and push_status = 'pending';
    return 'retry';
  end if;

  update public.notifications
  set push_status = p_result::public.push_status,
      push_lease_until = null,
      push_claim_token = null
  where id = p_id
    and push_claim_token = p_claim_token
    and push_status = 'pending';
  get diagnostics v_count = row_count;
  if v_count = 1 then
    return p_result;
  end if;
  return 'lost';
end
$$;

revoke all on function public.claim_push_notifications(integer)
  from public, anon, authenticated;
revoke all on function public.complete_push_notification(uuid, uuid, text)
  from public, anon, authenticated;
grant execute on function public.claim_push_notifications(integer) to service_role;
grant execute on function public.complete_push_notification(uuid, uuid, text) to service_role;
