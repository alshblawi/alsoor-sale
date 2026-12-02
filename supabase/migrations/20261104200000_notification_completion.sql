-- Verification decisions, renewal reminders, and announcement audiences.
-- Not deployed by the app. Apply in the Supabase SQL editor after review.
-- Existing rows are kept. No notification is deleted.

alter table public.notification_campaigns
  add column if not exists target_user_ids uuid[] not null default '{}',
  add column if not exists target_company_ids uuid[] not null default '{}';

create or replace function private.listings_notify_renewed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.last_renewed_at is distinct from old.last_renewed_at
     and new.status in ('active', 'reserved')
     and new.owner_id is not null then
    perform private.notify(
      new.owner_id,
      'listing_renewed',
      'Your listing was renewed',
      'تم تجديد إعلانك',
      new.title,
      new.title,
      jsonb_build_object('listing_id', new.id),
      'listing',
      new.id,
      'listing_renewed:' || new.id::text || ':' || extract(epoch from new.last_renewed_at)::bigint::text
    );
  end if;
  return null;
end
$$;

drop trigger if exists listings_notify_renewed on public.listings;
create trigger listings_notify_renewed
  after update of last_renewed_at on public.listings
  for each row execute function private.listings_notify_renewed();

create or replace function public.admin_set_profile_verification(
  p_user_id uuid,
  p_verified boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  if not exists (select 1 from public.profiles where id = p_user_id) then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;
  update public.profiles
  set is_verified = p_verified
  where id = p_user_id
    and (not p_verified or status = 'active');
  if not found then
    raise exception 'profile_not_eligible' using errcode = '23514';
  end if;
  perform private.record_moderation_action(
    null,
    case when p_verified then 'profile_verified' else 'profile_unverified' end,
    'profile',
    p_user_id,
    null
  );
  perform private.notify(
    p_user_id,
    'account_status',
    case when p_verified then 'Your account is verified' else 'Your verification was removed' end,
    case when p_verified then 'تم توثيق حسابك' else 'تمت إزالة التوثيق' end,
    null,
    null,
    jsonb_build_object('verified', p_verified),
    'profile',
    p_user_id,
    'profile_verification:' || p_user_id::text || ':' || p_verified::text || ':' || clock_timestamp()::text
  );
end
$$;

create or replace function public.admin_set_company_verification(
  p_company_id uuid,
  p_verified boolean
)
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
  set is_verified = p_verified,
      verified_at = case when p_verified then now() end
  where id = p_company_id
    and (not p_verified or status = 'approved')
  returning * into v_company;
  if not found then
    raise exception 'company_not_eligible' using errcode = '23514';
  end if;
  perform private.record_moderation_action(
    null,
    case when p_verified then 'company_verified' else 'company_unverified' end,
    'company',
    p_company_id,
    null
  );
  perform private.notify(
    v_company.owner_id,
    'company_status',
    case when p_verified then 'Your company is verified' else 'Your company verification was removed' end,
    case when p_verified then 'تم توثيق شركتك' else 'تمت إزالة توثيق الشركة' end,
    coalesce(v_company.name_en, v_company.name_ar),
    coalesce(v_company.name_ar, v_company.name_en),
    jsonb_build_object('company_id', p_company_id, 'verified', p_verified),
    'company',
    p_company_id,
    'company_verification:' || p_company_id::text || ':' || p_verified::text || ':' || clock_timestamp()::text
  );
  return v_company;
end
$$;

create or replace function private.dispatch_campaign(p_campaign_id uuid, p_batch integer)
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
      and (
        (cardinality(v_campaign.target_user_ids) = 0 and cardinality(v_campaign.target_company_ids) = 0)
        or p.id = any (v_campaign.target_user_ids)
        or exists (
          select 1
          from public.companies c
          where c.id = any (v_campaign.target_company_ids)
            and (
              c.owner_id = p.id
              or exists (
                select 1 from public.company_members m
                where m.company_id = c.id
                  and m.user_id = p.id
                  and m.status = 'active'
              )
            )
        )
      )
      and (
        cardinality(v_campaign.target_category_ids) = 0
        or exists (
          select 1 from public.favorites f join public.listings l on l.id = f.listing_id
          where f.user_id = p.id and l.category_id = any (v_campaign.target_category_ids)
        )
        or exists (
          select 1 from public.saved_searches s
          where s.user_id = p.id
            and private.try_uuid(s.filters ->> 'category_id') = any (v_campaign.target_category_ids)
        )
        or exists (
          select 1 from public.listings l
          where l.owner_id = p.id and l.category_id = any (v_campaign.target_category_ids)
        )
      )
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

create or replace function private.dispatch_due_campaigns(p_batch integer default 5000)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_total integer := 0;
begin
  for v_id in
    select c.id
    from public.notification_campaigns c
    where c.status in ('scheduled', 'sending')
      and c.scheduled_at <= now()
    order by c.scheduled_at
    limit 5
    for update skip locked
  loop
    v_total := v_total + private.dispatch_campaign(v_id, greatest(p_batch, 1));
  end loop;
  return v_total;
end
$$;

drop function if exists public.admin_publish_announcement(text, text, text, text, text);

create function public.admin_publish_announcement(
  p_title_en text,
  p_title_ar text,
  p_body_en text default null,
  p_body_ar text default null,
  p_language text default null,
  p_country_ids uuid[] default '{}',
  p_account_types text[] default '{}',
  p_user_ids uuid[] default '{}',
  p_company_ids uuid[] default '{}'
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_sent integer;
  v_types public.account_type[];
begin
  perform private.assert_admin();
  if char_length(btrim(coalesce(p_title_en, ''))) not between 1 and 200
     or char_length(btrim(coalesce(p_title_ar, ''))) not between 1 and 200 then
    raise exception 'invalid_announcement' using errcode = '23514';
  end if;
  if p_language is not null and p_language not in ('ar', 'en') then
    raise exception 'invalid_language' using errcode = '23514';
  end if;
  if exists (
    select 1 from unnest(coalesce(p_account_types, '{}'::text[])) as kind
    where kind not in ('personal', 'company')
  ) then
    raise exception 'invalid_announcement' using errcode = '23514';
  end if;
  if exists (
    select 1 from unnest(coalesce(p_country_ids, '{}'::uuid[])) as country_id
    where not exists (select 1 from public.countries c where c.id = country_id)
  ) or exists (
    select 1 from unnest(coalesce(p_user_ids, '{}'::uuid[])) as user_id
    where not exists (select 1 from public.profiles p where p.id = user_id)
  ) or exists (
    select 1 from unnest(coalesce(p_company_ids, '{}'::uuid[])) as company_id
    where not exists (select 1 from public.companies c where c.id = company_id)
  ) then
    raise exception 'invalid_announcement' using errcode = '23514';
  end if;

  select coalesce(array_agg(kind::public.account_type), '{}'::public.account_type[])
  into v_types
  from unnest(coalesce(p_account_types, '{}'::text[])) as kind;

  insert into public.notification_campaigns (
    name, title_en, title_ar, body_en, body_ar, target_languages,
    target_country_ids, target_account_types, target_user_ids, target_company_ids,
    scheduled_at, status, created_by
  ) values (
    left(btrim(p_title_en), 120),
    left(btrim(p_title_en), 200),
    left(btrim(p_title_ar), 200),
    left(p_body_en, 1000),
    left(p_body_ar, 1000),
    case when p_language is null then '{}'::text[] else array[p_language] end,
    coalesce(p_country_ids, '{}'),
    v_types,
    coalesce(p_user_ids, '{}'),
    coalesce(p_company_ids, '{}'),
    now(),
    'scheduled',
    auth.uid()
  )
  returning id into v_id;

  v_sent := private.dispatch_campaign(v_id, 500);
  perform private.log_admin_action(
    'announcement_published', 'notification_campaign', v_id,
    jsonb_build_object(
      'sent', v_sent,
      'language', p_language,
      'countries', coalesce(cardinality(p_country_ids), 0),
      'account_types', coalesce(cardinality(p_account_types), 0),
      'users', coalesce(cardinality(p_user_ids), 0),
      'companies', coalesce(cardinality(p_company_ids), 0)
    )
  );
  return v_sent;
end
$$;

create function public.admin_list_announcements(p_limit integer default 20)
returns table (
  id uuid,
  title_en text,
  status text,
  recipient_count integer,
  push_pending integer,
  push_sent integer,
  push_failed integer,
  push_skipped integer,
  deliveries_sent integer,
  deliveries_failed integer,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin();
  return query
  select c.id,
         c.title_en,
         c.status::text,
         c.recipient_count,
         count(distinct n.id) filter (where n.push_status = 'pending')::integer,
         count(distinct n.id) filter (where n.push_status = 'sent')::integer,
         count(distinct n.id) filter (where n.push_status = 'failed')::integer,
         count(distinct n.id) filter (where n.push_status = 'skipped')::integer,
         count(d.id) filter (where d.status = 'sent')::integer,
         count(d.id) filter (where d.status = 'failed')::integer,
         c.created_at
  from public.notification_campaigns c
  left join public.notifications n on n.campaign_id = c.id
  left join public.notification_deliveries d on d.notification_id = n.id
  group by c.id
  order by c.created_at desc
  limit least(greatest(coalesce(p_limit, 20), 1), 40);
end
$$;

revoke all on function private.listings_notify_renewed() from public, anon, authenticated, service_role;
revoke all on function private.dispatch_campaign(uuid, integer) from public, anon, authenticated, service_role;
revoke all on function private.dispatch_due_campaigns(integer) from public, anon, authenticated, service_role;
revoke all on function public.admin_publish_announcement(text, text, text, text, text, uuid[], text[], uuid[], uuid[])
  from public, anon, authenticated, service_role;
revoke all on function public.admin_list_announcements(integer) from public, anon, authenticated, service_role;
revoke all on function public.admin_set_profile_verification(uuid, boolean) from public, anon, authenticated, service_role;
revoke all on function public.admin_set_company_verification(uuid, boolean) from public, anon, authenticated, service_role;

grant execute on function public.admin_publish_announcement(text, text, text, text, text, uuid[], text[], uuid[], uuid[]) to authenticated;
grant execute on function public.admin_list_announcements(integer) to authenticated;
grant execute on function public.admin_set_profile_verification(uuid, boolean) to authenticated;
grant execute on function public.admin_set_company_verification(uuid, boolean) to authenticated;
