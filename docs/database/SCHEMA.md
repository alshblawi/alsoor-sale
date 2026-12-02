# Schema reference

53 tables in `public`, 5 in `private`, 42 enums, 170 indexes. All primary keys
are UUIDs (`gen_random_uuid()`); mutable tables carry `created_at` /
`updated_at` maintained by `private.set_updated_at()`. Prices are stored as
`numeric(12,3)` KWD.

Columns marked **(server)** cannot be written by clients.

## 1. Foundation (`0100`)

| Object | Purpose |
| --- | --- |
| `private.admin_users` | The single administrator (`singleton` unique column limits it to one row). No API writes it. |
| `public.admin_audit_logs` | Append-only log of admin actions (UPDATE/DELETE blocked by trigger for every role). |
| `private.rate_limit_counters` | Fixed-window counters used by `private.enforce_rate_limit(action, max, window)`. |
| `private.normalize_search_text()` | Arabic/Latin normalization (diacritics, alef/yaa/taa-marbuta variants, Arabic-Indic digits, punctuation). |
| `private.protect_columns()` | Trigger that rejects client changes to the listed columns. |
| `private.is_admin()` / `assert_admin()` | Server-side admin check: `auth.uid()` is the admin row and the `auth.users` account is email-confirmed, non-anonymous, not banned and not deleted. |

## 2. Locations and categories (`0200`)

* `countries` (KW, SA, AE, QA, BH, OM; `local_currency_code` is informational — all listing prices are KWD), `cities` (39 seeded), `districts` (none seeded).
* `categories`: 14 seeded with stable slugs matching the Flutter app (`vehicles`, `real-estate`, `electronics`, `contracting`, `services`, `camping`, `sports`, `animals`, `fashion-family`, `gifts`, `furniture`, `jobs`, `education`, `miscellaneous`), `name_en` / `name_ar`, optional `parent_id` for subcategories.
* `category_attributes`: typed attribute definitions per category (`text`, `integer`, `number`, `boolean`, `select`, `multi_select`, `date`) with bilingual labels/options, ranges, `is_required`, `is_filterable`. Seeded for vehicles, real estate, electronics, animals, fashion and furniture.
* `private.validate_listing_attributes()` rejects unknown keys and wrong types always, and missing required attributes on publish.

## 3. Profiles and accounts (`0300`)

| Table | Notes |
| --- | --- |
| `profiles` | 1:1 with `auth.users` (created by trigger `on_auth_user_created`). Public fields: display name, username, bio, avatar, `account_type` (personal/company), country/city, language. **(server)** `status` (active/suspended/banned), `suspended_until`, `is_verified`, `rating_avg`, `rating_count`, `follower_count`. |
| `user_contact_settings` | Owner-only: phone, WhatsApp, `show_phone`, `allow_chat`, `allow_calls`, `allow_whatsapp`. Exposed to buyers only via `get_listing_contact()`. |
| `user_privacy_settings` | `show_online_status`, `show_last_seen`, `send_read_receipts`. |
| `user_presence` | Persisted last-seen; read via `get_user_presence()` (privacy + reciprocity applied). |
| `account_deletion_requests` | 14-day grace period; one open request per user; kept after deletion (no FK). |
| `user_sanctions` | User-visible warnings/suspensions/bans; created by `admin_set_user_status()`. |

## 4. Notifications core (`0400`) and campaigns (`1100`)

* `notifications`: inbox rows with bilingual title/body, `data`, entity reference, `dedupe_key` (unique per user), `push_status` (pending/sent/failed/skipped), `read_at`. Created only by `private.notify()`, which applies `notification_preferences`.
* `notification_preferences`: per type `in_app_enabled`, `push_enabled`, `email_enabled`.
* `push_tokens`: one row per device token; `register_push_token()` re-assigns a token to the latest user.
* `notification_campaigns`: admin-scheduled campaigns targeted by countries, category interest (favorites / saved searches / own listings), account types and languages; dispatched in batches by `private.dispatch_due_campaigns()` (resumable cursor). `deep_link` must use `https://`, `forsale://` or `foursale://` (the app's URL scheme is not registered yet).
* `notification_deliveries`: push/email delivery log written by the push Edge Function.
* `private.event_outbox`: domain events (`listing.published`, `listing.price_dropped`) processed by `private.process_event_outbox()`.

## 5. Companies (`0500`)

| Table | Notes |
| --- | --- |
| `companies` | Slug, bilingual name, logo, country/city, contact. **(server)** `status` (pending/approved/rejected/suspended), `status_reason`, `is_verified` (badge), `approved_at`, `license_expires_at`, `owner_id`, ratings, followers. |
| `company_licenses` | Commercial license number, authority, issue/expiry date, linked document; admin decision. `license_expires_at` on the company is derived from the latest approved license. |
| `company_documents` | Files in the private `company-documents` bucket (commercial license, authorization letter, owner identity); admin decision. |
| `company_members` | Unlimited members per company, many companies per user. `role` (owner/manager/employee), `permissions company_permission[]`, `status` (invited/active/declined/removed). Exactly one active owner (partial unique index). Writes only through RPCs. |
| `company_activity_logs` | Append-only employee activity (listing created/updated/status, member changes, documents, transfers). |
| `company_ownership_transfers` | `pending_recipient → pending_admin → approved/rejected` (+ declined/cancelled/expired). One open transfer per company. |

Permissions: `manage_company`, `manage_members`, `create_listings`,
`edit_listings`, `delete_listings`, `renew_listings`, `view_chats`,
`reply_chats`, `manage_jobs`, `view_applications`, `view_analytics`,
`view_activity`. Owners hold all. Only the owner may grant `manage_company` /
`manage_members`; nobody can edit their own membership.

`private.company_can_publish(company)` = approved **and** license unexpired;
it gates new company listings, publishing and renewals.

## 6. Listings (`0600`)

`listings` key columns: `owner_id`, `company_id` (null for individual ads),
`category_id`, `country_id`, `city_id`, `district_id`, `title`,
`description`, `price_kwd`, `is_negotiable`, `condition`, `attributes jsonb`,
`latitude`/`longitude` (rounded to 3 decimals ≈ 110 m).
**(server)** `status`, `published_at`, `ranked_at` (feed order; refreshed on
renewal), `expires_at`, `last_renewed_at`, `renewal_count`, `status_changed_at`,
`sold_at`, `removed_at`, `edited_at`, `fraud_status`, `fraud_score`,
`moderation_reason`. Generated: `content_fingerprint`, `title_normalized`,
`search_vector`.

Statuses: `draft → active ⇄ reserved → sold`; `active/reserved → expired`
(job); `expired → active` (renew); any → `removed` (owner soft delete);
`suspended` (admin/fraud only).

Rules enforced in the database:

* Individuals: max **3** live (active/reserved, unexpired) listings, checked
  under `pg_advisory_xact_lock` per user (concurrency-tested).
* Companies: unlimited while `company_can_publish`.
* Publish/renew set `expires_at = now() + 7 days`; renewal allowed within 48 h
  of expiry or after expiry; bulk renewal `renew_company_listings()` (≤ 500).
* Edits never change `expires_at`; category/country/seller locked after draft.
* Duplicate prevention: unique `(owner_id, content_fingerprint)` across
  draft/active/reserved/expired + friendly pre-check; cross-account duplicates
  raise a fraud flag.
* Media: new listing images stop at 5, and one video. A new or replaced video
  must be 30 seconds or shorter. Rows already stored may keep positions 0–9
  and their existing duration. The parent row is locked during insert, and
  the storage object must exist.
* Fraud: `listing_fraud_flags` (admin-only) from heuristics (external links,
  cross-account duplicates, creation bursts) and reports; score ≥ 100
  auto-suspends pending review.
* Stats: `listing_stats` (views, contacts, favorites, shares) and
  `listing_daily_stats`; unique per viewer per day via
  `private.listing_view_dedupe`.
* `listing_price_changes`: price history; drops emit outbox events.

Search: `search_listings()` (SECURITY INVOKER, RLS applies) combines a
normalized `simple` prefix query with `arabic` and `english` stemmed queries
over a weighted `tsvector` (title A, description C/D); filters for category
(incl. subcategories), location, price, condition, attribute containment and
numeric attribute ranges; keyset pagination (`ranked_at,id` or
`price_kwd,id`), max 50 per page; relevance sort offset ≤ 200.
`similar_listings()` ranks the 300 newest same-category/country listings by
trigram similarity then price proximity.

## 7. Chat (`0700`)

* `conversations`: one per (listing, buyer); `seller_id`, `company_id`,
  `last_message_at`.
* `conversation_participants`: per-user `last_delivered_at`, `last_read_at`
  (receipt watermarks), `muted_until`, `cleared_at` (delete for me).
* `messages`: `kind` text/image/video/document/voice/system, `body`,
  `reply_to_id`, `client_message_id` (idempotency), `deleted_at`,
  `search_vector`.
* `message_attachments`: files in `chat-attachments`, indexed by
  `(conversation_id, kind, created_at)` for the shared-media view.
* `user_blocks`: blocks prevent new conversations, contact reveal and messages
  in both directions.

## 8. Social (`0800`)

`favorites`, `follows` (user or company), `saved_searches` (validated filter
keys, ≤ 20 per user, `notify_new_listings`), `reviews` (1–5, title/body;
requires a conversation where both sides sent a message; one per reviewer and
target; no self/own-company reviews; status pending/published/hidden/rejected;
aggregates maintained on profiles/companies).

## 9. Jobs (`0900`)

`job_postings` (1:1 with a `jobs` category listing: employment/workplace
type, salary range KWD, deadline), `applicant_profiles`, `applicant_cvs`
(private `cv-files` bucket), `job_applications` (unique per posting and
applicant; status submitted → … → hired/rejected/withdrawn) and append-only
`job_application_events`.

## 10. Moderation and support (`1000`)

`reports` (listing, user, company, conversation, message, review; grouped into
`moderation_cases`), `moderation_actions` (append-only, admin-only),
`appeals` (sanction, listing, review or company), `support_tickets`
(status open/in_progress/pending_user/resolved/closed, priority, satisfaction
rating), `support_messages` (`is_staff` derived server-side),
`support_attachments`.

## 11. Banners (`1200`)

`banners` (bilingual image paths, link type/value, placement, country /
category / language targeting, `starts_at`/`ends_at`, `priority`, `sort_order`,
`rotation_weight`, `rotation_interval_seconds`), `banner_daily_stats`
(impressions, clicks); `admin_banner_performance()` returns CTR.

## 12. Administration (`1300`)

`platform_daily_stats` (daily rollup) and the admin RPCs listed below.

## Functions callable by the app

| Audience | RPCs |
| --- | --- |
| anon + authenticated | `search_listings`, `similar_listings`, `record_listing_view`, `record_listing_share`, `get_banners`, `record_banner_event` |
| authenticated | `update_presence`, `request_account_deletion`, `cancel_account_deletion`, `register_push_token`, `mark_all_notifications_read`, `invite_company_member`, `respond_company_invitation`, `update_company_member`, `remove_company_member`, `request_company_ownership_transfer`, `respond_company_ownership_transfer`, `cancel_company_ownership_transfer`, `publish_listing`, `renew_listing`, `renew_company_listings`, `set_listing_status`, `remove_listing`, `get_listing_contact`, `start_conversation`, `mark_conversation_read`, `mark_conversation_delivered`, `get_conversation_receipts`, `delete_message_for_everyone`, `delete_conversation_for_me`, `set_conversation_mute`, `list_my_conversations`, `search_messages`, `get_user_presence`, `withdraw_job_application`, `update_job_application_status`, `withdraw_appeal`, `close_support_ticket`, `rate_support_ticket` |
| administrator | `admin_set_user_status`, `admin_reject_deletion_request`, `admin_review_company_license`, `admin_review_company_document`, `admin_review_company`, `admin_set_company_verification`, `admin_review_company_ownership_transfer`, `admin_moderate_listing`, `admin_review_fraud_flag`, `admin_moderate_review`, `admin_update_report`, `admin_review_appeal`, `admin_update_support_ticket`, `admin_dashboard_stats`, `admin_banner_performance` |
| service_role only | `service_claim_storage_cleanup`, `service_complete_storage_cleanup` |

Plain table reads/writes (e.g. creating a draft listing, sending a message,
favoriting, filing a report) go through PostgREST and are governed by RLS,
column grants and validation triggers.

## Error contract

Business errors raise a stable snake_case message (e.g.
`active_listing_limit_reached`, `duplicate_listing`, `company_cannot_publish`,
`review_requires_prior_contact`) with SQLSTATE `23514`/`23505` (400/409),
permission errors `42501` (403), missing rows `PT404` (404) and rate limits
`PT429` (429). Details are in the `detail` field.
