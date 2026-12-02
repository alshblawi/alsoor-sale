-- forsale · 0900 · Jobs
-- Job details attached to `jobs` category listings, applicant profiles, CV
-- files, applications and their status history.
--
-- Employer access: applications (and the applicant's profile/CV) are only
-- visible to the employer of that specific job posting: the individual owner,
-- or company members with view_applications. Status changes need manage_jobs.

create type public.employment_type as enum (
  'full_time', 'part_time', 'contract', 'temporary', 'internship', 'freelance'
);
create type public.workplace_type as enum ('on_site', 'remote', 'hybrid');
create type public.salary_period as enum ('hourly', 'monthly', 'yearly', 'fixed');
create type public.application_status as enum (
  'submitted', 'viewed', 'shortlisted', 'interview', 'offered', 'hired', 'rejected', 'withdrawn'
);

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.job_postings (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null unique references public.listings (id) on delete cascade,
  employment_type public.employment_type not null,
  workplace_type public.workplace_type not null default 'on_site',
  salary_min_kwd numeric(12, 3) check (salary_min_kwd >= 0),
  salary_max_kwd numeric(12, 3) check (salary_max_kwd >= 0),
  salary_period public.salary_period not null default 'monthly',
  experience_min_years smallint check (experience_min_years between 0 and 60),
  application_deadline date,
  accepts_applications boolean not null default true,
  application_count integer not null default 0 check (application_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (salary_min_kwd is null or salary_max_kwd is null or salary_min_kwd <= salary_max_kwd)
);

create index job_postings_type_idx on public.job_postings (employment_type, workplace_type);

create table public.applicant_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  full_name text not null check (char_length(btrim(full_name)) between 2 and 120),
  headline text check (char_length(headline) <= 160),
  summary text check (char_length(summary) <= 3000),
  years_experience smallint check (years_experience between 0 and 70),
  skills text[] not null default '{}' check (cardinality(skills) <= 50),
  languages text[] not null default '{}' check (cardinality(languages) <= 20),
  education jsonb not null default '[]'::jsonb check (jsonb_typeof(education) = 'array'),
  experience jsonb not null default '[]'::jsonb check (jsonb_typeof(experience) = 'array'),
  contact_email text check (contact_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  contact_phone text check (contact_phone ~ '^\+[1-9][0-9]{6,14}$'),
  is_open_to_work boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.applicant_cvs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- Path in the private `cv-files` bucket: <user_id>/<file>
  storage_path text not null unique check (storage_path like (user_id::text || '/%')),
  file_name text not null check (char_length(file_name) between 1 and 200),
  mime_type text not null check (mime_type in (
    'application/pdf', 'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document')),
  size_bytes bigint not null check (size_bytes between 1 and 5242880),
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create index applicant_cvs_user_idx on public.applicant_cvs (user_id);
create unique index applicant_cvs_default_key on public.applicant_cvs (user_id) where is_default;

create table public.job_applications (
  id uuid primary key default gen_random_uuid(),
  job_posting_id uuid not null references public.job_postings (id) on delete cascade,
  listing_id uuid not null references public.listings (id) on delete cascade,
  applicant_id uuid not null references public.profiles (id) on delete cascade,
  cv_id uuid references public.applicant_cvs (id) on delete set null,
  cover_letter text check (char_length(cover_letter) <= 3000),
  status public.application_status not null default 'submitted',
  status_changed_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (job_posting_id, applicant_id)
);

create index job_applications_listing_idx on public.job_applications (listing_id, status, created_at desc);
create index job_applications_applicant_idx on public.job_applications (applicant_id, created_at desc);
create index job_applications_cv_idx on public.job_applications (cv_id) where cv_id is not null;

create table public.job_application_events (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references public.job_applications (id) on delete cascade,
  from_status public.application_status,
  to_status public.application_status not null,
  actor_id uuid,
  -- Visible to both applicant and employer.
  message text check (char_length(message) <= 1000),
  created_at timestamptz not null default now()
);

create index job_application_events_application_idx on public.job_application_events (application_id, created_at);

-- ---------------------------------------------------------------------------
-- Access helpers
-- ---------------------------------------------------------------------------

create function private.can_view_job_applications(p_listing_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_manage_listing(p_listing_id, 'view_applications')
$$;

create function private.can_view_application(p_application_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.job_applications a
    where a.id = p_application_id
      and (a.applicant_id = auth.uid() or private.can_view_job_applications(a.listing_id))
  )
$$;

create function private.employer_can_view_applicant(p_applicant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.job_applications a
    where a.applicant_id = p_applicant_id
      and a.status <> 'withdrawn'
      and private.can_view_job_applications(a.listing_id)
  )
$$;

-- Used by the cv-files storage policy.
create function private.employer_can_read_cv(p_storage_path text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.applicant_cvs cv
    join public.job_applications a on a.cv_id = cv.id
    where cv.storage_path = p_storage_path
      and a.status <> 'withdrawn'
      and private.can_view_job_applications(a.listing_id)
  )
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create function private.job_postings_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.listings l join public.categories c on c.id = l.category_id
    where l.id = new.listing_id and c.slug = 'jobs'
  ) then
    raise exception 'listing_not_in_jobs_category' using errcode = '23514';
  end if;
  return new;
end
$$;

create trigger job_postings_validate before insert or update of listing_id on public.job_postings
  for each row execute function private.job_postings_validate();
create trigger job_postings_protect_columns before update on public.job_postings
  for each row execute function private.protect_columns('listing_id', 'application_count', 'created_at');
create trigger job_postings_updated_at before update on public.job_postings
  for each row execute function private.set_updated_at();

create trigger applicant_profiles_set_owner before insert on public.applicant_profiles
  for each row execute function private.set_user_id_from_auth();
create trigger applicant_profiles_updated_at before update on public.applicant_profiles
  for each row execute function private.set_updated_at();

create function private.applicant_cvs_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.storage_object_exists('cv-files', new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  if (select count(*) from public.applicant_cvs c where c.user_id = new.user_id) >= 10 then
    raise exception 'cv_limit_reached' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.applicant_cvs_after_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.enqueue_storage_cleanup('cv-files', old.storage_path, 'cv_deleted');
  return null;
end
$$;

create trigger applicant_cvs_10_set_owner before insert on public.applicant_cvs
  for each row execute function private.set_user_id_from_auth();
create trigger applicant_cvs_20_validate before insert on public.applicant_cvs
  for each row execute function private.applicant_cvs_validate();
create trigger applicant_cvs_after_delete after delete on public.applicant_cvs
  for each row execute function private.applicant_cvs_after_delete();

create function private.job_applications_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.applicant_id := auth.uid();
    new.status := 'submitted';
    new.status_changed_at := now();
  end if;
  return new;
end
$$;

create function private.job_applications_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_posting public.job_postings;
  v_listing public.listings;
begin
  select * into v_posting from public.job_postings where id = new.job_posting_id;
  select * into v_listing from public.listings where id = v_posting.listing_id;
  new.listing_id := v_listing.id;

  perform private.assert_active_user(new.applicant_id);
  perform private.enforce_rate_limit('job_apply', 20, interval '1 day');
  if v_listing.status not in ('active', 'reserved') or v_listing.expires_at <= now()
     or not v_posting.accepts_applications
     or (v_posting.application_deadline is not null and v_posting.application_deadline < current_date) then
    raise exception 'job_not_accepting_applications' using errcode = '23514';
  end if;
  if v_listing.owner_id = new.applicant_id
     or (v_listing.company_id is not null and exists (
           select 1 from public.company_members m
           where m.company_id = v_listing.company_id and m.user_id = new.applicant_id and m.status = 'active')) then
    raise exception 'cannot_apply_to_own_job' using errcode = '23514';
  end if;
  if new.cv_id is not null and not exists (
    select 1 from public.applicant_cvs c where c.id = new.cv_id and c.user_id = new.applicant_id
  ) then
    raise exception 'cv_not_found' using errcode = '23514';
  end if;
  return new;
end
$$;

create function private.job_applications_after_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
begin
  update public.job_postings set application_count = application_count + 1 where id = new.job_posting_id;
  insert into public.job_application_events (application_id, from_status, to_status, actor_id)
  values (new.id, null, new.status, new.applicant_id);
  select l.owner_id into v_owner from public.listings l where l.id = new.listing_id;
  perform private.notify(v_owner, 'job_application_received',
    'New job application', 'طلب توظيف جديد',
    p_data => jsonb_build_object('application_id', new.id, 'listing_id', new.listing_id),
    p_entity_type => 'job_application', p_entity_id => new.id);
  return null;
end
$$;

create trigger job_applications_10_client_guard before insert on public.job_applications
  for each row execute function private.job_applications_client_guard();
create trigger job_applications_20_validate before insert on public.job_applications
  for each row execute function private.job_applications_validate();
create trigger job_applications_after_insert after insert on public.job_applications
  for each row execute function private.job_applications_after_insert();
create trigger job_applications_updated_at before update on public.job_applications
  for each row execute function private.set_updated_at();
create trigger job_application_events_append_only before update or delete on public.job_application_events
  for each row execute function private.prevent_mutation();

-- ---------------------------------------------------------------------------
-- RPCs
-- ---------------------------------------------------------------------------

create function private.change_application_status(
  p_application_id uuid,
  p_status public.application_status,
  p_message text
)
returns public.job_applications
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_application public.job_applications;
  v_from public.application_status;
begin
  select status into v_from from public.job_applications where id = p_application_id;
  update public.job_applications
  set status = p_status, status_changed_at = now()
  where id = p_application_id
  returning * into v_application;
  insert into public.job_application_events (application_id, from_status, to_status, actor_id, message)
  values (p_application_id, v_from, p_status, auth.uid(), left(p_message, 1000));
  return v_application;
end
$$;

create function public.withdraw_job_application(p_application_id uuid)
returns public.job_applications
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_application public.job_applications;
begin
  select * into v_application from public.job_applications
  where id = p_application_id and applicant_id = v_uid for update;
  if not found then
    raise exception 'application_not_found' using errcode = 'PT404';
  end if;
  if v_application.status in ('withdrawn', 'hired', 'rejected') then
    raise exception 'application_closed' using errcode = '23514';
  end if;
  return private.change_application_status(p_application_id, 'withdrawn', null);
end
$$;

create function public.update_job_application_status(
  p_application_id uuid,
  p_status public.application_status,
  p_message text default null
)
returns public.job_applications
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_application public.job_applications;
begin
  perform private.assert_active_user();
  select * into v_application from public.job_applications where id = p_application_id;
  if not found or not private.can_manage_listing(v_application.listing_id, 'manage_jobs') then
    raise exception 'application_not_found' using errcode = 'PT404';
  end if;
  select * into v_application from public.job_applications where id = p_application_id for update;
  if p_status in ('submitted', 'withdrawn') or v_application.status = 'withdrawn' then
    raise exception 'invalid_status_transition' using errcode = '23514';
  end if;
  v_application := private.change_application_status(p_application_id, p_status, p_message);
  perform private.notify(v_application.applicant_id, 'job_application_status',
    'Your application was updated', 'تم تحديث طلبك',
    p_data => jsonb_build_object('application_id', p_application_id, 'status', p_status),
    p_entity_type => 'job_application', p_entity_id => p_application_id,
    p_dedupe_key => 'application_status:' || p_application_id::text || ':' || p_status::text);
  return v_application;
end
$$;

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.job_postings enable row level security;
alter table public.applicant_profiles enable row level security;
alter table public.applicant_cvs enable row level security;
alter table public.job_applications enable row level security;
alter table public.job_application_events enable row level security;

revoke all on public.job_postings, public.applicant_profiles, public.applicant_cvs,
  public.job_applications, public.job_application_events from anon, authenticated;

grant select on public.job_postings to anon, authenticated;
grant insert (listing_id, employment_type, workplace_type, salary_min_kwd, salary_max_kwd, salary_period,
              experience_min_years, application_deadline, accepts_applications)
  on public.job_postings to authenticated;
grant update (employment_type, workplace_type, salary_min_kwd, salary_max_kwd, salary_period,
              experience_min_years, application_deadline, accepts_applications)
  on public.job_postings to authenticated;

grant select, delete on public.applicant_profiles to authenticated;
grant insert (full_name, headline, summary, years_experience, skills, languages, education, experience,
              contact_email, contact_phone, is_open_to_work)
  on public.applicant_profiles to authenticated;
grant update (full_name, headline, summary, years_experience, skills, languages, education, experience,
              contact_email, contact_phone, is_open_to_work)
  on public.applicant_profiles to authenticated;

grant select, delete on public.applicant_cvs to authenticated;
grant insert (storage_path, file_name, mime_type, size_bytes, is_default) on public.applicant_cvs to authenticated;
grant update (is_default, file_name) on public.applicant_cvs to authenticated;

grant select on public.job_applications to authenticated;
grant insert (job_posting_id, cv_id, cover_letter) on public.job_applications to authenticated;
grant select on public.job_application_events to authenticated;

create policy "job details of visible listings" on public.job_postings for select
  to anon, authenticated
  using (exists (select 1 from public.listings l where l.id = job_postings.listing_id));
create policy "employers create job details" on public.job_postings for insert
  to authenticated with check (private.can_manage_listing(listing_id, 'manage_jobs'));
create policy "employers edit job details" on public.job_postings for update
  to authenticated
  using (private.can_manage_listing(listing_id, 'manage_jobs'))
  with check (private.can_manage_listing(listing_id, 'manage_jobs'));

create policy "applicant profile visible to owner and employers applied to" on public.applicant_profiles for select
  to authenticated
  using (user_id = (select auth.uid()) or private.employer_can_view_applicant(user_id) or (select private.is_admin()));
create policy "users manage own applicant profile" on public.applicant_profiles for insert
  to authenticated with check (user_id = (select auth.uid()));
create policy "users update own applicant profile" on public.applicant_profiles for update
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "users delete own applicant profile" on public.applicant_profiles for delete
  to authenticated using (user_id = (select auth.uid()));

create policy "cv visible to owner and employers applied to" on public.applicant_cvs for select
  to authenticated
  using (user_id = (select auth.uid()) or private.employer_can_read_cv(storage_path) or (select private.is_admin()));
create policy "users add cvs" on public.applicant_cvs for insert
  to authenticated with check (user_id = (select auth.uid()));
create policy "users update cvs" on public.applicant_cvs for update
  to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "users delete cvs" on public.applicant_cvs for delete
  to authenticated using (user_id = (select auth.uid()));

create policy "applicants and employers read applications" on public.job_applications for select
  to authenticated
  using (applicant_id = (select auth.uid()) or private.can_view_job_applications(listing_id) or (select private.is_admin()));
create policy "users apply" on public.job_applications for insert
  to authenticated with check (applicant_id = (select auth.uid()));

create policy "parties read application history" on public.job_application_events for select
  to authenticated using (private.can_view_application(application_id) or (select private.is_admin()));
