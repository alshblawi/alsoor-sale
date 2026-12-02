-- forsale · 1000 · Reports, moderation, appeals and support

create type public.report_target as enum ('listing', 'user', 'company', 'conversation', 'message', 'review');
create type public.report_reason as enum (
  'spam', 'fraud', 'prohibited_item', 'offensive', 'harassment',
  'wrong_category', 'duplicate', 'misleading', 'other'
);
create type public.report_status as enum ('open', 'in_review', 'resolved', 'dismissed');
create type public.case_status as enum ('open', 'investigating', 'action_taken', 'closed');
create type public.appeal_status as enum ('pending', 'accepted', 'rejected', 'withdrawn');
create type public.ticket_status as enum ('open', 'in_progress', 'pending_user', 'resolved', 'closed');
create type public.ticket_priority as enum ('low', 'normal', 'high', 'urgent');
create type public.ticket_category as enum (
  'account', 'listing', 'company', 'chat', 'jobs', 'safety', 'technical', 'other'
);

-- ---------------------------------------------------------------------------
-- Moderation cases and actions (admin-only)
-- ---------------------------------------------------------------------------

create table public.moderation_cases (
  id uuid primary key default gen_random_uuid(),
  target_type public.report_target not null,
  target_id uuid not null,
  status public.case_status not null default 'open',
  priority smallint not null default 3 check (priority between 1 and 5),
  summary text check (char_length(summary) <= 2000),
  resolution text check (char_length(resolution) <= 2000),
  report_count integer not null default 0 check (report_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  closed_at timestamptz
);

create unique index moderation_cases_open_key on public.moderation_cases (target_type, target_id)
  where status in ('open', 'investigating');
create index moderation_cases_queue_idx on public.moderation_cases (status, priority, created_at);

create table public.moderation_actions (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references public.moderation_cases (id) on delete set null,
  admin_id uuid,
  action_type text not null check (action_type ~ '^[a-z_]{3,60}$'),
  target_type text not null,
  target_id uuid not null,
  reason text check (char_length(reason) <= 2000),
  internal_note text check (char_length(internal_note) <= 4000),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index moderation_actions_target_idx on public.moderation_actions (target_type, target_id, created_at desc);
create index moderation_actions_case_idx on public.moderation_actions (case_id);

-- ---------------------------------------------------------------------------
-- Reports
-- ---------------------------------------------------------------------------

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.profiles (id) on delete set null,
  target_type public.report_target not null,
  listing_id uuid references public.listings (id) on delete set null,
  reported_user_id uuid references public.profiles (id) on delete set null,
  company_id uuid references public.companies (id) on delete set null,
  conversation_id uuid references public.conversations (id) on delete set null,
  message_id uuid references public.messages (id) on delete set null,
  review_id uuid references public.reviews (id) on delete set null,
  reason public.report_reason not null,
  details text check (char_length(details) <= 2000),
  status public.report_status not null default 'open',
  case_id uuid references public.moderation_cases (id) on delete set null,
  resolution_note text check (char_length(resolution_note) <= 1000),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  target_id uuid generated always as (case target_type
    when 'listing' then listing_id
    when 'user' then reported_user_id
    when 'company' then company_id
    when 'conversation' then conversation_id
    when 'message' then message_id
    when 'review' then review_id
  end) stored
);

create unique index reports_open_per_reporter_key on public.reports (reporter_id, target_type, target_id)
  where status in ('open', 'in_review');
create index reports_conversation_idx on public.reports (conversation_id) where conversation_id is not null;
create index reports_case_idx on public.reports (case_id);
create index reports_reporter_idx on public.reports (reporter_id, created_at desc);

create function private.reports_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.reporter_id := auth.uid();
    new.status := 'open';
    new.case_id := null;
    new.resolution_note := null;
    new.resolved_at := null;
  end if;
  return new;
end
$$;

create function private.reports_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ok boolean;
begin
  perform private.require_user();
  perform private.enforce_rate_limit('report_create', 20, interval '1 day');

  case new.target_type
    when 'listing' then
      v_ok := new.listing_id is not null and exists (select 1 from public.listings l where l.id = new.listing_id);
    when 'user' then
      v_ok := new.reported_user_id is not null and new.reported_user_id <> new.reporter_id
              and exists (select 1 from public.profiles p where p.id = new.reported_user_id);
    when 'company' then
      v_ok := new.company_id is not null and exists (select 1 from public.companies c where c.id = new.company_id);
    when 'conversation' then
      v_ok := new.conversation_id is not null and private.can_read_conversation(new.conversation_id);
    when 'message' then
      select m.conversation_id into new.conversation_id from public.messages m where m.id = new.message_id;
      v_ok := new.message_id is not null and new.conversation_id is not null
              and private.can_read_conversation(new.conversation_id);
    when 'review' then
      v_ok := new.review_id is not null
              and exists (select 1 from public.reviews r where r.id = new.review_id and r.status = 'published');
  end case;

  if not coalesce(v_ok, false) then
    raise exception 'report_target_not_found' using errcode = 'PT404';
  end if;
  if exists (
    select 1 from public.reports r
    where r.reporter_id = new.reporter_id and r.target_type = new.target_type
      and r.status in ('open', 'in_review')
      and r.target_id = case new.target_type
        when 'listing' then new.listing_id when 'user' then new.reported_user_id
        when 'company' then new.company_id when 'conversation' then new.conversation_id
        when 'message' then new.message_id when 'review' then new.review_id end
  ) then
    raise exception 'already_reported' using errcode = '23505';
  end if;
  return new;
end
$$;

-- Groups reports into one open case per target and feeds listing reports
-- into the fraud score.
create function private.reports_after_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_case public.moderation_cases;
begin
  insert into public.moderation_cases as mc (target_type, target_id, report_count, priority)
  values (new.target_type, new.target_id, 1, case when new.reason in ('fraud', 'harassment') then 2 else 3 end)
  on conflict (target_type, target_id) where status in ('open', 'investigating')
  do update set report_count = mc.report_count + 1, updated_at = now(),
                priority = least(mc.priority, excluded.priority)
  returning * into v_case;

  update public.reports set case_id = v_case.id where id = new.id;

  if new.target_type = 'listing' then
    perform private.flag_listing(new.listing_id, 'report', 'report_' || new.reason::text,
      case when new.reason in ('fraud', 'prohibited_item') then 25 else 10 end);
    if v_case.report_count >= 5 then
      perform private.flag_listing(new.listing_id, 'report', 'multiple_reports', 50);
    end if;
  end if;
  return null;
end
$$;

create trigger reports_10_client_guard before insert on public.reports
  for each row execute function private.reports_client_guard();
create trigger reports_20_validate before insert on public.reports
  for each row execute function private.reports_validate();
create trigger reports_after_insert after insert on public.reports
  for each row execute function private.reports_after_insert();
create trigger reports_updated_at before update on public.reports
  for each row execute function private.set_updated_at();
create trigger moderation_cases_updated_at before update on public.moderation_cases
  for each row execute function private.set_updated_at();
create trigger moderation_actions_append_only before update or delete on public.moderation_actions
  for each row execute function private.prevent_mutation();

-- The administrator may read a private conversation only once it (or one of
-- its messages) has been reported.
create or replace function private.can_read_conversation(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.conversations c
    where c.id = p_conversation_id
      and (
        c.buyer_id = auth.uid()
        or (c.company_id is null and c.seller_id = auth.uid())
        or (c.company_id is not null and private.has_company_permission(c.company_id, 'view_chats'))
        or (private.is_admin() and exists (
              select 1 from public.reports r where r.conversation_id = c.id))
      )
  )
$$;

-- ---------------------------------------------------------------------------
-- Appeals
-- ---------------------------------------------------------------------------

create table public.appeals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  sanction_id uuid references public.user_sanctions (id) on delete cascade,
  listing_id uuid references public.listings (id) on delete cascade,
  review_id uuid references public.reviews (id) on delete cascade,
  company_id uuid references public.companies (id) on delete cascade,
  message text not null check (char_length(btrim(message)) between 10 and 2000),
  status public.appeal_status not null default 'pending',
  admin_response text check (char_length(admin_response) <= 2000),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (num_nonnulls(sanction_id, listing_id, review_id, company_id) = 1)
);

create unique index appeals_pending_key on public.appeals
  (user_id, coalesce(sanction_id, listing_id, review_id, company_id)) where status = 'pending';
create index appeals_queue_idx on public.appeals (created_at) where status = 'pending';

create function private.appeals_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.user_id := auth.uid();
    new.status := 'pending';
    new.admin_response := null;
    new.reviewed_at := null;
  end if;
  return new;
end
$$;

create function private.appeals_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ok boolean;
begin
  perform private.enforce_rate_limit('appeal_create', 5, interval '1 day');
  v_ok := case
    when new.sanction_id is not null then exists (
      select 1 from public.user_sanctions s
      where s.id = new.sanction_id and s.user_id = new.user_id and s.revoked_at is null)
    when new.listing_id is not null then exists (
      select 1 from public.listings l
      where l.id = new.listing_id and l.status = 'suspended'
        and (l.owner_id = new.user_id
             or (l.company_id is not null and exists (
                   select 1 from public.company_members m
                   where m.company_id = l.company_id and m.user_id = new.user_id and m.status = 'active'
                     and (m.role = 'owner' or 'edit_listings' = any (m.permissions))))))
    when new.review_id is not null then exists (
      select 1 from public.reviews r
      where r.id = new.review_id and r.reviewer_id = new.user_id and r.status in ('hidden', 'rejected'))
    when new.company_id is not null then exists (
      select 1 from public.companies c
      where c.id = new.company_id and c.owner_id = new.user_id and c.status in ('rejected', 'suspended'))
    else false
  end;
  if not v_ok then
    raise exception 'appeal_target_not_found' using errcode = 'PT404';
  end if;
  return new;
end
$$;

create trigger appeals_10_guard before insert on public.appeals
  for each row execute function private.appeals_guard();
create trigger appeals_20_validate before insert on public.appeals
  for each row execute function private.appeals_validate();
create trigger appeals_updated_at before update on public.appeals
  for each row execute function private.set_updated_at();

create function public.withdraw_appeal(p_appeal_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.appeals set status = 'withdrawn'
  where id = p_appeal_id and user_id = private.require_user() and status = 'pending';
  if not found then
    raise exception 'appeal_not_found' using errcode = 'PT404';
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Support tickets
-- ---------------------------------------------------------------------------

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  subject text not null check (char_length(btrim(subject)) between 3 and 150),
  category public.ticket_category not null default 'other',
  status public.ticket_status not null default 'open',
  priority public.ticket_priority not null default 'normal',
  listing_id uuid references public.listings (id) on delete set null,
  company_id uuid references public.companies (id) on delete set null,
  satisfaction_rating smallint check (satisfaction_rating between 1 and 5),
  satisfaction_comment text check (char_length(satisfaction_comment) <= 1000),
  rated_at timestamptz,
  last_reply_at timestamptz,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index support_tickets_user_idx on public.support_tickets (user_id, created_at desc);
create index support_tickets_queue_idx on public.support_tickets (status, priority, updated_at)
  where status in ('open', 'in_progress');

create table public.support_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets (id) on delete cascade,
  author_id uuid references public.profiles (id) on delete set null,
  is_staff boolean not null default false,
  body text not null check (char_length(btrim(body)) between 1 and 5000),
  created_at timestamptz not null default now()
);

create index support_messages_ticket_idx on public.support_messages (ticket_id, created_at);

create table public.support_attachments (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets (id) on delete cascade,
  message_id uuid references public.support_messages (id) on delete cascade,
  uploaded_by uuid references public.profiles (id) on delete set null,
  -- Path in the private `support-attachments` bucket: <ticket_id>/<uploader>/<file>
  storage_path text not null unique check (storage_path like (ticket_id::text || '/%')),
  file_name text check (char_length(file_name) <= 200),
  mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp', 'application/pdf')),
  size_bytes bigint check (size_bytes between 1 and 10485760),
  created_at timestamptz not null default now()
);

create index support_attachments_ticket_idx on public.support_attachments (ticket_id);

create function private.is_ticket_owner(p_ticket_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.support_tickets t where t.id = p_ticket_id and t.user_id = auth.uid())
$$;

create function private.support_tickets_client_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.user_id := auth.uid();
    new.status := 'open';
    new.priority := 'normal';
    new.satisfaction_rating := null;
    new.satisfaction_comment := null;
    new.rated_at := null;
    new.closed_at := null;
    new.last_reply_at := null;
  end if;
  return new;
end
$$;

create function private.support_tickets_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.enforce_rate_limit('support_ticket_create', 5, interval '1 day');
  if (select count(*) from public.support_tickets t
      where t.user_id = new.user_id and t.status in ('open', 'in_progress', 'pending_user')) >= 10 then
    raise exception 'too_many_open_tickets' using errcode = '23514';
  end if;
  return new;
end
$$;

create trigger support_tickets_10_client_guard before insert on public.support_tickets
  for each row execute function private.support_tickets_client_guard();
create trigger support_tickets_20_validate before insert on public.support_tickets
  for each row execute function private.support_tickets_validate();
create trigger support_tickets_updated_at before update on public.support_tickets
  for each row execute function private.set_updated_at();

create function private.support_messages_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.author_id := auth.uid();
    new.is_staff := false;
  end if;
  return new;
end
$$;

-- is_staff is derived server-side: true only when the author is the signed-in
-- administrator. Trusted backends (service_role) may set it explicitly.
create function private.support_messages_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ticket public.support_tickets;
begin
  if new.author_id is not null and new.author_id = auth.uid() then
    new.is_staff := private.is_admin();
  end if;
  select * into v_ticket from public.support_tickets where id = new.ticket_id;
  if not found or (v_ticket.user_id is distinct from new.author_id and not new.is_staff) then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;
  perform 1 from public.support_tickets where id = new.ticket_id for update;
  if v_ticket.status = 'closed' then
    raise exception 'ticket_closed' using errcode = '23514';
  end if;
  if not new.is_staff then
    perform private.enforce_rate_limit('support_message', 30, interval '1 hour');
  end if;
  return new;
end
$$;

create function private.support_messages_after_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
begin
  update public.support_tickets
  set status = case when new.is_staff then 'pending_user' else 'open' end::public.ticket_status,
      last_reply_at = new.created_at
  where id = new.ticket_id
  returning user_id into v_owner;
  if new.is_staff then
    perform private.notify(v_owner, 'support_reply', 'Support replied to your ticket', 'رد الدعم على تذكرتك',
      p_data => jsonb_build_object('ticket_id', new.ticket_id),
      p_entity_type => 'support_ticket', p_entity_id => new.ticket_id);
  end if;
  return null;
end
$$;

create trigger support_messages_10_guard before insert on public.support_messages
  for each row execute function private.support_messages_guard();
create trigger support_messages_20_validate before insert on public.support_messages
  for each row execute function private.support_messages_validate();
create trigger support_messages_after_insert after insert on public.support_messages
  for each row execute function private.support_messages_after_insert();

create function private.support_attachments_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') then
    new.uploaded_by := auth.uid();
  end if;
  return new;
end
$$;

create function private.support_attachments_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.message_id is not null and not exists (
    select 1 from public.support_messages m where m.id = new.message_id and m.ticket_id = new.ticket_id
  ) then
    raise exception 'message_not_in_ticket' using errcode = '23514';
  end if;
  if not private.storage_object_exists('support-attachments', new.storage_path) then
    raise exception 'storage_object_missing' using errcode = '23514';
  end if;
  return new;
end
$$;

create trigger support_attachments_10_guard before insert on public.support_attachments
  for each row execute function private.support_attachments_guard();
create trigger support_attachments_20_validate before insert on public.support_attachments
  for each row execute function private.support_attachments_validate();

create function public.close_support_ticket(p_ticket_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.support_tickets set status = 'closed', closed_at = now()
  where id = p_ticket_id and user_id = private.require_user() and status <> 'closed';
  if not found then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;
end
$$;

create function public.rate_support_ticket(p_ticket_id uuid, p_rating smallint, p_comment text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.support_tickets
  set satisfaction_rating = p_rating, satisfaction_comment = left(p_comment, 1000), rated_at = now()
  where id = p_ticket_id
    and user_id = private.require_user()
    and status in ('resolved', 'closed')
    and rated_at is null;
  if not found then
    raise exception 'ticket_not_ratable' using errcode = '23514';
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- RLS and grants
-- ---------------------------------------------------------------------------

alter table public.moderation_cases enable row level security;
alter table public.moderation_actions enable row level security;
alter table public.reports enable row level security;
alter table public.appeals enable row level security;
alter table public.support_tickets enable row level security;
alter table public.support_messages enable row level security;
alter table public.support_attachments enable row level security;

revoke all on public.moderation_cases, public.moderation_actions, public.reports, public.appeals,
  public.support_tickets, public.support_messages, public.support_attachments from anon, authenticated;

grant select on public.moderation_cases, public.moderation_actions to authenticated;
grant update (status, priority, summary, resolution) on public.moderation_cases to authenticated;
grant select on public.reports to authenticated;
grant insert (target_type, listing_id, reported_user_id, company_id, conversation_id, message_id, review_id,
              reason, details)
  on public.reports to authenticated;
grant select on public.appeals to authenticated;
grant insert (sanction_id, listing_id, review_id, company_id, message) on public.appeals to authenticated;
grant select on public.support_tickets to authenticated;
grant insert (subject, category, listing_id, company_id) on public.support_tickets to authenticated;
grant select on public.support_messages to authenticated;
grant insert (ticket_id, body) on public.support_messages to authenticated;
grant select on public.support_attachments to authenticated;
grant insert (ticket_id, message_id, storage_path, file_name, mime_type, size_bytes)
  on public.support_attachments to authenticated;

create policy "admin reads cases" on public.moderation_cases for select
  to authenticated using ((select private.is_admin()));
create policy "admin updates cases" on public.moderation_cases for update
  to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "admin reads moderation actions" on public.moderation_actions for select
  to authenticated using ((select private.is_admin()));

create policy "reporters and admin read reports" on public.reports for select
  to authenticated using (reporter_id = (select auth.uid()) or (select private.is_admin()));
create policy "users file reports" on public.reports for insert
  to authenticated with check (reporter_id = (select auth.uid()));

create policy "appellants and admin read appeals" on public.appeals for select
  to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "users file appeals" on public.appeals for insert
  to authenticated with check (user_id = (select auth.uid()));

create policy "ticket owner and admin read tickets" on public.support_tickets for select
  to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "users open tickets" on public.support_tickets for insert
  to authenticated with check (user_id = (select auth.uid()));

create policy "ticket parties read replies" on public.support_messages for select
  to authenticated using (private.is_ticket_owner(ticket_id) or (select private.is_admin()));
create policy "ticket parties reply" on public.support_messages for insert
  to authenticated
  with check (author_id = (select auth.uid())
              and (private.is_ticket_owner(ticket_id) or (select private.is_admin())));

create policy "ticket parties read attachments" on public.support_attachments for select
  to authenticated using (private.is_ticket_owner(ticket_id) or (select private.is_admin()));
create policy "ticket parties attach files" on public.support_attachments for insert
  to authenticated
  with check (uploaded_by = (select auth.uid())
              and (private.is_ticket_owner(ticket_id) or (select private.is_admin())));
