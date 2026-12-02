-- Identity verification requests. Not deployed.
-- Existing profiles.is_verified rows and admin_set_profile_verification are
-- unchanged. Approval calls that existing administrator function.
--
-- Approved retention, enforced by purge_verification_documents():
--   rejected: 30 days after decided_at, then the photographs are queued
--   revoked: 30 days after revoked_at, and only while the account is
--            unverified
--   verified, pending, and resubmission_required: no automatic deletion
-- Decisions and verification_request_events are never deleted.
-- This function is not scheduled. No production files are removed here.

create type public.verification_request_status as enum (
  'pending',
  'approved',
  'rejected',
  'resubmission_required'
);

create table public.verification_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  status public.verification_request_status not null default 'pending',
  identity_path text,
  selfie_path text,
  consent_at timestamptz not null,
  submitted_at timestamptz,
  decided_at timestamptz,
  revoked_at timestamptz,
  decided_by uuid,
  decision_reason text check (decision_reason is null or char_length(decision_reason) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (identity_path is null or identity_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/identity\.(jpg|jpeg|png|webp)$'),
  check (selfie_path is null or selfie_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/selfie\.(jpg|jpeg|png|webp)$'),
  check (identity_path is null or split_part(identity_path, '/', 1) = user_id::text),
  check (selfie_path is null or split_part(selfie_path, '/', 1) = user_id::text),
  check (identity_path is null or split_part(identity_path, '/', 2) = id::text),
  check (selfie_path is null or split_part(selfie_path, '/', 2) = id::text)
);

create unique index verification_requests_one_pending
  on public.verification_requests (user_id)
  where status = 'pending';

create index verification_requests_queue_idx
  on public.verification_requests (submitted_at desc)
  where status = 'pending' and submitted_at is not null;

create table public.verification_request_events (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.verification_requests (id) on delete cascade,
  actor_id uuid,
  event_type text not null check (event_type in (
    'submitted', 'approved', 'rejected', 'resubmission_required', 'documents_purged'
  )),
  reason text check (reason is null or char_length(reason) <= 1000),
  created_at timestamptz not null default now()
);

create index verification_request_events_request_idx
  on public.verification_request_events (request_id, created_at);

create trigger verification_request_events_append_only
  before update or delete on public.verification_request_events
  for each row execute function private.prevent_mutation();

create table private.verification_retention_policy (
  rule text primary key check (rule in (
    'rejected', 'revoked', 'verified', 'pending', 'resubmission_required'
  )),
  retain_interval interval,
  automatic_deletion boolean not null,
  check (
    (automatic_deletion and retain_interval = interval '30 days')
    or (not automatic_deletion and retain_interval is null)
  )
);
revoke all on private.verification_retention_policy from public, anon, authenticated;

insert into private.verification_retention_policy (rule, retain_interval, automatic_deletion)
values
  ('rejected', interval '30 days', true),
  ('revoked', interval '30 days', true),
  ('verified', null, false),
  ('pending', null, false),
  ('resubmission_required', null, false);

create function private.note_profile_verification_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.is_verified is true and new.is_verified is not true then
    update public.verification_requests
    set revoked_at = now()
    where user_id = new.id
      and status = 'approved'
      and (identity_path is not null or selfie_path is not null);
  elsif old.is_verified is not true and new.is_verified is true then
    update public.verification_requests
    set revoked_at = null
    where user_id = new.id
      and status = 'approved'
      and revoked_at is not null;
  end if;
  return new;
end
$$;

revoke all on function private.note_profile_verification_change() from public, anon, authenticated;

create trigger profiles_note_verification_revocation
  after update of is_verified on public.profiles
  for each row execute function private.note_profile_verification_change();

alter table public.verification_requests enable row level security;
alter table public.verification_request_events enable row level security;

revoke all on public.verification_requests from public, anon, authenticated;
revoke all on public.verification_request_events from public, anon, authenticated;
grant select on public.verification_requests to authenticated;
grant select on public.verification_request_events to authenticated;

create policy "verification requests are private"
  on public.verification_requests
  for select
  to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));

create policy "verification history is private"
  on public.verification_request_events
  for select
  to authenticated
  using (
    (select private.is_admin())
    or exists (
      select 1
      from public.verification_requests request
      where request.id = request_id
        and request.user_id = (select auth.uid())
    )
  );

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'verification-documents',
  'verification-documents',
  false,
  8388608,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create or replace function private.verification_object_owned(
  p_request_id uuid,
  p_name text
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.verification_requests request
    where request.id = p_request_id
      and request.user_id = auth.uid()
      and request.status = 'pending'
      and request.submitted_at is null
      and split_part(p_name, '/', 1) = auth.uid()::text
      and split_part(p_name, '/', 2) = p_request_id::text
  )
$$;

drop policy if exists "verification documents read" on storage.objects;
create policy "verification documents read" on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'verification-documents'
    and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/(identity|selfie)\.(jpg|jpeg|png|webp)$'
    and name !~ '\.\.'
    and (
      split_part(name, '/', 1) = (select auth.uid())::text
      or (select private.is_admin())
    )
  );

drop policy if exists "verification documents insert" on storage.objects;
create policy "verification documents insert" on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'verification-documents'
    and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/(identity|selfie)\.(jpg|jpeg|png|webp)$'
    and name !~ '\.\.'
    and private.verification_object_owned(
      private.try_uuid(split_part(name, '/', 2)),
      name
    )
  );

drop policy if exists "verification documents update" on storage.objects;
create policy "verification documents update" on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'verification-documents'
    and private.verification_object_owned(
      private.try_uuid(split_part(name, '/', 2)),
      name
    )
  )
  with check (
    bucket_id = 'verification-documents'
    and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/(identity|selfie)\.(jpg|jpeg|png|webp)$'
    and private.verification_object_owned(
      private.try_uuid(split_part(name, '/', 2)),
      name
    )
  );

drop policy if exists "verification documents delete" on storage.objects;
create policy "verification documents delete" on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'verification-documents'
    and (
      (select private.is_admin())
      or private.verification_object_owned(
        private.try_uuid(split_part(name, '/', 2)),
        name
      )
    )
  );

create or replace function private.assert_verification_applicant()
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_profile public.profiles;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if not exists (
    select 1
    from auth.users account
    where account.id = v_user
      and account.email_confirmed_at is not null
      and account.deleted_at is null
      and (account.banned_until is null or account.banned_until <= now())
  ) then
    raise exception 'email_unconfirmed' using errcode = '42501';
  end if;
  select * into v_profile
  from public.profiles
  where id = v_user;
  if not found or v_profile.status <> 'active' then
    raise exception 'profile_not_eligible' using errcode = '23514';
  end if;
  if v_profile.is_verified then
    raise exception 'already_verified' using errcode = '23514';
  end if;
  if exists (
    select 1
    from public.listings listing
    join public.listing_fraud_flags flag on flag.listing_id = listing.id
    where listing.owner_id = v_user
      and flag.status = 'confirmed'
  ) then
    raise exception 'profile_not_eligible' using errcode = '23514';
  end if;
  return v_user;
end
$$;

create or replace function public.start_verification_request(p_consent boolean)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_existing uuid;
begin
  v_user := private.assert_verification_applicant();
  if p_consent is not true then
    raise exception 'consent_required' using errcode = '23514';
  end if;
  select id into v_existing
  from public.verification_requests
  where user_id = v_user
    and status = 'pending'
  order by created_at desc
  limit 1;
  if v_existing is not null then
    if exists (
      select 1
      from public.verification_requests
      where id = v_existing
        and submitted_at is not null
    ) then
      raise exception 'duplicate_pending_request' using errcode = '23505';
    end if;
    return v_existing;
  end if;
  insert into public.verification_requests (user_id, consent_at)
  values (v_user, now())
  returning id into v_existing;
  return v_existing;
end
$$;

create or replace function private.verification_file_ok(
  p_user uuid,
  p_request uuid,
  p_path text,
  p_kind text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_meta jsonb;
  v_size numeric;
  v_type text;
begin
  if p_path is null
    or p_path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/(identity|selfie)\.(jpg|jpeg|png|webp)$'
    or split_part(p_path, '/', 1) is distinct from p_user::text
    or split_part(p_path, '/', 2) is distinct from p_request::text
    or split_part(split_part(p_path, '/', 3), '.', 1) is distinct from p_kind
  then
    return false;
  end if;
  select metadata into v_meta
  from storage.objects
  where bucket_id = 'verification-documents'
    and name = p_path;
  if v_meta is null then
    return false;
  end if;
  v_size := nullif(v_meta->>'size', '')::numeric;
  v_type := lower(coalesce(v_meta->>'mimetype', ''));
  return v_size is not null
    and v_size > 0
    and v_size <= 8388608
    and v_type in ('image/jpeg', 'image/png', 'image/webp');
end
$$;

create or replace function public.complete_verification_request(
  p_request_id uuid,
  p_identity_path text,
  p_selfie_path text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_request public.verification_requests;
begin
  v_user := private.assert_verification_applicant();
  select * into v_request
  from public.verification_requests
  where id = p_request_id
    and user_id = v_user
  for update;
  if not found or v_request.status <> 'pending' or v_request.submitted_at is not null then
    raise exception 'verification_not_open' using errcode = '23514';
  end if;
  if not private.verification_file_ok(v_user, p_request_id, p_identity_path, 'identity')
    or not private.verification_file_ok(v_user, p_request_id, p_selfie_path, 'selfie')
  then
    raise exception 'verification_file_rejected' using errcode = '23514';
  end if;
  update public.verification_requests
  set identity_path = p_identity_path,
      selfie_path = p_selfie_path,
      submitted_at = now(),
      updated_at = now()
  where id = p_request_id;
  insert into public.verification_request_events (request_id, actor_id, event_type)
  values (p_request_id, v_user, 'submitted');
end
$$;

create or replace function public.my_verification_request()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_row jsonb;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  select jsonb_build_object(
    'id', request.id,
    'status', request.status,
    'submitted', request.submitted_at is not null,
    'reason', request.decision_reason,
    'identity_path', request.identity_path,
    'selfie_path', request.selfie_path,
    'submitted_at', request.submitted_at
  )
  into v_row
  from public.verification_requests request
  where request.user_id = v_user
  order by request.created_at desc
  limit 1;
  return v_row;
end
$$;

create or replace function public.admin_list_verification_requests()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return coalesce((
    select jsonb_agg(item order by item->>'submitted_at' desc nulls last)
    from (
      select jsonb_build_object(
        'id', request.id,
        'user_id', request.user_id,
        'name', profile.display_name,
        'email', account.email,
        'status', request.status,
        'submitted_at', request.submitted_at,
        'reason', request.decision_reason,
        'identity_path', request.identity_path,
        'selfie_path', request.selfie_path,
        'events', coalesce((
          select jsonb_agg(jsonb_build_object(
            'event_type', event.event_type,
            'reason', event.reason,
            'created_at', event.created_at
          ) order by event.created_at)
          from public.verification_request_events event
          where event.request_id = request.id
        ), '[]'::jsonb)
      ) as item
      from public.verification_requests request
      join public.profiles profile on profile.id = request.user_id
      join auth.users account on account.id = request.user_id
      where request.submitted_at is not null
    ) rows
  ), '[]'::jsonb);
end
$$;

create or replace function public.admin_review_verification_request(
  p_request_id uuid,
  p_decision text,
  p_reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid;
  v_request public.verification_requests;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
begin
  v_admin := private.assert_admin();
  if p_decision not in ('approved', 'rejected', 'resubmission_required') then
    raise exception 'verification_decision_invalid' using errcode = '23514';
  end if;
  if p_decision <> 'approved' and v_reason is null then
    raise exception 'verification_reason_required' using errcode = '23514';
  end if;
  select * into v_request
  from public.verification_requests
  where id = p_request_id
  for update;
  if not found
    or v_request.status <> 'pending'
    or v_request.submitted_at is null
  then
    raise exception 'verification_not_open' using errcode = '23514';
  end if;
  if p_decision = 'approved'
    and (v_request.identity_path is null or v_request.selfie_path is null)
  then
    raise exception 'verification_incomplete' using errcode = '23514';
  end if;
  update public.verification_requests
  set status = p_decision::public.verification_request_status,
      decision_reason = v_reason,
      decided_at = now(),
      decided_by = v_admin,
      updated_at = now()
  where id = p_request_id;
  insert into public.verification_request_events (
    request_id, actor_id, event_type, reason
  )
  values (p_request_id, v_admin, p_decision, v_reason);
  perform private.record_moderation_action(
    null,
    'verification_' || p_decision,
    'verification_request',
    p_request_id,
    v_reason,
    jsonb_build_object('user_id', v_request.user_id)
  );
  if p_decision = 'approved' then
    perform public.admin_set_profile_verification(v_request.user_id, true);
  end if;
end
$$;

create function private.enqueue_verification_cleanup(
  p_request uuid,
  p_user uuid,
  p_path text,
  p_kind text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_path is null then
    return;
  end if;
  if p_path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/(identity|selfie)\.(jpg|jpeg|png|webp)$'
    or split_part(p_path, '/', 1) is distinct from p_user::text
    or split_part(p_path, '/', 2) is distinct from p_request::text
    or split_part(split_part(p_path, '/', 3), '.', 1) is distinct from p_kind
    or exists (
      select 1
      from public.verification_requests other
      where other.id <> p_request
        and (other.identity_path = p_path or other.selfie_path = p_path)
    )
  then
    raise exception 'verification_path_rejected' using errcode = '23514';
  end if;
  insert into private.storage_cleanup_queue (bucket_id, object_name, reason)
  values ('verification-documents', p_path, 'verification_retention')
  on conflict (bucket_id, object_name) do update
    set processed_at = null,
        reason = excluded.reason,
        created_at = now()
    where private.storage_cleanup_queue.processed_at is not null;
end
$$;

revoke all on function private.enqueue_verification_cleanup(uuid, uuid, text, text)
  from public, anon, authenticated;

create or replace function public.purge_verification_documents()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rejected interval;
  v_revoked interval;
  v_count integer := 0;
  v_request public.verification_requests;
begin
  perform private.assert_admin();
  select retain_interval into v_rejected
  from private.verification_retention_policy
  where rule = 'rejected' and automatic_deletion;
  select retain_interval into v_revoked
  from private.verification_retention_policy
  where rule = 'revoked' and automatic_deletion;
  if v_rejected is distinct from interval '30 days'
    or v_revoked is distinct from interval '30 days'
    or exists (
      select 1
      from private.verification_retention_policy policy
      where policy.rule in ('verified', 'pending', 'resubmission_required')
        and policy.automatic_deletion
    )
  then
    raise exception 'retention_policy_required' using errcode = 'P0001';
  end if;
  for v_request in
    select request.*
    from public.verification_requests request
    join public.profiles profile on profile.id = request.user_id
    where (request.identity_path is not null or request.selfie_path is not null)
      and (
        (
          request.status = 'rejected'
          and request.decided_at is not null
          and request.decided_at <= now() - v_rejected
        )
        or (
          request.status = 'approved'
          and profile.is_verified is false
          and request.revoked_at is not null
          and request.revoked_at <= now() - v_revoked
        )
      )
    order by request.id
    for update of request
  loop
    begin
      if v_request.identity_path is not null then
        perform private.enqueue_verification_cleanup(
          v_request.id, v_request.user_id, v_request.identity_path, 'identity'
        );
      end if;
      if v_request.selfie_path is not null then
        perform private.enqueue_verification_cleanup(
          v_request.id, v_request.user_id, v_request.selfie_path, 'selfie'
        );
      end if;
      update public.verification_requests
      set identity_path = null,
          selfie_path = null,
          updated_at = now()
      where id = v_request.id
        and user_id = v_request.user_id
        and status = v_request.status;
      if not found then
        raise exception 'verification_cleanup_mismatch' using errcode = 'P0001';
      end if;
      insert into public.verification_request_events (
        request_id, actor_id, event_type, reason
      )
      values (v_request.id, auth.uid(), 'documents_purged', 'retention_elapsed');
      v_count := v_count + 1;
    exception
      when sqlstate '23514' then
        null;
    end;
  end loop;
  return v_count;
end
$$;

revoke all on function private.verification_object_owned(uuid, text) from public, anon;
grant execute on function private.verification_object_owned(uuid, text) to authenticated;
revoke all on function private.assert_verification_applicant() from public, anon, authenticated;
revoke all on function private.verification_file_ok(uuid, uuid, text, text) from public, anon, authenticated;

revoke all on function public.start_verification_request(boolean) from public, anon, authenticated;
revoke all on function public.complete_verification_request(uuid, text, text) from public, anon, authenticated;
revoke all on function public.my_verification_request() from public, anon, authenticated;
revoke all on function public.admin_list_verification_requests() from public, anon, authenticated;
revoke all on function public.admin_review_verification_request(uuid, text, text) from public, anon, authenticated;
revoke all on function public.purge_verification_documents() from public, anon, authenticated;

grant execute on function public.start_verification_request(boolean) to authenticated;
grant execute on function public.complete_verification_request(uuid, text, text) to authenticated;
grant execute on function public.my_verification_request() to authenticated;
grant execute on function public.admin_list_verification_requests() to authenticated;
grant execute on function public.admin_review_verification_request(uuid, text, text) to authenticated;
grant execute on function public.purge_verification_documents() to authenticated;
