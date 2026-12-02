-- forsale · 0500 · Companies
-- Registration, commercial licenses and authorization documents (admin
-- reviewed), memberships with custom permissions, employee activity audit
-- log and ownership transfers (recipient confirmation + admin approval).

create type public.company_status as enum ('pending', 'approved', 'rejected', 'suspended');
create type public.company_member_role as enum ('owner', 'manager', 'employee');
create type public.company_member_status as enum ('invited', 'active', 'declined', 'removed');
create type public.company_permission as enum (
  'manage_company',     -- edit profile, licenses and documents
  'manage_members',     -- invite / edit / remove members
  'create_listings',
  'edit_listings',
  'delete_listings',
  'renew_listings',
  'view_chats',
  'reply_chats',
  'manage_jobs',
  'view_applications',
  'view_analytics',
  'view_activity'
);
create type public.company_document_type as enum (
  'commercial_license', 'authorization_letter', 'owner_identity', 'other'
);
create type public.review_decision_status as enum ('pending', 'approved', 'rejected');
create type public.transfer_status as enum (
  'pending_recipient', 'pending_admin', 'approved', 'rejected', 'declined', 'cancelled', 'expired'
);

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.companies (
  id uuid primary key default gen_random_uuid(),
  slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) between 3 and 60),
  name_en text check (char_length(btrim(name_en)) between 2 and 120),
  name_ar text check (char_length(btrim(name_ar)) between 2 and 120),
  description text check (char_length(description) <= 2000),
  -- Stored in the `avatars` bucket under companies/<company_id>/.
  logo_path text check (logo_path is null or logo_path like ('companies/' || id::text || '/%')),
  country_id uuid not null references public.countries (id) on delete restrict,
  city_id uuid references public.cities (id) on delete set null,
  address text check (char_length(address) <= 300),
  phone text check (phone ~ '^\+[1-9][0-9]{6,14}$'),
  email text check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and char_length(email) <= 254),
  website text check (website ~* '^https://[^\s]+$' and char_length(website) <= 300),
  -- Privileged (admin / server maintained) columns
  status public.company_status not null default 'pending',
  status_reason text check (char_length(status_reason) <= 1000),
  is_verified boolean not null default false,
  verified_at timestamptz,
  approved_at timestamptz,
  license_expires_at timestamptz,
  owner_id uuid not null references public.profiles (id) on delete restrict,
  created_by uuid references public.profiles (id) on delete set null,
  rating_avg numeric(3, 2) not null default 0 check (rating_avg between 0 and 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  follower_count integer not null default 0 check (follower_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (name_en is not null or name_ar is not null),
  check (not is_verified or status = 'approved')
);

create unique index companies_slug_key on public.companies (lower(slug));
create index companies_owner_idx on public.companies (owner_id);
create index companies_status_idx on public.companies (status, country_id);
create index companies_license_expiry_idx on public.companies (license_expires_at) where status = 'approved';

create table public.company_documents (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  document_type public.company_document_type not null,
  -- Object path in the private `company-documents` bucket.
  storage_path text not null unique check (storage_path like (company_id::text || '/%')),
  file_name text check (char_length(file_name) <= 200),
  mime_type text check (mime_type in ('application/pdf', 'image/jpeg', 'image/png')),
  size_bytes bigint check (size_bytes between 1 and 10485760),
  status public.review_decision_status not null default 'pending',
  review_note text check (char_length(review_note) <= 1000),
  reviewed_at timestamptz,
  uploaded_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index company_documents_company_idx on public.company_documents (company_id, created_at desc);
create index company_documents_pending_idx on public.company_documents (created_at) where status = 'pending';

create table public.company_licenses (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  license_number text not null check (char_length(btrim(license_number)) between 1 and 60),
  issuing_authority text check (char_length(issuing_authority) <= 200),
  country_id uuid not null references public.countries (id) on delete restrict,
  issued_on date,
  expires_on date not null,
  document_id uuid references public.company_documents (id) on delete set null,
  status public.review_decision_status not null default 'pending',
  review_note text check (char_length(review_note) <= 1000),
  reviewed_at timestamptz,
  submitted_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (issued_on is null or expires_on > issued_on)
);

create index company_licenses_company_idx on public.company_licenses (company_id, expires_on desc);

create table public.company_members (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.company_member_role not null default 'employee',
  permissions public.company_permission[] not null default '{}',
  status public.company_member_status not null default 'invited',
  invited_by uuid references public.profiles (id) on delete set null,
  invited_at timestamptz not null default now(),
  joined_at timestamptz,
  removed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, user_id)
);

create unique index company_members_one_owner_key on public.company_members (company_id)
  where role = 'owner' and status = 'active';
create index company_members_user_idx on public.company_members (user_id) where status = 'active';

-- Append-only activity log of employee actions inside a company.
create table public.company_activity_logs (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  actor_id uuid,
  action text not null check (char_length(action) between 1 and 100),
  entity_type text,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index company_activity_logs_company_idx on public.company_activity_logs (company_id, created_at desc);

create table public.company_ownership_transfers (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  from_user_id uuid not null references public.profiles (id) on delete cascade,
  to_user_id uuid not null references public.profiles (id) on delete cascade,
  status public.transfer_status not null default 'pending_recipient',
  message text check (char_length(message) <= 1000),
  recipient_responded_at timestamptz,
  admin_reviewed_at timestamptz,
  admin_note text check (char_length(admin_note) <= 1000),
  expires_at timestamptz not null default (now() + interval '7 days'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (from_user_id <> to_user_id)
);

create unique index company_ownership_transfers_open_key on public.company_ownership_transfers (company_id)
  where status in ('pending_recipient', 'pending_admin');

-- ---------------------------------------------------------------------------
-- Permission helpers (SECURITY DEFINER to avoid recursive RLS)
-- ---------------------------------------------------------------------------

create function private.is_company_member(p_company_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.company_members m
    join public.profiles p on p.id = m.user_id and p.status <> 'banned'
    where m.company_id = p_company_id and m.user_id = auth.uid() and m.status = 'active'
  )
$$;

-- Owners implicitly hold every permission. Banned users hold none.
create function private.has_company_permission(p_company_id uuid, p_permission public.company_permission)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.company_members m
    join public.profiles p on p.id = m.user_id and p.status <> 'banned'
    where m.company_id = p_company_id
      and m.user_id = auth.uid()
      and m.status = 'active'
      and (m.role = 'owner' or p_permission = any (m.permissions))
  )
$$;

-- Approved company with a valid (admin-verified) license.
create function private.company_can_publish(p_company_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.companies c
    where c.id = p_company_id
      and c.status = 'approved'
      and c.license_expires_at is not null
      and c.license_expires_at > now()
  )
$$;

create function private.log_company_activity(
  p_company_id uuid,
  p_action text,
  p_entity_type text default null,
  p_entity_id uuid default null,
  p_details jsonb default '{}'::jsonb
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.company_activity_logs (company_id, actor_id, action, entity_type, entity_id, details)
  values (p_company_id, auth.uid(), p_action, p_entity_type, p_entity_id, coalesce(p_details, '{}'::jsonb));
$$;

create function private.storage_object_exists(p_bucket text, p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from storage.objects o where o.bucket_id = p_bucket and o.name = p_name)
$$;

create function private.sanitize_permissions(p_permissions public.company_permission[])
returns public.company_permission[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(distinct p order by p), '{}')
  from unnest(coalesce(p_permissions, '{}')) as p
$$;

-- ---------------------------------------------------------------------------
-- Company triggers
-- ---------------------------------------------------------------------------

create function private.companies_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.owner_id := auth.uid();
    new.created_by := auth.uid();
    new.status := 'pending';
    new.status_reason := null;
    new.is_verified := false;
    new.verified_at := null;
    new.approved_at := null;
    new.license_expires_at := null;
    new.rating_avg := 0;
    new.rating_count := 0;
    new.follower_count := 0;
  end if;
  return new;
end
$$;

create function private.companies_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.city_id is not null and not exists (
    select 1 from public.cities c where c.id = new.city_id and c.country_id = new.country_id
  ) then
    raise exception 'city_not_in_country' using errcode = '23514';
  end if;

  if tg_op = 'INSERT' then
    perform private.assert_active_user(new.owner_id);
    perform private.enforce_rate_limit('company_register', 3, interval '1 day');
    if (select count(*) from public.companies c
        where c.owner_id = new.owner_id and c.status = 'pending') >= 3 then
      raise exception 'too_many_pending_companies' using errcode = '23514';
    end if;
  elsif new.country_id is distinct from old.country_id and old.status <> 'pending' then
    raise exception 'company_country_locked' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.companies_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.company_members (company_id, user_id, role, permissions, status, invited_by, joined_at)
    values (new.id, new.owner_id, 'owner',
            enum_range(null::public.company_permission), 'active', new.owner_id, now());
    perform private.log_company_activity(new.id, 'company.registered', 'company', new.id);
  elsif row(new.name_en, new.name_ar, new.description, new.logo_path, new.city_id,
            new.address, new.phone, new.email, new.website)
        is distinct from
        row(old.name_en, old.name_ar, old.description, old.logo_path, old.city_id,
            old.address, old.phone, old.email, old.website) then
    perform private.log_company_activity(new.id, 'company.profile_updated', 'company', new.id);
  end if;
  return null;
end
$$;

create trigger companies_10_client_guard before insert on public.companies
  for each row execute function private.companies_client_guard();
create trigger companies_20_protect_columns before update on public.companies
  for each row execute function private.protect_columns(
    'id', 'slug', 'status', 'status_reason', 'is_verified', 'verified_at', 'approved_at',
    'license_expires_at', 'owner_id', 'created_by', 'rating_avg', 'rating_count',
    'follower_count', 'created_at');
create trigger companies_30_validate before insert or update on public.companies
  for each row execute function private.companies_validate();
create trigger companies_40_updated_at before update on public.companies
  for each row execute function private.set_updated_at();
create trigger companies_after_write after insert or update on public.companies
  for each row execute function private.companies_after_write();

-- Documents and licenses -----------------------------------------------------

create function private.company_documents_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.uploaded_by := auth.uid();
    new.status := 'pending';
    new.review_note := null;
    new.reviewed_at := null;
  end if;
  return new;
end
$$;

create function private.company_documents_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.storage_object_exists('company-documents', new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514',
      detail = 'Upload the file to the company-documents bucket first.';
  end if;
  perform private.enforce_rate_limit('company_document_upload', 30, interval '1 day');
  perform private.log_company_activity(new.company_id, 'company.document_uploaded', 'company_document', new.id,
    jsonb_build_object('document_type', new.document_type));
  return new;
end
$$;

create trigger company_documents_10_guard before insert on public.company_documents
  for each row execute function private.company_documents_guard();
create trigger company_documents_20_validate before insert on public.company_documents
  for each row execute function private.company_documents_validate();
create trigger company_documents_updated_at before update on public.company_documents
  for each row execute function private.set_updated_at();

create function private.company_licenses_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.submitted_by := auth.uid();
    end if;
    new.status := 'pending';
    new.review_note := null;
    new.reviewed_at := null;
  end if;
  return new;
end
$$;

create function private.company_licenses_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.document_id is not null and not exists (
    select 1 from public.company_documents d where d.id = new.document_id and d.company_id = new.company_id
  ) then
    raise exception 'document_not_in_company' using errcode = '23514';
  end if;
  if tg_op = 'INSERT' then
    perform private.log_company_activity(new.company_id, 'company.license_submitted', 'company_license', new.id);
  end if;
  return new;
end
$$;

create trigger company_licenses_10_guard before insert or update on public.company_licenses
  for each row execute function private.company_licenses_guard();
create trigger company_licenses_20_protect before update on public.company_licenses
  for each row execute function private.protect_columns('company_id', 'submitted_by', 'created_at');
create trigger company_licenses_30_validate before insert or update on public.company_licenses
  for each row execute function private.company_licenses_validate();
create trigger company_licenses_updated_at before update on public.company_licenses
  for each row execute function private.set_updated_at();

create trigger company_members_updated_at before update on public.company_members
  for each row execute function private.set_updated_at();
create trigger company_ownership_transfers_updated_at before update on public.company_ownership_transfers
  for each row execute function private.set_updated_at();
create trigger company_activity_logs_append_only before update or delete on public.company_activity_logs
  for each row execute function private.prevent_mutation();

-- ---------------------------------------------------------------------------
-- Membership RPCs
-- ---------------------------------------------------------------------------
-- Rules: the owner holds every permission and cannot be edited or removed
-- (ownership moves only through a transfer). Only the owner may grant
-- manage_company / manage_members or edit members holding them. Nobody can
-- edit their own membership.

create function private.assert_member_change_allowed(
  p_company_id uuid,
  p_actor uuid,
  p_target_user uuid,
  p_new_permissions public.company_permission[]
)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_actor_is_owner boolean;
  v_target public.company_members;
begin
  if not private.has_company_permission(p_company_id, 'manage_members') then
    raise exception 'company_permission_required' using errcode = '42501';
  end if;
  if p_actor = p_target_user then
    raise exception 'cannot_modify_own_membership' using errcode = '42501';
  end if;
  select (m.role = 'owner') into v_actor_is_owner
  from public.company_members m
  where m.company_id = p_company_id and m.user_id = p_actor and m.status = 'active';

  select * into v_target from public.company_members m
  where m.company_id = p_company_id and m.user_id = p_target_user;
  if found and v_target.role = 'owner' then
    raise exception 'cannot_modify_owner' using errcode = '42501';
  end if;
  if not coalesce(v_actor_is_owner, false) and (
       p_new_permissions && array['manage_company', 'manage_members']::public.company_permission[]
       or (found and v_target.permissions && array['manage_company', 'manage_members']::public.company_permission[])
     ) then
    raise exception 'owner_permission_required' using errcode = '42501';
  end if;
end
$$;

create function public.invite_company_member(
  p_company_id uuid,
  p_user_id uuid,
  p_role public.company_member_role default 'employee',
  p_permissions public.company_permission[] default '{}'
)
returns public.company_members
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := private.require_user();
  v_permissions public.company_permission[] := private.sanitize_permissions(p_permissions);
  v_member public.company_members;
begin
  perform private.assert_active_user(v_actor);
  if p_role = 'owner' then
    raise exception 'use_ownership_transfer' using errcode = '23514';
  end if;
  perform private.assert_member_change_allowed(p_company_id, v_actor, p_user_id, v_permissions);
  perform private.enforce_rate_limit('company_invite', 50, interval '1 day');
  if not private.is_active_user(p_user_id) then
    raise exception 'user_not_available' using errcode = '23514';
  end if;

  insert into public.company_members (company_id, user_id, role, permissions, status, invited_by, invited_at)
  values (p_company_id, p_user_id, p_role, v_permissions, 'invited', v_actor, now())
  on conflict (company_id, user_id) do update
    set role = excluded.role,
        permissions = excluded.permissions,
        status = 'invited',
        invited_by = excluded.invited_by,
        invited_at = now(),
        removed_at = null
    where public.company_members.status in ('declined', 'removed', 'invited')
  returning * into v_member;

  if v_member.id is null then
    raise exception 'already_a_member' using errcode = '23514';
  end if;

  perform private.log_company_activity(p_company_id, 'member.invited', 'company_member', v_member.id,
    jsonb_build_object('user_id', p_user_id, 'role', p_role, 'permissions', v_permissions));
  perform private.notify(p_user_id, 'company_invitation',
    'You have been invited to join a company', 'تمت دعوتك للانضمام إلى شركة',
    p_data => jsonb_build_object('company_id', p_company_id),
    p_entity_type => 'company', p_entity_id => p_company_id,
    p_dedupe_key => 'company_invite:' || v_member.id::text || ':' || extract(epoch from v_member.invited_at)::text);
  return v_member;
end
$$;

create function public.respond_company_invitation(p_company_id uuid, p_accept boolean)
returns public.company_members
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_member public.company_members;
begin
  update public.company_members
  set status = case when p_accept then 'active' else 'declined' end::public.company_member_status,
      joined_at = case when p_accept then now() end
  where company_id = p_company_id and user_id = v_uid and status = 'invited'
  returning * into v_member;
  if not found then
    raise exception 'invitation_not_found' using errcode = 'PT404';
  end if;
  perform private.log_company_activity(p_company_id,
    case when p_accept then 'member.joined' else 'member.declined' end, 'company_member', v_member.id);
  return v_member;
end
$$;

create function public.update_company_member(
  p_member_id uuid,
  p_role public.company_member_role,
  p_permissions public.company_permission[]
)
returns public.company_members
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := private.require_user();
  v_member public.company_members;
  v_permissions public.company_permission[] := private.sanitize_permissions(p_permissions);
begin
  select * into v_member from public.company_members where id = p_member_id;
  if not found then
    raise exception 'member_not_found' using errcode = 'PT404';
  end if;
  if p_role = 'owner' then
    raise exception 'use_ownership_transfer' using errcode = '23514';
  end if;
  perform private.assert_member_change_allowed(v_member.company_id, v_actor, v_member.user_id, v_permissions);

  update public.company_members
  set role = p_role, permissions = v_permissions
  where id = p_member_id and status in ('active', 'invited')
  returning * into v_member;
  if not found then
    raise exception 'member_not_found' using errcode = 'PT404';
  end if;
  perform private.log_company_activity(v_member.company_id, 'member.updated', 'company_member', v_member.id,
    jsonb_build_object('role', p_role, 'permissions', v_permissions));
  return v_member;
end
$$;

create function public.remove_company_member(p_member_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := private.require_user();
  v_member public.company_members;
begin
  select * into v_member from public.company_members where id = p_member_id;
  if not found then
    raise exception 'member_not_found' using errcode = 'PT404';
  end if;
  if v_member.role = 'owner' then
    raise exception 'cannot_modify_owner' using errcode = '42501';
  end if;
  -- Members may always leave; otherwise manage_members is required.
  if v_member.user_id <> v_actor then
    perform private.assert_member_change_allowed(v_member.company_id, v_actor, v_member.user_id, '{}');
  end if;
  update public.company_members
  set status = 'removed', removed_at = now()
  where id = p_member_id;
  perform private.log_company_activity(v_member.company_id,
    case when v_member.user_id = v_actor then 'member.left' else 'member.removed' end,
    'company_member', v_member.id, jsonb_build_object('user_id', v_member.user_id));
end
$$;

-- ---------------------------------------------------------------------------
-- Ownership transfer RPCs (admin approval is in the admin migration)
-- ---------------------------------------------------------------------------

create function public.request_company_ownership_transfer(
  p_company_id uuid,
  p_to_user_id uuid,
  p_message text default null
)
returns public.company_ownership_transfers
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_transfer public.company_ownership_transfers;
begin
  perform private.assert_active_user(v_uid);
  if not exists (select 1 from public.companies c where c.id = p_company_id and c.owner_id = v_uid) then
    raise exception 'company_owner_required' using errcode = '42501';
  end if;
  if p_to_user_id = v_uid or not private.is_active_user(p_to_user_id) then
    raise exception 'invalid_transfer_recipient' using errcode = '23514';
  end if;
  perform private.enforce_rate_limit('company_transfer_request', 5, interval '1 day');

  insert into public.company_ownership_transfers (company_id, from_user_id, to_user_id, message)
  values (p_company_id, v_uid, p_to_user_id, left(p_message, 1000))
  returning * into v_transfer;

  perform private.log_company_activity(p_company_id, 'ownership.transfer_requested',
    'company_ownership_transfer', v_transfer.id, jsonb_build_object('to_user_id', p_to_user_id));
  perform private.notify(p_to_user_id, 'company_transfer',
    'Company ownership transfer request', 'طلب نقل ملكية شركة',
    p_data => jsonb_build_object('company_id', p_company_id, 'transfer_id', v_transfer.id),
    p_entity_type => 'company_ownership_transfer', p_entity_id => v_transfer.id,
    p_dedupe_key => 'transfer_request:' || v_transfer.id::text);
  return v_transfer;
exception when unique_violation then
  raise exception 'transfer_already_pending' using errcode = '23514';
end
$$;

create function public.respond_company_ownership_transfer(p_transfer_id uuid, p_accept boolean)
returns public.company_ownership_transfers
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_transfer public.company_ownership_transfers;
begin
  update public.company_ownership_transfers
  set status = case when p_accept then 'pending_admin' else 'declined' end::public.transfer_status,
      recipient_responded_at = now()
  where id = p_transfer_id
    and to_user_id = v_uid
    and status = 'pending_recipient'
    and expires_at > now()
  returning * into v_transfer;
  if not found then
    raise exception 'transfer_not_found' using errcode = 'PT404';
  end if;
  perform private.log_company_activity(v_transfer.company_id,
    case when p_accept then 'ownership.transfer_accepted' else 'ownership.transfer_declined' end,
    'company_ownership_transfer', v_transfer.id);
  return v_transfer;
end
$$;

create function public.cancel_company_ownership_transfer(p_transfer_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_company uuid;
begin
  update public.company_ownership_transfers
  set status = 'cancelled'
  where id = p_transfer_id and from_user_id = v_uid and status in ('pending_recipient', 'pending_admin')
  returning company_id into v_company;
  if not found then
    raise exception 'transfer_not_found' using errcode = 'PT404';
  end if;
  perform private.log_company_activity(v_company, 'ownership.transfer_cancelled',
    'company_ownership_transfer', p_transfer_id);
end
$$;

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.companies enable row level security;
alter table public.company_documents enable row level security;
alter table public.company_licenses enable row level security;
alter table public.company_members enable row level security;
alter table public.company_activity_logs enable row level security;
alter table public.company_ownership_transfers enable row level security;

revoke all on public.companies, public.company_documents, public.company_licenses,
  public.company_members, public.company_activity_logs, public.company_ownership_transfers
  from anon, authenticated;

grant select on public.companies to anon, authenticated;
grant insert (slug, name_en, name_ar, description, logo_path, country_id, city_id, address, phone, email, website)
  on public.companies to authenticated;
grant update (name_en, name_ar, description, logo_path, country_id, city_id, address, phone, email, website)
  on public.companies to authenticated;

grant select on public.company_documents to authenticated;
grant insert (company_id, document_type, storage_path, file_name, mime_type, size_bytes)
  on public.company_documents to authenticated;

grant select on public.company_licenses to authenticated;
grant insert (company_id, license_number, issuing_authority, country_id, issued_on, expires_on, document_id)
  on public.company_licenses to authenticated;
grant update (license_number, issuing_authority, country_id, issued_on, expires_on, document_id)
  on public.company_licenses to authenticated;

grant select on public.company_members to authenticated;
grant select on public.company_activity_logs to authenticated;
grant select on public.company_ownership_transfers to authenticated;

create policy "approved companies are public" on public.companies for select
  to anon, authenticated
  using (status = 'approved'
         or owner_id = (select auth.uid())
         or (select private.is_admin())
         or private.is_company_member(id));
create policy "users register companies" on public.companies for insert
  to authenticated
  with check (owner_id = (select auth.uid()));
create policy "managers update company profile" on public.companies for update
  to authenticated
  using (private.has_company_permission(id, 'manage_company'))
  with check (private.has_company_permission(id, 'manage_company'));

create policy "managers and admin read documents" on public.company_documents for select
  to authenticated
  using (private.has_company_permission(company_id, 'manage_company') or (select private.is_admin()));
create policy "managers upload documents" on public.company_documents for insert
  to authenticated
  with check (private.has_company_permission(company_id, 'manage_company'));

create policy "managers and admin read licenses" on public.company_licenses for select
  to authenticated
  using (private.has_company_permission(company_id, 'manage_company') or (select private.is_admin()));
create policy "managers submit licenses" on public.company_licenses for insert
  to authenticated
  with check (private.has_company_permission(company_id, 'manage_company'));
create policy "managers edit pending licenses" on public.company_licenses for update
  to authenticated
  using (status = 'pending' and private.has_company_permission(company_id, 'manage_company'))
  with check (private.has_company_permission(company_id, 'manage_company'));

create policy "members see their company roster" on public.company_members for select
  to authenticated
  using (user_id = (select auth.uid()) or private.is_company_member(company_id) or (select private.is_admin()));

create policy "authorized members read activity" on public.company_activity_logs for select
  to authenticated
  using (private.has_company_permission(company_id, 'view_activity') or (select private.is_admin()));

create policy "parties and admin read transfers" on public.company_ownership_transfers for select
  to authenticated
  using (from_user_id = (select auth.uid()) or to_user_id = (select auth.uid()) or (select private.is_admin()));
