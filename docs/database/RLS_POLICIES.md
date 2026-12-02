# Row Level Security and privileges

## Layers (all must allow an operation)

1. **Table / column GRANTs.** Every migration runs
   `revoke all ... from anon, authenticated` and grants only what the app
   needs, often per column (e.g. `update (title, description, price_kwd, …)`
   on `listings`). Columns that are not granted cannot be written at all.
2. **RLS policies.** Enabled on all 53 public tables (the last migration
   aborts otherwise); 103 table policies + 23 storage policies. No table relies
   on "no policy = deny" except intentionally admin-only reads.
3. **Guard triggers.** Invoker triggers (`*_client_guard`, `*_guard`) force
   ownership/default columns for client roles (e.g. `owner_id := auth.uid()`,
   `status := 'draft'`); `private.protect_columns()` rejects changes to
   privileged columns even if a grant is widened by mistake.
4. **Validation triggers** (SECURITY DEFINER) enforce business invariants for
   every caller, including trusted code: quota, duplicates, attribute types,
   media limits, review eligibility, storage-object existence, rate limits.
5. **RPCs** (SECURITY DEFINER, `search_path = ''`) perform every privileged
   state change after explicit authorization checks.

Policy helpers that need to read other tables are SECURITY DEFINER functions
in `private` (avoids recursive RLS); they only return booleans and are
granted to `anon`/`authenticated` because policies execute as the caller.
`auth.uid()` and helper calls without row arguments are wrapped in
`(select …)` so they are evaluated once per statement.

Important pattern: inside a SECURITY DEFINER function `current_user` is the
owner, so caller-specific defaults live in separate invoker triggers. A test
asserts that no definer function references `current_user`.

## Access matrix

`R` read, `I` insert, `U` update, `D` delete. "Admin" means the signed-in
administrator. Writes marked RPC are only possible through functions.

| Table | anon | authenticated user | admin |
| --- | --- | --- | --- |
| countries, cities, districts, categories, category_attributes | R (active) | R (active) | R all, I/U/D |
| profiles | R (not banned) | R (not banned + self); U own non-privileged columns | R all; status via RPC |
| user_contact_settings | – | R/U own | R |
| user_privacy_settings | – | R/U own | – |
| user_presence | – | R own (others via `get_user_presence`) | – |
| account_deletion_requests | – | R own; I/cancel via RPC | R; reject via RPC |
| user_sanctions | – | R own | R; via RPC |
| notifications | – | R/D own; U `read_at` only | – |
| notification_preferences | – | R/I/U/D own | – |
| push_tokens | – | R/D own; register via RPC | – |
| notification_campaigns | – | – | R/I/U/D (status `sending/sent` server-only) |
| notification_deliveries | – | – | R |
| companies | R approved | R approved + own/member; I (forced pending, owner = caller); U profile with `manage_company` | R all; status/badge via RPC |
| company_documents, company_licenses | – | R/I with `manage_company`; license U while pending | R; decisions via RPC |
| company_members | – | R own rows and own companies' roster; writes via RPC | R |
| company_activity_logs | – | R with `view_activity` (append-only, trigger-written) | R |
| company_ownership_transfers | – | R as sender/recipient; actions via RPC | R; approve via RPC |
| listings | R live (active/reserved & unexpired) and recently sold | + R own / company drafts; I drafts; U content columns (not suspended/removed); D drafts | R all; moderation via RPC |
| listing_media | R of visible listings | I/U(position)/D for listing managers | R |
| listing_stats, listing_price_changes | R of visible listings | same | R |
| listing_daily_stats | – | R with `view_analytics` (or owner) | R |
| listing_fraud_flags | – | – | R; review via RPC |
| conversations | – | R as buyer, individual seller, or company staff with `view_chats`; create via RPC | R **only if reported** |
| conversation_participants | – | R own state; changes via RPC | – |
| messages | – | R visible messages (respects per-user clear); I as participant/`reply_chats` | R only in reported conversations |
| message_attachments | – | R with the message; I by sender ≤ 10 min | R only in reported conversations |
| user_blocks | – | R/I/D own (blocked users cannot see who blocked them) | – |
| favorites, saved_searches | – | R/I/D own (saved searches also U) | – |
| follows | – | R as follower/followed (company: `view_analytics`); I/D own | R |
| reviews | R published | + R own; I with qualifying contact; U content while visible; D own | R all; moderate via RPC |
| job_postings | R of visible listings | I/U with `manage_jobs` (owner for individuals) | – |
| applicant_profiles | – | R/I/U/D own; employers R only for applicants to their jobs | R |
| applicant_cvs | – | R/I/U/D own; employers R via application | R |
| job_applications | – | R as applicant or employer (`view_applications`); I as applicant; status via RPC | R |
| job_application_events | – | R as application party | R |
| reports | – | R/I own | R; update via RPC |
| moderation_cases | – | – | R/U |
| moderation_actions | – | – | R (append-only) |
| appeals | – | R/I own (target must belong to the user) | R; review via RPC |
| support_tickets | – | R/I own; close/rate via RPC | R; update via RPC |
| support_messages, support_attachments | – | R/I on own tickets (`is_staff` forced false) | R/I (`is_staff` true) |
| banners | R live | R live | R all, I/U/D |
| banner_daily_stats | – | – | R |
| platform_daily_stats, admin_audit_logs | – | – | R (audit log append-only) |

`private.*` tables (`admin_users`, `rate_limit_counters`, `event_outbox`,
`listing_view_dedupe`, `storage_cleanup_queue`) have no grants for any client
role; even `service_role` reaches them only through RPCs.

## Privileged columns and how they change

| Column(s) | Changed only by |
| --- | --- |
| `profiles.status`, `suspended_until` | `admin_set_user_status`, `admin_review_appeal` |
| `profiles.is_verified` | trusted backend (no client path) |
| ratings / follower counts | review and follow triggers |
| `companies.status`, `is_verified`, `approved_at`, `license_expires_at` | `admin_review_company`, `admin_set_company_verification`, `admin_review_company_license` |
| `companies.owner_id` | `admin_review_company_ownership_transfer` |
| `company_members.*` | membership RPCs, company insert trigger, transfer approval |
| `listings.status`, `expires_at`, `published_at`, `ranked_at`, renewals | `publish_listing`, `renew_listing`, `renew_company_listings`, `set_listing_status`, `remove_listing`, `private.expire_listings`, admin RPCs |
| `listings.fraud_*`, `moderation_reason` | fraud triggers, admin RPCs |
| `reviews.status` | `admin_moderate_review`, `admin_review_appeal` |
| `support_messages.is_staff` | derived from `private.is_admin()` |
| notification content | `private.notify()` (server only) |

## Administrator

* Identity: `private.admin_users` — at most one row (singleton constraint);
  exactly one is inserted at deployment.
* Sign-in: standard Supabase Auth email + password. MFA is not required.
* Check: `private.is_admin()` is true only when the caller's `auth.uid()`
  (from a JWT whose signature Supabase verifies) equals that row **and** the
  live `auth.users` record is email-confirmed, non-anonymous, not banned and
  not deleted. It runs on every policy/RPC evaluation, so banning or removing
  the account in Auth revokes admin rights immediately. JWT custom claims,
  `app_metadata` and `user_metadata` are never read (tested with forged
  claims).
* No RPC, trigger or policy writes `admin_users`; a test scans function
  bodies to prove it. Assignment is a manual SQL statement run by the project
  owner (see DEPLOYMENT.md).
* Admin access to private chats is limited to conversations that have been
  reported.
