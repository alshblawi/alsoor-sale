-- forsale · 1300 · Administration
-- Every privileged action goes through a SECURITY DEFINER RPC that first
-- calls private.assert_admin() (caller is the verified account in
-- private.admin_users),
-- then records a moderation action and an audit log entry.

create table public.platform_daily_stats (
  id uuid primary key default gen_random_uuid(),
  day date not null unique,
  new_users integer not null default 0,
  new_listings integer not null default 0,
  published_listings integer not null default 0,
  live_listings integer not null default 0,
  new_companies integer not null default 0,
  new_reports integer not null default 0,
  new_tickets integer not null default 0,
  messages_sent integer not null default 0,
  computed_at timestamptz not null default now()
);

alter table public.platform_daily_stats enable row level security;
revoke all on public.platform_daily_stats from anon, authenticated;
grant select on public.platform_daily_stats to authenticated;
create policy "admin reads platform stats" on public.platform_daily_stats for select
  to authenticated using ((select private.is_admin()));

create function private.case_closed_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = 'closed' and old.status <> 'closed' then
    new.closed_at := now();
  elsif new.status <> 'closed' then
    new.closed_at := null;
  end if;
  return new;
end
$$;

create trigger moderation_cases_closed_at before update of status on public.moderation_cases
  for each row execute function private.case_closed_at();

create function private.record_moderation_action(
  p_case_id uuid,
  p_action text,
  p_target_type text,
  p_target_id uuid,
  p_reason text,
  p_metadata jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.moderation_actions (case_id, admin_id, action_type, target_type, target_id, reason, metadata)
  values (p_case_id, auth.uid(), p_action, p_target_type, p_target_id, left(p_reason, 2000),
          coalesce(p_metadata, '{}'::jsonb));
  perform private.log_admin_action(p_action, p_target_type, p_target_id,
    coalesce(p_metadata, '{}'::jsonb) || jsonb_build_object('reason', p_reason, 'case_id', p_case_id));
end
$$;

-- Restores a suspended listing: active if still within its period (and the
-- seller's quota allows it), otherwise expired so the seller can renew.
create function private.restore_listing(p_listing_id uuid)
returns public.listing_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.listing_status;
begin
  begin
    update public.listings
    set status = case when expires_at > now() then 'active' else 'expired' end::public.listing_status,
        moderation_reason = null
    where id = p_listing_id
    returning status into v_status;
  exception when check_violation then
    update public.listings set status = 'expired', moderation_reason = null
    where id = p_listing_id
    returning status into v_status;
  end;
  return v_status;
end
$$;

-- ---------------------------------------------------------------------------
-- Users
-- ---------------------------------------------------------------------------

create function public.admin_set_user_status(
  p_user_id uuid,
  p_status public.user_status,
  p_reason text,
  p_suspended_until timestamptz default null,
  p_case_id uuid default null
)
returns public.profiles
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := private.assert_admin();
  v_profile public.profiles;
  v_listing uuid;
begin
  if p_user_id = v_admin then
    raise exception 'cannot_sanction_self' using errcode = '23514';
  end if;
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'reason_required' using errcode = '23514';
  end if;
  if p_status = 'suspended' and (p_suspended_until is null or p_suspended_until <= now()) then
    raise exception 'suspension_end_required' using errcode = '23514';
  end if;

  update public.profiles
  set status = p_status,
      suspended_until = case when p_status = 'suspended' then p_suspended_until end
  where id = p_user_id
  returning * into v_profile;
  if not found then
    raise exception 'user_not_found' using errcode = 'PT404';
  end if;

  if p_status in ('suspended', 'banned') then
    insert into public.user_sanctions (user_id, sanction_type, reason, ends_at, created_by)
    values (p_user_id, case when p_status = 'banned' then 'ban' else 'suspension' end::public.sanction_type,
            p_reason, case when p_status = 'suspended' then p_suspended_until end, v_admin);
  end if;

  if p_status = 'banned' then
    update public.listings
    set status = 'suspended', moderation_reason = 'account_banned'
    where owner_id = p_user_id and status in ('active', 'reserved');
    update public.push_tokens set revoked_at = now() where user_id = p_user_id and revoked_at is null;
  elsif p_status = 'active' then
    update public.user_sanctions set revoked_at = now()
    where user_id = p_user_id and revoked_at is null and sanction_type in ('suspension', 'ban');
    for v_listing in
      select l.id from public.listings l
      where l.owner_id = p_user_id and l.status = 'suspended' and l.moderation_reason = 'account_banned'
    loop
      update public.listings set status = 'expired', moderation_reason = null where id = v_listing;
    end loop;
  end if;

  perform private.record_moderation_action(p_case_id, 'user_status_' || p_status::text, 'user', p_user_id,
    p_reason, jsonb_build_object('suspended_until', p_suspended_until));
  perform private.notify(p_user_id, 'account_status',
    'Your account status changed', 'تم تغيير حالة حسابك', p_reason, p_reason,
    jsonb_build_object('status', p_status, 'suspended_until', p_suspended_until), 'user', p_user_id);
  return v_profile;
end
$$;

create function public.admin_reject_deletion_request(p_request_id uuid, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  update public.account_deletion_requests
  set status = 'rejected', review_note = left(p_note, 1000), processed_at = now()
  where id = p_request_id and status = 'pending';
  if not found then
    raise exception 'request_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action('deletion_request_rejected', 'account_deletion_request', p_request_id,
    jsonb_build_object('note', p_note));
end
$$;

-- ---------------------------------------------------------------------------
-- Companies
-- ---------------------------------------------------------------------------

create function private.refresh_company_license_expiry(p_company_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.companies c
  set license_expires_at = (
    select ((max(l.expires_on) + 1)::timestamp at time zone 'Asia/Kuwait')
    from public.company_licenses l
    where l.company_id = p_company_id and l.status = 'approved'
  )
  where c.id = p_company_id;
$$;

create function public.admin_review_company_license(p_license_id uuid, p_approve boolean, p_note text default null)
returns public.company_licenses
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_license public.company_licenses;
begin
  perform private.assert_admin();
  update public.company_licenses
  set status = case when p_approve then 'approved' else 'rejected' end::public.review_decision_status,
      review_note = left(p_note, 1000),
      reviewed_at = now()
  where id = p_license_id
  returning * into v_license;
  if not found then
    raise exception 'license_not_found' using errcode = 'PT404';
  end if;
  perform private.refresh_company_license_expiry(v_license.company_id);
  perform private.record_moderation_action(null,
    case when p_approve then 'license_approved' else 'license_rejected' end,
    'company_license', p_license_id, p_note, jsonb_build_object('company_id', v_license.company_id));
  return v_license;
end
$$;

create function public.admin_review_company_document(p_document_id uuid, p_approve boolean, p_note text default null)
returns public.company_documents
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_document public.company_documents;
begin
  perform private.assert_admin();
  update public.company_documents
  set status = case when p_approve then 'approved' else 'rejected' end::public.review_decision_status,
      review_note = left(p_note, 1000),
      reviewed_at = now()
  where id = p_document_id
  returning * into v_document;
  if not found then
    raise exception 'document_not_found' using errcode = 'PT404';
  end if;
  perform private.record_moderation_action(null,
    case when p_approve then 'document_approved' else 'document_rejected' end,
    'company_document', p_document_id, p_note, jsonb_build_object('company_id', v_document.company_id));
  return v_document;
end
$$;

-- p_decision: approve | reject | suspend | reinstate
create function public.admin_review_company(
  p_company_id uuid,
  p_decision text,
  p_reason text default null,
  p_case_id uuid default null
)
returns public.companies
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company public.companies;
  v_listing uuid;
begin
  perform private.assert_admin();
  select * into v_company from public.companies where id = p_company_id for update;
  if not found then
    raise exception 'company_not_found' using errcode = 'PT404';
  end if;

  if p_decision in ('approve', 'reinstate') then
    if (p_decision = 'approve' and v_company.status not in ('pending', 'rejected'))
       or (p_decision = 'reinstate' and v_company.status <> 'suspended') then
      raise exception 'invalid_company_transition' using errcode = '23514';
    end if;
    perform private.refresh_company_license_expiry(p_company_id);
    if not exists (
      select 1 from public.companies c where c.id = p_company_id and c.license_expires_at > now()
    ) then
      raise exception 'valid_license_required' using errcode = '23514',
        detail = 'Approve an unexpired commercial license first.';
    end if;
    update public.companies
    set status = 'approved', approved_at = coalesce(approved_at, now()), status_reason = null
    where id = p_company_id;
    if p_decision = 'reinstate' then
      for v_listing in
        select l.id from public.listings l
        where l.company_id = p_company_id and l.status = 'suspended' and l.moderation_reason = 'company_suspended'
      loop
        perform private.restore_listing(v_listing);
      end loop;
    end if;
  elsif p_decision = 'reject' then
    if v_company.status <> 'pending' then
      raise exception 'invalid_company_transition' using errcode = '23514';
    end if;
    update public.companies set status = 'rejected', status_reason = left(p_reason, 1000) where id = p_company_id;
  elsif p_decision = 'suspend' then
    if v_company.status <> 'approved' then
      raise exception 'invalid_company_transition' using errcode = '23514';
    end if;
    update public.companies
    set status = 'suspended', status_reason = left(p_reason, 1000), is_verified = false, verified_at = null
    where id = p_company_id;
    update public.listings
    set status = 'suspended', moderation_reason = 'company_suspended'
    where company_id = p_company_id and status in ('active', 'reserved');
  else
    raise exception 'invalid_decision' using errcode = '22023';
  end if;

  select * into v_company from public.companies where id = p_company_id;
  perform private.record_moderation_action(p_case_id, 'company_' || p_decision, 'company', p_company_id, p_reason);
  perform private.log_company_activity(p_company_id, 'company.status_' || v_company.status::text, 'company', p_company_id);
  perform private.notify(v_company.owner_id, 'company_status',
    'Company status updated', 'تم تحديث حالة الشركة', p_reason, p_reason,
    jsonb_build_object('company_id', p_company_id, 'status', v_company.status), 'company', p_company_id);
  return v_company;
end
$$;

create function public.admin_set_company_verification(p_company_id uuid, p_verified boolean)
returns public.companies
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company public.companies;
begin
  perform private.assert_admin();
  update public.companies
  set is_verified = p_verified, verified_at = case when p_verified then now() end
  where id = p_company_id and (not p_verified or status = 'approved')
  returning * into v_company;
  if not found then
    raise exception 'company_not_eligible' using errcode = '23514';
  end if;
  perform private.record_moderation_action(null,
    case when p_verified then 'company_verified' else 'company_unverified' end, 'company', p_company_id, null);
  return v_company;
end
$$;

create function public.admin_review_company_ownership_transfer(
  p_transfer_id uuid,
  p_approve boolean,
  p_note text default null
)
returns public.company_ownership_transfers
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_transfer public.company_ownership_transfers;
  v_all public.company_permission[] := enum_range(null::public.company_permission);
begin
  perform private.assert_admin();
  select * into v_transfer from public.company_ownership_transfers
  where id = p_transfer_id and status = 'pending_admin' for update;
  if not found then
    raise exception 'transfer_not_found' using errcode = 'PT404';
  end if;

  if p_approve then
    if not exists (select 1 from public.companies c where c.id = v_transfer.company_id and c.owner_id = v_transfer.from_user_id) then
      raise exception 'transfer_outdated' using errcode = '23514';
    end if;
    if not private.is_active_user(v_transfer.to_user_id) then
      raise exception 'invalid_transfer_recipient' using errcode = '23514';
    end if;
    update public.company_members
    set role = 'manager', permissions = v_all
    where company_id = v_transfer.company_id and user_id = v_transfer.from_user_id;
    insert into public.company_members (company_id, user_id, role, permissions, status, invited_by, joined_at)
    values (v_transfer.company_id, v_transfer.to_user_id, 'owner', v_all, 'active', v_transfer.from_user_id, now())
    on conflict (company_id, user_id) do update
      set role = 'owner', permissions = v_all, status = 'active',
          joined_at = coalesce(public.company_members.joined_at, now()), removed_at = null;
    update public.companies set owner_id = v_transfer.to_user_id where id = v_transfer.company_id;
  end if;

  update public.company_ownership_transfers
  set status = case when p_approve then 'approved' else 'rejected' end::public.transfer_status,
      admin_reviewed_at = now(), admin_note = left(p_note, 1000)
  where id = p_transfer_id
  returning * into v_transfer;

  perform private.record_moderation_action(null,
    case when p_approve then 'ownership_transfer_approved' else 'ownership_transfer_rejected' end,
    'company', v_transfer.company_id, p_note,
    jsonb_build_object('from_user_id', v_transfer.from_user_id, 'to_user_id', v_transfer.to_user_id));
  perform private.log_company_activity(v_transfer.company_id,
    case when p_approve then 'ownership.transferred' else 'ownership.transfer_rejected' end,
    'company_ownership_transfer', p_transfer_id);
  perform private.notify(v_transfer.from_user_id, 'company_transfer', 'Ownership transfer reviewed', 'تمت مراجعة نقل الملكية',
    p_data => jsonb_build_object('transfer_id', p_transfer_id, 'status', v_transfer.status),
    p_entity_type => 'company_ownership_transfer', p_entity_id => p_transfer_id);
  perform private.notify(v_transfer.to_user_id, 'company_transfer', 'Ownership transfer reviewed', 'تمت مراجعة نقل الملكية',
    p_data => jsonb_build_object('transfer_id', p_transfer_id, 'status', v_transfer.status),
    p_entity_type => 'company_ownership_transfer', p_entity_id => p_transfer_id);
  return v_transfer;
end
$$;

-- ---------------------------------------------------------------------------
-- Listings, fraud and reviews
-- ---------------------------------------------------------------------------

-- p_action: suspend | restore | remove
create function public.admin_moderate_listing(
  p_listing_id uuid,
  p_action text,
  p_reason text default null,
  p_case_id uuid default null
)
returns public.listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
begin
  perform private.assert_admin();
  select * into v_listing from public.listings where id = p_listing_id for update;
  if not found then
    raise exception 'listing_not_found' using errcode = 'PT404';
  end if;
  case p_action
    when 'suspend' then
      update public.listings set status = 'suspended', moderation_reason = left(p_reason, 1000)
      where id = p_listing_id;
    when 'restore' then
      if v_listing.status <> 'suspended' then
        raise exception 'listing_not_suspended' using errcode = '23514';
      end if;
      perform private.restore_listing(p_listing_id);
    when 'remove' then
      update public.listings set status = 'removed', moderation_reason = left(p_reason, 1000)
      where id = p_listing_id;
    else
      raise exception 'invalid_action' using errcode = '22023';
  end case;
  select * into v_listing from public.listings where id = p_listing_id;
  perform private.record_moderation_action(p_case_id, 'listing_' || p_action, 'listing', p_listing_id, p_reason);
  perform private.notify(v_listing.owner_id, 'listing_moderated', 'Listing moderation update', 'تحديث بشأن إعلانك',
    p_reason, p_reason, jsonb_build_object('listing_id', p_listing_id, 'status', v_listing.status),
    'listing', p_listing_id);
  return v_listing;
end
$$;

create function public.admin_review_fraud_flag(p_flag_id uuid, p_confirm boolean, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_flag public.listing_fraud_flags;
  v_open_score integer;
begin
  perform private.assert_admin();
  update public.listing_fraud_flags
  set status = case when p_confirm then 'confirmed' else 'cleared' end::public.fraud_flag_status,
      reviewed_by = auth.uid(), reviewed_at = now(), resolution_note = left(p_note, 1000)
  where id = p_flag_id and status = 'open'
  returning * into v_flag;
  if not found then
    raise exception 'flag_not_found' using errcode = 'PT404';
  end if;

  if p_confirm then
    update public.listings
    set fraud_status = 'confirmed',
        status = case when status in ('active', 'reserved') then 'suspended' else status end,
        moderation_reason = coalesce(moderation_reason, 'fraud_confirmed')
    where id = v_flag.listing_id;
  else
    select coalesce(sum(f.score), 0) into v_open_score
    from public.listing_fraud_flags f where f.listing_id = v_flag.listing_id and f.status = 'open';
    update public.listings
    set fraud_score = least(100, v_open_score),
        fraud_status = case when v_open_score = 0 and fraud_status <> 'confirmed' then 'cleared' else fraud_status end
    where id = v_flag.listing_id;
  end if;
  perform private.record_moderation_action(null,
    case when p_confirm then 'fraud_confirmed' else 'fraud_cleared' end, 'listing', v_flag.listing_id, p_note,
    jsonb_build_object('flag_id', p_flag_id, 'reason_code', v_flag.reason_code));
end
$$;

create function public.admin_moderate_review(
  p_review_id uuid,
  p_status public.review_status,
  p_reason text default null,
  p_case_id uuid default null
)
returns public.reviews
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_review public.reviews;
begin
  perform private.assert_admin();
  update public.reviews
  set status = p_status, moderation_reason = left(p_reason, 1000), moderated_at = now()
  where id = p_review_id
  returning * into v_review;
  if not found then
    raise exception 'review_not_found' using errcode = 'PT404';
  end if;
  perform private.record_moderation_action(p_case_id, 'review_' || p_status::text, 'review', p_review_id, p_reason);
  return v_review;
end
$$;

-- ---------------------------------------------------------------------------
-- Reports, appeals and support
-- ---------------------------------------------------------------------------

create function public.admin_update_report(
  p_report_id uuid,
  p_status public.report_status,
  p_resolution_note text default null
)
returns public.reports
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports;
begin
  perform private.assert_admin();
  update public.reports
  set status = p_status,
      resolution_note = left(p_resolution_note, 1000),
      resolved_at = case when p_status in ('resolved', 'dismissed') then now() end
  where id = p_report_id
  returning * into v_report;
  if not found then
    raise exception 'report_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action('report_' || p_status::text, 'report', p_report_id);
  if p_status in ('resolved', 'dismissed') then
    perform private.notify(v_report.reporter_id, 'report_update', 'Your report was reviewed', 'تمت مراجعة بلاغك',
      p_resolution_note, p_resolution_note, jsonb_build_object('report_id', p_report_id, 'status', p_status),
      'report', p_report_id, 'report_update:' || p_report_id::text || ':' || p_status::text);
  end if;
  return v_report;
end
$$;

create function public.admin_review_appeal(p_appeal_id uuid, p_accept boolean, p_response text)
returns public.appeals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_appeal public.appeals;
  v_sanction public.user_sanctions;
begin
  perform private.assert_admin();
  select * into v_appeal from public.appeals where id = p_appeal_id and status = 'pending' for update;
  if not found then
    raise exception 'appeal_not_found' using errcode = 'PT404';
  end if;

  if p_accept then
    if v_appeal.sanction_id is not null then
      update public.user_sanctions set revoked_at = now() where id = v_appeal.sanction_id
      returning * into v_sanction;
      if v_sanction.sanction_type in ('suspension', 'ban') and not exists (
        select 1 from public.user_sanctions s
        where s.user_id = v_appeal.user_id and s.revoked_at is null and s.sanction_type in ('suspension', 'ban')
          and (s.ends_at is null or s.ends_at > now())
      ) then
        update public.profiles set status = 'active', suspended_until = null where id = v_appeal.user_id;
      end if;
    elsif v_appeal.listing_id is not null then
      perform private.restore_listing(v_appeal.listing_id);
    elsif v_appeal.review_id is not null then
      update public.reviews set status = 'published', moderation_reason = null, moderated_at = now()
      where id = v_appeal.review_id;
    elsif v_appeal.company_id is not null then
      update public.companies
      set status = 'pending', status_reason = null
      where id = v_appeal.company_id and status in ('rejected', 'suspended');
    end if;
  end if;

  update public.appeals
  set status = case when p_accept then 'accepted' else 'rejected' end::public.appeal_status,
      admin_response = left(p_response, 2000), reviewed_at = now()
  where id = p_appeal_id
  returning * into v_appeal;

  perform private.record_moderation_action(null, case when p_accept then 'appeal_accepted' else 'appeal_rejected' end,
    'appeal', p_appeal_id, p_response);
  perform private.notify(v_appeal.user_id, 'appeal_update', 'Your appeal was reviewed', 'تمت مراجعة طعنك',
    p_response, p_response, jsonb_build_object('appeal_id', p_appeal_id, 'status', v_appeal.status),
    'appeal', p_appeal_id);
  return v_appeal;
end
$$;

create function public.admin_update_support_ticket(
  p_ticket_id uuid,
  p_status public.ticket_status default null,
  p_priority public.ticket_priority default null
)
returns public.support_tickets
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ticket public.support_tickets;
begin
  perform private.assert_admin();
  update public.support_tickets
  set status = coalesce(p_status, status),
      priority = coalesce(p_priority, priority),
      closed_at = case when coalesce(p_status, status) = 'closed' then coalesce(closed_at, now()) end
  where id = p_ticket_id
  returning * into v_ticket;
  if not found then
    raise exception 'ticket_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action('support_ticket_updated', 'support_ticket', p_ticket_id,
    jsonb_build_object('status', p_status, 'priority', p_priority));
  return v_ticket;
end
$$;

-- ---------------------------------------------------------------------------
-- Analytics
-- ---------------------------------------------------------------------------

create function public.admin_dashboard_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return jsonb_build_object(
    'generated_at', now(),
    'users', jsonb_build_object(
      'total', (select count(*) from public.profiles),
      'new_7d', (select count(*) from public.profiles where created_at > now() - interval '7 days'),
      'suspended', (select count(*) from public.profiles where status = 'suspended'),
      'banned', (select count(*) from public.profiles where status = 'banned'),
      'pending_deletion', (select count(*) from public.account_deletion_requests where status = 'pending')),
    'listings', jsonb_build_object(
      'live', (select count(*) from public.listings where status in ('active', 'reserved') and expires_at > now()),
      'new_7d', (select count(*) from public.listings where created_at > now() - interval '7 days'),
      'by_status', (select coalesce(jsonb_object_agg(s.status, s.n), '{}'::jsonb)
                    from (select status, count(*) as n from public.listings group by status) s),
      'live_by_country', (select coalesce(jsonb_object_agg(c.code, s.n), '{}'::jsonb)
                          from (select country_id, count(*) as n from public.listings
                                where status in ('active', 'reserved') and expires_at > now()
                                group by country_id) s
                          join public.countries c on c.id = s.country_id),
      'live_by_category', (select coalesce(jsonb_object_agg(c.slug, s.n), '{}'::jsonb)
                           from (select category_id, count(*) as n from public.listings
                                 where status in ('active', 'reserved') and expires_at > now()
                                 group by category_id) s
                           join public.categories c on c.id = s.category_id)),
    'companies', jsonb_build_object(
      'pending', (select count(*) from public.companies where status = 'pending'),
      'approved', (select count(*) from public.companies where status = 'approved'),
      'licenses_pending', (select count(*) from public.company_licenses where status = 'pending'),
      'documents_pending', (select count(*) from public.company_documents where status = 'pending'),
      'transfers_pending', (select count(*) from public.company_ownership_transfers where status = 'pending_admin'),
      'licenses_expiring_30d', (select count(*) from public.companies
                                where status = 'approved' and license_expires_at < now() + interval '30 days')),
    'moderation', jsonb_build_object(
      'open_reports', (select count(*) from public.reports where status in ('open', 'in_review')),
      'open_cases', (select count(*) from public.moderation_cases where status in ('open', 'investigating')),
      'open_fraud_flags', (select count(*) from public.listing_fraud_flags where status = 'open'),
      'pending_appeals', (select count(*) from public.appeals where status = 'pending')),
    'support', jsonb_build_object(
      'open_tickets', (select count(*) from public.support_tickets where status in ('open', 'in_progress')),
      'awaiting_user', (select count(*) from public.support_tickets where status = 'pending_user'),
      'avg_satisfaction_30d', (select round(avg(satisfaction_rating)::numeric, 2) from public.support_tickets
                               where rated_at > now() - interval '30 days')),
    'chat', jsonb_build_object(
      'messages_24h', (select count(*) from public.messages where created_at > now() - interval '24 hours'))
  );
end
$$;

create function private.rollup_platform_daily_stats(p_day date default (current_date - 1))
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.platform_daily_stats (day, new_users, new_listings, published_listings, live_listings,
                                           new_companies, new_reports, new_tickets, messages_sent, computed_at)
  select p_day,
    (select count(*) from public.profiles where created_at >= p_day and created_at < p_day + 1),
    (select count(*) from public.listings where created_at >= p_day and created_at < p_day + 1),
    (select count(*) from public.listings where published_at >= p_day and published_at < p_day + 1),
    (select count(*) from public.listings where status in ('active', 'reserved') and expires_at > now()),
    (select count(*) from public.companies where created_at >= p_day and created_at < p_day + 1),
    (select count(*) from public.reports where created_at >= p_day and created_at < p_day + 1),
    (select count(*) from public.support_tickets where created_at >= p_day and created_at < p_day + 1),
    (select count(*) from public.messages where created_at >= p_day and created_at < p_day + 1),
    now()
  on conflict (day) do update set
    new_users = excluded.new_users, new_listings = excluded.new_listings,
    published_listings = excluded.published_listings, live_listings = excluded.live_listings,
    new_companies = excluded.new_companies, new_reports = excluded.new_reports,
    new_tickets = excluded.new_tickets, messages_sent = excluded.messages_sent,
    computed_at = excluded.computed_at;
$$;
