-- Local only. Not deployed.
-- Extends verification requests with company documents, a one-month term,
-- archival, and review history. Approval notices stay in the existing function.

begin;

do $extend$
begin
  if to_regclass('public.verification_requests') is null then
    raise notice 'verification requests are not installed';
    return;
  end if;

  execute $fn$
    create or replace function private.note_profile_verification_change()
    returns trigger
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    begin
      if old.is_verified is true and new.is_verified is not true then
        if coalesce(current_setting('alsoor.verification_reason', true), '') = 'expired' then
          return new;
        end if;
        update public.verification_requests
        set revoked_at = now()
        where user_id = new.id
          and status = 'approved'
          and archived_at is null
          and (
            identity_path is not null
            or selfie_path is not null
            or license_path is not null
          );
        insert into public.verification_request_events (
          request_id, actor_id, event_type, reason
        )
        select request.id, auth.uid(), 'revoked', 'verification_removed'
        from public.verification_requests request
        where request.user_id = new.id
          and request.status = 'approved'
          and request.archived_at is null
        order by request.decided_at desc nulls last
        limit 1;
      elsif old.is_verified is not true and new.is_verified is true then
        update public.verification_requests
        set revoked_at = null
        where user_id = new.id
          and status = 'approved'
          and revoked_at is not null
          and archived_at is null;
      end if;
      return new;
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function private.note_company_verification_change()
    returns trigger
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    begin
      if to_regclass('public.verification_request_events') is null then
        return new;
      end if;
      if old.is_verified is true and new.is_verified is not true
        and coalesce(current_setting('alsoor.verification_reason', true), '') is distinct from 'expired'
      then
        insert into public.verification_request_events (
          request_id, actor_id, event_type, reason
        )
        select request.id, auth.uid(), 'revoked', 'company_verification_removed'
        from public.verification_requests request
        where request.user_id = new.owner_id
          and request.status = 'approved'
          and request.archived_at is null
        order by request.decided_at desc nulls last
        limit 1;
      end if;
      return new;
    end
    $body$
  $fn$;

  execute 'drop trigger if exists companies_note_verification on public.companies';
  execute $sql$
    create trigger companies_note_verification
      after update of is_verified on public.companies
      for each row execute function private.note_company_verification_change()
  $sql$;
  execute $sql$
    revoke all on function private.note_company_verification_change()
      from public, anon, authenticated
  $sql$;

  execute $fn$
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
    as $body$
    declare
      v_meta jsonb;
      v_size numeric;
      v_type text;
    begin
      if p_path is null
        or p_path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/((identity|selfie)\.(jpg|jpeg|png|webp)|license\.(pdf|jpg|jpeg|png|webp))$'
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
        and (
          (p_kind in ('identity', 'selfie') and v_type in ('image/jpeg', 'image/png', 'image/webp'))
          or (p_kind = 'license' and v_type in ('image/jpeg', 'image/png', 'image/webp', 'application/pdf'))
        );
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function public.start_verification_request(p_consent boolean)
    returns uuid
    language plpgsql
    security definer
    set search_path = ''
    as $body$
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
        and archived_at is null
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
    $body$
  $fn$;

  execute $fn$
    create or replace function public.complete_verification_request(
      p_request_id uuid,
      p_identity_path text,
      p_selfie_path text
    )
    returns void
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    declare
      v_user uuid;
      v_request public.verification_requests;
    begin
      v_user := private.assert_verification_applicant();
      if (select account_type from public.profiles where id = v_user) = 'company' then
        raise exception 'company_license_required' using errcode = '23514';
      end if;
      select * into v_request
      from public.verification_requests
      where id = p_request_id
        and user_id = v_user
        and archived_at is null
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
    $body$
  $fn$;

  execute $fn$
    create or replace function public.complete_company_verification_request(
      p_request_id uuid,
      p_identity_path text,
      p_selfie_path text,
      p_license_path text,
      p_license_number text
    )
    returns void
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    declare
      v_user uuid;
      v_request public.verification_requests;
      v_number text := nullif(btrim(coalesce(p_license_number, '')), '');
    begin
      v_user := private.assert_verification_applicant();
      if (select account_type from public.profiles where id = v_user) is distinct from 'company' then
        raise exception 'company_license_required' using errcode = '23514';
      end if;
      if v_number is null then
        raise exception 'company_license_required' using errcode = '23514';
      end if;
      if not exists (
        select 1
        from public.company_licenses license
        join public.companies company on company.id = license.company_id
        where company.owner_id = v_user
          and lower(btrim(license.license_number)) = lower(v_number)
      ) then
        raise exception 'license_mismatch' using errcode = '23514';
      end if;
      select * into v_request
      from public.verification_requests
      where id = p_request_id
        and user_id = v_user
        and archived_at is null
      for update;
      if not found or v_request.status <> 'pending' or v_request.submitted_at is not null then
        raise exception 'verification_not_open' using errcode = '23514';
      end if;
      if not private.verification_file_ok(v_user, p_request_id, p_identity_path, 'identity')
        or not private.verification_file_ok(v_user, p_request_id, p_selfie_path, 'selfie')
        or not private.verification_file_ok(v_user, p_request_id, p_license_path, 'license')
      then
        raise exception 'verification_file_rejected' using errcode = '23514';
      end if;
      update public.verification_requests
      set identity_path = p_identity_path,
          selfie_path = p_selfie_path,
          license_path = p_license_path,
          license_number = v_number,
          submitted_at = now(),
          updated_at = now()
      where id = p_request_id;
      insert into public.verification_request_events (request_id, actor_id, event_type)
      values (p_request_id, v_user, 'submitted');
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function public.my_verification_request()
    returns jsonb
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    declare
      v_user uuid := auth.uid();
      v_row jsonb;
    begin
      if v_user is null then
        raise exception 'not_authenticated' using errcode = '42501';
      end if;
      perform public.expire_due_verifications();
      select jsonb_build_object(
        'id', request.id,
        'status', request.status,
        'submitted', request.submitted_at is not null,
        'reason', request.decision_reason,
        'identity_path', request.identity_path,
        'selfie_path', request.selfie_path,
        'license_number', request.license_number,
        'submitted_at', request.submitted_at,
        'expires_at', coalesce(request.expires_at, profile.verification_expires_at),
        'closure', (
          select event.event_type
          from public.verification_request_events event
          where event.request_id = request.id
            and event.event_type in ('expired', 'revoked')
          order by event.created_at desc
          limit 1
        )
      )
      into v_row
      from public.verification_requests request
      join public.profiles profile on profile.id = request.user_id
      where request.user_id = v_user
        and request.archived_at is null
      order by request.created_at desc
      limit 1;
      return v_row;
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function public.admin_review_verification_request(
      p_request_id uuid,
      p_decision text,
      p_reason text
    )
    returns void
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    declare
      v_admin uuid;
      v_request public.verification_requests;
      v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
      v_event text := p_decision;
      v_company boolean := false;
      v_term timestamptz;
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
        and archived_at is null
      for update;
      if not found
        or v_request.status <> 'pending'
        or v_request.submitted_at is null
      then
        raise exception 'verification_not_open' using errcode = '23514';
      end if;
      select account_type = 'company' into v_company
      from public.profiles
      where id = v_request.user_id;
      if p_decision = 'approved' and v_company then
        if v_request.license_path is null or v_request.license_number is null then
          raise exception 'company_license_required' using errcode = '23514';
        end if;
        if not exists (
          select 1
          from public.company_licenses license
          join public.companies company on company.id = license.company_id
          where company.owner_id = v_request.user_id
            and lower(btrim(license.license_number)) = lower(btrim(v_request.license_number))
        ) then
          raise exception 'license_mismatch' using errcode = '23514';
        end if;
      end if;
      if p_decision = 'approved'
        and (v_request.identity_path is null or v_request.selfie_path is null)
      then
        raise exception 'verification_incomplete' using errcode = '23514';
      end if;
      if p_decision = 'approved' and (
        exists (
          select 1 from public.profiles profile
          where profile.id = v_request.user_id and profile.is_verified
        )
        or exists (
          select 1 from public.verification_requests earlier
          where earlier.user_id = v_request.user_id
            and earlier.id <> v_request.id
            and earlier.status = 'approved'
        )
      ) then
        v_event := 'renewed';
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
      values (p_request_id, v_admin, v_event, v_reason);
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
        select verification_expires_at into v_term
        from public.profiles
        where id = v_request.user_id;
        update public.verification_requests
        set expires_at = v_term
        where id = p_request_id;
        update public.companies
        set is_verified = true,
            verified_at = coalesce(verified_at, now())
        where owner_id = v_request.user_id
          and status = 'approved'
          and is_verified is not true;
        update public.companies
        set verification_expires_at = v_term,
            verification_approved_at = now()
        where owner_id = v_request.user_id
          and status = 'approved'
          and is_verified;
      end if;
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function public.admin_archive_verification_request(p_request_id uuid)
    returns void
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    declare
      v_admin uuid;
      v_request public.verification_requests;
    begin
      v_admin := private.assert_admin();
      select * into v_request
      from public.verification_requests
      where id = p_request_id
      for update;
      if not found or v_request.archived_at is not null then
        raise exception 'verification_not_open' using errcode = '23514';
      end if;
      update public.verification_requests
      set archived_at = now(),
          archived_by = v_admin,
          updated_at = now()
      where id = p_request_id;
      insert into public.verification_request_events (
        request_id, actor_id, event_type, reason
      )
      values (p_request_id, v_admin, 'archived', v_request.status::text);
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function public.admin_verification_queue(
      p_query text,
      p_status text,
      p_limit integer,
      p_offset integer
    )
    returns jsonb
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    declare
      v_status text := coalesce(p_status, '');
      v_query text := nullif(btrim(coalesce(p_query, '')), '');
      v_like text;
      v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
      v_offset integer := greatest(coalesce(p_offset, 0), 0);
    begin
      perform private.assert_admin();
      perform public.expire_due_verifications();
      if v_status not in (
        '', 'pending', 'approved', 'rejected', 'resubmission_required', 'expired', 'revoked'
      ) then
        raise exception 'verification_filter_invalid' using errcode = '22023';
      end if;
      if v_query is not null then
        v_like := '%' || replace(replace(replace(v_query, '\', '\\'), '%', '\%'), '_', '\_') || '%';
      end if;
      return (
        with rows as (
          select
            request.id,
            request.user_id,
            request.status::text as status,
            request.submitted_at,
            request.decision_reason,
            request.identity_path,
            request.selfie_path,
            request.license_path,
            request.license_number,
            request.expires_at,
            profile.display_name,
            profile.account_type::text as account_type,
            account.email,
            to_jsonb(profile) ->> 'user_number' as user_number,
            case
              when request.archived_at is not null then 'archived'
              when request.status = 'approved'
                and profile.is_verified is not true
                and request.revoked_at is not null then 'revoked'
              when request.status = 'approved'
                and profile.is_verified is not true
                and (
                  (profile.verification_expires_at is not null and profile.verification_expires_at <= now())
                  or exists (
                    select 1 from public.verification_request_events event
                    where event.request_id = request.id and event.event_type = 'expired'
                  )
                ) then 'expired'
              else request.status::text
            end as display_status
          from public.verification_requests request
          join public.profiles profile on profile.id = request.user_id
          join auth.users account on account.id = request.user_id
          where request.submitted_at is not null
            and request.archived_at is null
        ),
        filtered as (
          select * from rows
          where (v_status = '' or display_status = v_status)
            and (
              v_like is null
              or display_name ilike v_like escape '\'
              or user_id::text ilike v_like escape '\'
              or coalesce(license_number, '') ilike v_like escape '\'
            )
        )
        select jsonb_build_object(
          'total', (select count(*) from filtered),
          'requests', coalesce((
            select jsonb_agg(item order by item->>'submitted_at' desc)
            from (
              select jsonb_build_object(
                'id', row.id,
                'user_id', row.user_id,
                'user_number', row.user_number,
                'name', row.display_name,
                'email', row.email,
                'account_type', row.account_type,
                'status', row.display_status,
                'submitted_at', row.submitted_at,
                'expires_at', row.expires_at,
                'reason', row.decision_reason,
                'identity_path', row.identity_path,
                'selfie_path', row.selfie_path,
                'license_path', row.license_path,
                'license_number', row.license_number,
                'events', coalesce((
                  select jsonb_agg(jsonb_build_object(
                    'event_type', event.event_type,
                    'reason', event.reason,
                    'created_at', event.created_at
                  ) order by event.created_at)
                  from public.verification_request_events event
                  where event.request_id = row.id
                ), '[]'::jsonb)
              ) as item
              from filtered row
              order by row.submitted_at desc
              limit v_limit offset v_offset
            ) page
          ), '[]'::jsonb)
        )
      );
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function public.admin_review_history(
      p_query text,
      p_kind text,
      p_account_type text,
      p_limit integer,
      p_offset integer
    )
    returns jsonb
    language plpgsql
    stable
    security definer
    set search_path = ''
    as $body$
    declare
      v_kind text := coalesce(p_kind, '');
      v_type text := coalesce(p_account_type, '');
      v_query text := nullif(btrim(coalesce(p_query, '')), '');
      v_like text;
      v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 50);
      v_offset integer := greatest(coalesce(p_offset, 0), 0);
    begin
      perform private.assert_admin();
      if v_kind not in (
        '', 'submitted', 'approved', 'rejected', 'resubmission_required',
        'renewed', 'revoked', 'expired', 'archived', 'documents_purged'
      ) or v_type not in ('', 'personal', 'company') then
        raise exception 'verification_filter_invalid' using errcode = '22023';
      end if;
      if v_query is not null then
        v_like := '%' || replace(replace(replace(v_query, '\', '\\'), '%', '\%'), '_', '\_') || '%';
      end if;
      return (
        with rows as (
          select
            event.id,
            event.request_id,
            event.event_type,
            event.created_at,
            event.actor_id,
            request.user_id,
            request.submitted_at,
            profile.display_name,
            profile.account_type::text as account_type,
            to_jsonb(profile) ->> 'user_number' as user_number,
            actor.display_name as actor_name
          from public.verification_request_events event
          join public.verification_requests request on request.id = event.request_id
          join public.profiles profile on profile.id = request.user_id
          left join public.profiles actor on actor.id = event.actor_id
          where (v_kind = '' or event.event_type = v_kind)
            and (v_type = '' or profile.account_type::text = v_type)
            and (
              v_like is null
              or profile.display_name ilike v_like escape '\'
              or request.user_id::text ilike v_like escape '\'
              or request.id::text ilike v_like escape '\'
              or coalesce(actor.display_name, '') ilike v_like escape '\'
            )
        )
        select jsonb_build_object(
          'total', (select count(*) from rows),
          'entries', coalesce((
            select jsonb_agg(item order by item->>'decided_at' desc)
            from (
              select jsonb_build_object(
                'id', row.id,
                'request_id', row.request_id,
                'user_id', row.user_id,
                'user_number', row.user_number,
                'name', row.display_name,
                'account_type', row.account_type,
                'submitted_at', row.submitted_at,
                'decision', row.event_type,
                'actor_id', row.actor_id,
                'actor_name', row.actor_name,
                'decided_at', row.created_at
              ) as item
              from rows row
              order by row.created_at desc
              limit v_limit offset v_offset
            ) page
          ), '[]'::jsonb)
        )
      );
    end
    $body$
  $fn$;

  execute $fn$
    create or replace function private.enqueue_verification_cleanup(
      p_request uuid,
      p_user uuid,
      p_path text,
      p_kind text
    )
    returns void
    language plpgsql
    security definer
    set search_path = ''
    as $body$
    begin
      if p_path is null then
        return;
      end if;
      if p_path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/((identity|selfie)\.(jpg|jpeg|png|webp)|license\.(pdf|jpg|jpeg|png|webp))$'
        or split_part(p_path, '/', 1) is distinct from p_user::text
        or split_part(p_path, '/', 2) is distinct from p_request::text
        or split_part(split_part(p_path, '/', 3), '.', 1) is distinct from p_kind
        or exists (
          select 1
          from public.verification_requests other
          where other.id <> p_request
            and (
              other.identity_path = p_path
              or other.selfie_path = p_path
              or other.license_path = p_path
            )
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
    $body$
  $fn$;

  execute $fn$
    create or replace function public.purge_verification_documents()
    returns integer
    language plpgsql
    security definer
    set search_path = ''
    as $body$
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
        where request.archived_at is null
          and (
            request.identity_path is not null
            or request.selfie_path is not null
            or request.license_path is not null
          )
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
          if v_request.license_path is not null then
            perform private.enqueue_verification_cleanup(
              v_request.id, v_request.user_id, v_request.license_path, 'license'
            );
          end if;
          update public.verification_requests
          set identity_path = null,
              selfie_path = null,
              license_path = null,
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
    $body$
  $fn$;

  execute $sql$
    revoke all on function private.verification_file_ok(uuid, uuid, text, text)
      from public, anon, authenticated
  $sql$;
  execute $sql$
    revoke all on function private.enqueue_verification_cleanup(uuid, uuid, text, text)
      from public, anon, authenticated
  $sql$;
  execute $sql$
    revoke all on function public.complete_company_verification_request(uuid, text, text, text, text)
      from public, anon, authenticated
  $sql$;
  execute $sql$
    revoke all on function public.admin_archive_verification_request(uuid)
      from public, anon, authenticated
  $sql$;
  execute $sql$
    revoke all on function public.admin_verification_queue(text, text, integer, integer)
      from public, anon, authenticated
  $sql$;
  execute $sql$
    revoke all on function public.admin_review_history(text, text, text, integer, integer)
      from public, anon, authenticated
  $sql$;
  execute $sql$
    grant execute on function public.complete_company_verification_request(uuid, text, text, text, text)
      to authenticated
  $sql$;
  execute $sql$
    grant execute on function public.admin_archive_verification_request(uuid) to authenticated
  $sql$;
  execute $sql$
    grant execute on function public.admin_verification_queue(text, text, integer, integer)
      to authenticated
  $sql$;
  execute $sql$
    grant execute on function public.admin_review_history(text, text, text, integer, integer)
      to authenticated
  $sql$;

  if to_regclass('storage.objects') is not null then
    execute $sql$
      update storage.buckets
      set allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
      where id = 'verification-documents'
    $sql$;
    execute 'drop policy if exists "verification documents read" on storage.objects';
    execute 'drop policy if exists "verification documents insert" on storage.objects';
    execute 'drop policy if exists "verification documents update" on storage.objects';
    execute 'drop policy if exists "verification documents delete" on storage.objects';
    execute $sql$
      create policy "verification documents read" on storage.objects
        for select to authenticated
        using (
          bucket_id = 'verification-documents'
          and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/((identity|selfie)\.(jpg|jpeg|png|webp)|license\.(pdf|jpg|jpeg|png|webp))$'
          and name !~ '\.\.'
          and (
            split_part(name, '/', 1) = (select auth.uid())::text
            or (select private.is_admin())
          )
        )
    $sql$;
    execute $sql$
      create policy "verification documents insert" on storage.objects
        for insert to authenticated
        with check (
          bucket_id = 'verification-documents'
          and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/((identity|selfie)\.(jpg|jpeg|png|webp)|license\.(pdf|jpg|jpeg|png|webp))$'
          and name !~ '\.\.'
          and private.verification_object_owned(
            private.try_uuid(split_part(name, '/', 2)),
            name
          )
        )
    $sql$;
    execute $sql$
      create policy "verification documents update" on storage.objects
        for update to authenticated
        using (
          bucket_id = 'verification-documents'
          and private.verification_object_owned(
            private.try_uuid(split_part(name, '/', 2)),
            name
          )
        )
        with check (
          bucket_id = 'verification-documents'
          and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/((identity|selfie)\.(jpg|jpeg|png|webp)|license\.(pdf|jpg|jpeg|png|webp))$'
          and private.verification_object_owned(
            private.try_uuid(split_part(name, '/', 2)),
            name
          )
        )
    $sql$;
    execute $sql$
      create policy "verification documents delete" on storage.objects
        for delete to authenticated
        using (
          bucket_id = 'verification-documents'
          and (
            (select private.is_admin())
            or private.verification_object_owned(
              private.try_uuid(split_part(name, '/', 2)),
              name
            )
          )
        )
    $sql$;
  end if;
end
$extend$;

do $cron$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron is not available; schedule public.expire_due_verifications() externally.';
    return;
  end if;
  execute 'create extension if not exists pg_cron';
  if exists (
    select 1 from cron.job where jobname = 'alsoor-expire-verifications'
  ) then
    return;
  end if;
  perform cron.schedule(
    'alsoor-expire-verifications',
    '* * * * *',
    'select public.expire_due_verifications()'
  );
exception
  when undefined_table or undefined_function then
    raise notice 'verification expiry was not scheduled.';
end
$cron$;

commit;
