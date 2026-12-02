-- forsale · 1600 · Function privileges, Realtime and final checks
--
-- PostgreSQL grants EXECUTE on new functions to PUBLIC and Supabase adds
-- anon/authenticated by default. This migration revokes everything and then
-- grants an explicit allow-list:
--   * public RPCs the app calls (authenticated; a few also anon),
--   * private helpers referenced by RLS policies, storage policies, generated
--     columns and SECURITY INVOKER RPCs (they only return booleans or
--     normalized text and are not reachable through the API),
--   * service-only RPCs to service_role.

revoke execute on all functions in schema public from public, anon, authenticated;
revoke execute on all functions in schema private from public, anon, authenticated;

-- Future functions created by the migration owner are not executable by
-- default either; every new function must be granted explicitly.
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
alter default privileges in schema private revoke execute on functions from public, anon, authenticated;

-- Helpers used inside policies / generated columns / invoker RPCs.
grant execute on function
  private.normalize_search_text(text),
  private.try_uuid(text),
  private.path_segment(text, integer),
  private.listing_search_query(text),
  private.is_admin(),
  private.is_company_member(uuid),
  private.has_company_permission(uuid, public.company_permission),
  private.can_manage_listing(uuid, public.company_permission),
  private.can_write_listing_media(text),
  private.can_read_conversation(uuid),
  private.can_send_in_conversation(uuid),
  private.message_visible(uuid, timestamptz),
  private.storage_object_deleted(text, text),
  private.can_view_job_applications(uuid),
  private.can_view_application(uuid),
  private.employer_can_view_applicant(uuid),
  private.employer_can_read_cv(text),
  private.is_ticket_owner(uuid),
  private.can_write_support_attachment(text)
to anon, authenticated;

-- Public, read-only RPCs (also for signed-out visitors).
grant execute on function
  public.search_listings(text, uuid, uuid, uuid, uuid, numeric, numeric, public.listing_condition, jsonb, jsonb,
                         uuid, uuid, text, text, uuid, integer),
  public.similar_listings(uuid, integer),
  public.record_listing_view(uuid, text),
  public.record_listing_share(uuid, text),
  public.get_banners(public.banner_placement, uuid, uuid, text),
  public.record_banner_event(uuid, text)
to anon, authenticated;

-- Signed-in user RPCs.
grant execute on function
  public.update_presence(boolean),
  public.request_account_deletion(text),
  public.cancel_account_deletion(),
  public.register_push_token(text, public.push_platform, text, text),
  public.mark_all_notifications_read(),
  public.invite_company_member(uuid, uuid, public.company_member_role, public.company_permission[]),
  public.respond_company_invitation(uuid, boolean),
  public.update_company_member(uuid, public.company_member_role, public.company_permission[]),
  public.remove_company_member(uuid),
  public.request_company_ownership_transfer(uuid, uuid, text),
  public.respond_company_ownership_transfer(uuid, boolean),
  public.cancel_company_ownership_transfer(uuid),
  public.publish_listing(uuid),
  public.renew_listing(uuid),
  public.renew_company_listings(uuid, uuid[]),
  public.set_listing_status(uuid, public.listing_status),
  public.remove_listing(uuid),
  public.get_listing_contact(uuid),
  public.start_conversation(uuid),
  public.mark_conversation_read(uuid),
  public.mark_conversation_delivered(uuid),
  public.get_conversation_receipts(uuid),
  public.delete_message_for_everyone(uuid),
  public.delete_conversation_for_me(uuid),
  public.set_conversation_mute(uuid, timestamptz),
  public.list_my_conversations(timestamptz, integer),
  public.search_messages(text, uuid, integer),
  public.get_user_presence(uuid[]),
  public.withdraw_job_application(uuid),
  public.update_job_application_status(uuid, public.application_status, text),
  public.withdraw_appeal(uuid),
  public.close_support_ticket(uuid),
  public.rate_support_ticket(uuid, smallint, text)
to authenticated;

-- Administrator RPCs: callable by signed-in users, but every one starts with
-- private.assert_admin(), which fails for everyone except the administrator.
grant execute on function
  public.admin_set_user_status(uuid, public.user_status, text, timestamptz, uuid),
  public.admin_reject_deletion_request(uuid, text),
  public.admin_review_company_license(uuid, boolean, text),
  public.admin_review_company_document(uuid, boolean, text),
  public.admin_review_company(uuid, text, text, uuid),
  public.admin_set_company_verification(uuid, boolean),
  public.admin_review_company_ownership_transfer(uuid, boolean, text),
  public.admin_moderate_listing(uuid, text, text, uuid),
  public.admin_review_fraud_flag(uuid, boolean, text),
  public.admin_moderate_review(uuid, public.review_status, text, uuid),
  public.admin_update_report(uuid, public.report_status, text),
  public.admin_review_appeal(uuid, boolean, text),
  public.admin_update_support_ticket(uuid, public.ticket_status, public.ticket_priority),
  public.admin_dashboard_stats(),
  public.admin_banner_performance(date, date)
to authenticated;

-- Trusted backends (Edge Functions with the service_role key, never shipped
-- to clients).
grant execute on all functions in schema public to service_role;
grant execute on all functions in schema private to service_role;
grant all on all tables in schema public to service_role;

-- ---------------------------------------------------------------------------
-- Realtime: postgres_changes honours RLS for these tables.
-- ---------------------------------------------------------------------------

do $$
declare
  v_table text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping Realtime setup.';
    return;
  end if;
  foreach v_table in array array['messages', 'conversations', 'conversation_participants', 'notifications'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = v_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end
$$;

-- ---------------------------------------------------------------------------
-- Fail the migration if any invariant of the security model is violated.
-- ---------------------------------------------------------------------------

do $$
declare
  v_bad text;
begin
  select string_agg(c.relname, ', ') into v_bad
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity;
  if v_bad is not null then
    raise exception 'RLS is disabled on public tables: %', v_bad;
  end if;

  select string_agg(p.oid::regprocedure::text, ', ') into v_bad
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname in ('public', 'private') and p.prosecdef
    and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) cfg where cfg like 'search_path=%');
  if v_bad is not null then
    raise exception 'SECURITY DEFINER functions without a fixed search_path: %', v_bad;
  end if;

  select string_agg(c.relname, ', ') into v_bad
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'private' and c.relkind = 'r'
    and (has_table_privilege('anon', c.oid, 'select') or has_table_privilege('authenticated', c.oid, 'select'));
  if v_bad is not null then
    raise exception 'Private tables readable by client roles: %', v_bad;
  end if;
end
$$;
