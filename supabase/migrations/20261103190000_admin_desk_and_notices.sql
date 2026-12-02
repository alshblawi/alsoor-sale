-- In-app reaction notices, admin review alerts, announcement dispatch,
-- and the three business-rule settings the app already enforces.
-- Does not insert into private.admin_users and does not assign an administrator.
--
-- Apply after 20261103180000_listing_reactions.sql. The new enum value is
-- added in its own statement and is not inserted by this file, so the file
-- can run in one transaction. After commit, listing_reaction cannot be
-- removed from the enum without recreating the type. Rollback of the rest:
-- drop the new triggers and functions, drop public.app_settings, and restore
-- the previous support, reaction, and duration function bodies. Do not
-- deploy this file from the app.

alter type public.notification_type add value if not exists 'listing_reaction';

create or replace function private.notify_admins(
  p_type public.notification_type,
  p_title_en text,
  p_title_ar text,
  p_body_en text default null,
  p_body_ar text default null,
  p_data jsonb default '{}'::jsonb,
  p_entity_type text default null,
  p_entity_id uuid default null,
  p_dedupe_key text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid;
begin
  for v_admin in select a.user_id from private.admin_users a loop
    perform private.notify(
      v_admin, p_type, p_title_en, p_title_ar, p_body_en, p_body_ar,
      p_data, p_entity_type, p_entity_id, p_dedupe_key
    );
  end loop;
end
$$;

create or replace function private.listing_reactions_after_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
begin
  if tg_op = 'INSERT' then
    perform private.listing_reactions_apply(new.listing_id, new.reaction, 1);
  elsif tg_op = 'DELETE' then
    perform private.listing_reactions_apply(old.listing_id, old.reaction, -1);
    return null;
  elsif old.reaction is distinct from new.reaction then
    perform private.listing_reactions_apply(old.listing_id, old.reaction, -1);
    perform private.listing_reactions_apply(new.listing_id, new.reaction, 1);
  end if;

  if tg_op = 'INSERT' or old.reaction is distinct from new.reaction then
    select l.owner_id into v_owner from public.listings l where l.id = new.listing_id;
    if v_owner is not null and v_owner is distinct from new.user_id then
      -- clock_timestamp() distinguishes a later return to the same reaction
      -- from a replay. Repeating the same reaction does not reach this call.
      perform private.notify(
        v_owner,
        'listing_reaction',
        case when new.reaction = 'up'
          then 'Someone liked your listing' else 'Someone disliked your listing' end,
        case when new.reaction = 'up'
          then 'أعجب شخص بإعلانك' else 'لم يعجب شخص بإعلانك' end,
        null,
        null,
        jsonb_build_object('listing_id', new.listing_id, 'reaction', new.reaction),
        'listing',
        new.listing_id,
        'listing_reaction:' || new.listing_id::text || ':' || new.user_id::text
          || ':' || new.reaction || ':' || clock_timestamp()::text
      );
    end if;
  end if;
  return null;
end
$$;

create or replace function private.support_messages_after_insert()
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
    if v_owner is not null and v_owner is distinct from new.author_id then
      perform private.notify(
        v_owner, 'support_reply',
        'Support replied to your ticket', 'رد الدعم على تذكرتك',
        left(new.body, 140), left(new.body, 140),
        jsonb_build_object('ticket_id', new.ticket_id),
        'support_ticket', new.ticket_id, 'support:' || new.id::text
      );
    end if;
    return null;
  end if;

  perform private.notify_admins(
    'support_reply',
    'New support message', 'رسالة دعم جديدة',
    left(new.body, 140), left(new.body, 140),
    jsonb_build_object('ticket_id', new.ticket_id),
    'support_ticket', new.ticket_id, 'support:' || new.id::text
  );
  return null;
end
$$;

create function private.reports_notify_admins()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify_admins(
    'report_update',
    'New report', 'بلاغ جديد',
    new.reason::text, new.reason::text,
    jsonb_build_object('report_id', new.id, 'target_type', new.target_type),
    'report', new.id, 'admin_report:' || new.id::text
  );
  return null;
end
$$;

create trigger reports_notify_admins
  after insert on public.reports
  for each row execute function private.reports_notify_admins();

create function private.companies_notify_admins()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'pending'
     and (tg_op = 'INSERT' or old.status is distinct from 'pending') then
    perform private.notify_admins(
      'company_status',
      'Company verification request', 'طلب توثيق شركة',
      coalesce(new.name_en, new.name_ar, new.slug),
      coalesce(new.name_ar, new.name_en, new.slug),
      jsonb_build_object('company_id', new.id),
      'company', new.id,
      'company_pending:' || new.id::text || ':' || clock_timestamp()::text
    );
  end if;
  return null;
end
$$;

create trigger companies_notify_admins
  after insert or update of status on public.companies
  for each row execute function private.companies_notify_admins();

create function private.company_documents_notify_admins()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'pending' then
    perform private.notify_admins(
      'company_status',
      'Company document awaiting review', 'مستند شركة بانتظار المراجعة',
      new.document_type::text, new.document_type::text,
      jsonb_build_object('company_id', new.company_id, 'document_id', new.id),
      'company', new.company_id, 'company_document:' || new.id::text
    );
  end if;
  return null;
end
$$;

create trigger company_documents_notify_admins
  after insert on public.company_documents
  for each row execute function private.company_documents_notify_admins();

create function private.fraud_flags_notify_admins()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'open' then
    perform private.notify_admins(
      'system',
      'Suspicious activity needs review', 'نشاط يحتاج إلى مراجعة',
      new.reason_code, new.reason_code,
      jsonb_build_object('listing_id', new.listing_id, 'flag_id', new.id),
      'listing', new.listing_id, 'fraud_flag:' || new.id::text
    );
  end if;
  return null;
end
$$;

create trigger fraud_flags_notify_admins
  after insert on public.listing_fraud_flags
  for each row execute function private.fraud_flags_notify_admins();

create table public.app_settings (
  key text primary key,
  value integer not null,
  updated_at timestamptz not null default now(),
  constraint app_settings_known_key check (key in (
    'individual_active_listing_limit',
    'listing_duration_days',
    'listing_renewal_window_hours'
  )),
  constraint app_settings_value_range check (
    (key = 'individual_active_listing_limit' and value between 1 and 100)
    or (key = 'listing_duration_days' and value between 1 and 90)
    or (key = 'listing_renewal_window_hours' and value between 1 and 168)
  )
);

insert into public.app_settings (key, value) values
  ('individual_active_listing_limit', 3),
  ('listing_duration_days', 7),
  ('listing_renewal_window_hours', 48);

alter table public.app_settings enable row level security;
revoke all on public.app_settings from anon, authenticated;
grant select on public.app_settings to authenticated;

create policy "admin reads app settings"
  on public.app_settings for select to authenticated
  using ((select private.is_admin()));

create or replace function private.individual_active_listing_limit()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select value from public.app_settings where key = 'individual_active_listing_limit'),
    3
  )
$$;

create or replace function private.listing_duration()
returns interval
language sql
stable
security definer
set search_path = ''
as $$
  select make_interval(days => coalesce(
    (select value from public.app_settings where key = 'listing_duration_days'),
    7
  ))
$$;

create or replace function private.listing_renewal_window()
returns interval
language sql
stable
security definer
set search_path = ''
as $$
  select make_interval(hours => coalesce(
    (select value from public.app_settings where key = 'listing_renewal_window_hours'),
    48
  ))
$$;

create function public.admin_set_app_setting(p_key text, p_value integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if p_key not in (
    'individual_active_listing_limit',
    'listing_duration_days',
    'listing_renewal_window_hours'
  ) then
    raise exception 'setting_not_found' using errcode = 'PT404';
  end if;
  if (p_key = 'individual_active_listing_limit' and p_value not between 1 and 100)
     or (p_key = 'listing_duration_days' and p_value not between 1 and 90)
     or (p_key = 'listing_renewal_window_hours' and p_value not between 1 and 168) then
    raise exception 'invalid_setting' using errcode = '23514';
  end if;
  update public.app_settings set value = p_value, updated_at = now() where key = p_key;
  if not found then
    raise exception 'setting_not_found' using errcode = 'PT404';
  end if;
  perform private.log_admin_action(
    'app_setting_updated', 'app_setting', null,
    jsonb_build_object('key', p_key, 'value', p_value)
  );
end
$$;

-- Sends one due campaign. The shared dispatcher also sends every other due
-- campaign, so an announcement must not use it or its count is mixed.
create function private.dispatch_campaign(p_campaign_id uuid, p_batch integer)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_campaign public.notification_campaigns;
  v_inserted integer;
  v_selected integer;
  v_last uuid;
begin
  select * into v_campaign
  from public.notification_campaigns
  where id = p_campaign_id
  for update;
  if not found then
    return 0;
  end if;
  if v_campaign.status not in ('scheduled', 'sending')
     or v_campaign.scheduled_at is null
     or v_campaign.scheduled_at > now() then
    return v_campaign.recipient_count;
  end if;

  with batch as (
    select p.id
    from public.profiles p
    where p.status = 'active'
      and (v_campaign.dispatch_cursor is null or p.id > v_campaign.dispatch_cursor)
      and (cardinality(v_campaign.target_country_ids) = 0 or p.country_id = any (v_campaign.target_country_ids))
      and (cardinality(v_campaign.target_account_types) = 0 or p.account_type = any (v_campaign.target_account_types))
      and (cardinality(v_campaign.target_languages) = 0 or p.preferred_language = any (v_campaign.target_languages))
      and (cardinality(v_campaign.target_category_ids) = 0 or exists (
            select 1 from public.favorites f join public.listings l on l.id = f.listing_id
            where f.user_id = p.id and l.category_id = any (v_campaign.target_category_ids))
          or exists (
            select 1 from public.saved_searches s
            where s.user_id = p.id
              and private.try_uuid(s.filters ->> 'category_id') = any (v_campaign.target_category_ids))
          or exists (
            select 1 from public.listings l
            where l.owner_id = p.id and l.category_id = any (v_campaign.target_category_ids)))
    order by p.id
    limit greatest(p_batch, 1)
  ),
  inserted as (
    insert into public.notifications (
      user_id, type, title_en, title_ar, body_en, body_ar, data,
      entity_type, entity_id, campaign_id, dedupe_key, push_status
    )
    select b.id, 'campaign', v_campaign.title_en, v_campaign.title_ar,
           v_campaign.body_en, v_campaign.body_ar,
           jsonb_build_object('deep_link', v_campaign.deep_link),
           'campaign', v_campaign.id, v_campaign.id, 'campaign:' || v_campaign.id::text,
           case when coalesce(np.push_enabled, true) then 'pending' else 'skipped' end::public.push_status
    from batch b
    left join public.notification_preferences np
      on np.user_id = b.id and np.notification_type = 'campaign'
    where coalesce(np.in_app_enabled, true) or coalesce(np.push_enabled, true)
    on conflict (user_id, dedupe_key) where dedupe_key is not null do nothing
    returning 1
  )
  select (select count(*) from inserted), (select count(*) from batch), (select max(id::text)::uuid from batch)
  into v_inserted, v_selected, v_last;

  update public.notification_campaigns
  set status = case when v_selected < greatest(p_batch, 1) then 'sent' else 'sending' end::public.campaign_status,
      sent_at = case when v_selected < greatest(p_batch, 1) then now() end,
      dispatch_cursor = coalesce(v_last, dispatch_cursor),
      recipient_count = recipient_count + v_inserted
  where id = v_campaign.id;
  return v_inserted;
end
$$;

create function public.admin_publish_announcement(
  p_title_en text,
  p_title_ar text,
  p_body_en text default null,
  p_body_ar text default null,
  p_language text default null
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_sent integer;
begin
  perform private.assert_admin();
  if char_length(btrim(coalesce(p_title_en, ''))) not between 1 and 200
     or char_length(btrim(coalesce(p_title_ar, ''))) not between 1 and 200 then
    raise exception 'invalid_announcement' using errcode = '23514';
  end if;
  if p_language is not null and p_language not in ('ar', 'en') then
    raise exception 'invalid_language' using errcode = '23514';
  end if;

  insert into public.notification_campaigns (
    name, title_en, title_ar, body_en, body_ar, target_languages,
    scheduled_at, status, created_by
  ) values (
    left(btrim(p_title_en), 120),
    left(btrim(p_title_en), 200),
    left(btrim(p_title_ar), 200),
    left(p_body_en, 1000),
    left(p_body_ar, 1000),
    case when p_language is null then '{}'::text[] else array[p_language] end,
    now(),
    'scheduled',
    auth.uid()
  )
  returning id into v_id;

  v_sent := private.dispatch_campaign(v_id, 500);
  perform private.log_admin_action(
    'announcement_published', 'notification_campaign', v_id,
    jsonb_build_object('sent', v_sent, 'language', p_language)
  );
  return v_sent;
end
$$;

create function public.admin_set_job_application_status(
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
  v_from public.application_status;
begin
  perform private.assert_admin();
  if p_status in ('submitted', 'withdrawn') then
    raise exception 'invalid_status_transition' using errcode = '23514';
  end if;
  select * into v_application from public.job_applications where id = p_application_id for update;
  if not found then
    raise exception 'application_not_found' using errcode = 'PT404';
  end if;
  v_from := v_application.status;
  if v_from in ('withdrawn', 'hired', 'rejected') then
    raise exception 'invalid_status_transition' using errcode = '23514';
  end if;
  if v_from = p_status then
    return v_application;
  end if;
  v_application := private.change_application_status(p_application_id, p_status, p_message);
  perform private.notify(
    v_application.applicant_id, 'job_application_status',
    'Your application was updated', 'تم تحديث طلبك',
    p_data => jsonb_build_object('application_id', p_application_id, 'status', p_status),
    p_entity_type => 'job_application', p_entity_id => p_application_id,
    p_dedupe_key => 'application_status:' || p_application_id::text || ':'
      || v_from::text || ':' || p_status::text || ':' || v_application.status_changed_at::text
  );
  perform private.log_admin_action(
    'job_application_' || p_status::text, 'job_application', p_application_id
  );
  return v_application;
end
$$;

create function public.admin_set_case_status(
  p_case_id uuid,
  p_status public.case_status,
  p_resolution text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.case_status;
  v_target_type text;
  v_target_id uuid;
begin
  perform private.assert_admin();
  select status, target_type::text, target_id
    into v_status, v_target_type, v_target_id
  from public.moderation_cases
  where id = p_case_id
  for update;
  if not found then
    raise exception 'case_not_found' using errcode = 'PT404';
  end if;
  if v_status = p_status then
    return;
  end if;
  if not (
    (v_status = 'open' and p_status in ('investigating', 'action_taken', 'closed'))
    or (v_status = 'investigating' and p_status in ('open', 'action_taken', 'closed'))
    or (v_status = 'action_taken' and p_status in ('investigating', 'closed'))
    or (v_status = 'closed' and p_status in ('open', 'investigating'))
  ) then
    raise exception 'invalid_status_transition' using errcode = '23514';
  end if;
  -- closed_at stays with private.case_closed_at(). A null resolution keeps
  -- the note already stored on the case.
  update public.moderation_cases
  set status = p_status,
      resolution = coalesce(left(p_resolution, 2000), resolution)
  where id = p_case_id;
  perform private.record_moderation_action(
    p_case_id, 'case_' || p_status::text, v_target_type, v_target_id, p_resolution
  );
end
$$;

revoke all on function private.notify_admins(
  public.notification_type, text, text, text, text, jsonb, text, uuid, text
) from public, anon, authenticated, service_role;
revoke all on function private.reports_notify_admins() from public, anon, authenticated, service_role;
revoke all on function private.companies_notify_admins() from public, anon, authenticated, service_role;
revoke all on function private.company_documents_notify_admins() from public, anon, authenticated, service_role;
revoke all on function private.fraud_flags_notify_admins() from public, anon, authenticated, service_role;
revoke all on function private.listing_reactions_after_write() from public, anon, authenticated, service_role;
revoke all on function private.dispatch_campaign(uuid, integer) from public, anon, authenticated, service_role;
revoke all on function private.individual_active_listing_limit() from public, anon, authenticated, service_role;
revoke all on function private.listing_duration() from public, anon, authenticated, service_role;
revoke all on function private.listing_renewal_window() from public, anon, authenticated, service_role;

revoke insert, update, delete, truncate on public.app_settings from public, anon, authenticated, service_role;

revoke all on function public.admin_set_app_setting(text, integer) from public, anon, authenticated, service_role;
revoke all on function public.admin_publish_announcement(text, text, text, text, text) from public, anon, authenticated, service_role;
revoke all on function public.admin_set_job_application_status(uuid, public.application_status, text) from public, anon, authenticated, service_role;
revoke all on function public.admin_set_case_status(uuid, public.case_status, text) from public, anon, authenticated, service_role;

grant execute on function public.admin_set_app_setting(text, integer) to authenticated;
grant execute on function public.admin_publish_announcement(text, text, text, text, text) to authenticated;
grant execute on function public.admin_set_job_application_status(uuid, public.application_status, text) to authenticated;
grant execute on function public.admin_set_case_status(uuid, public.case_status, text) to authenticated;
