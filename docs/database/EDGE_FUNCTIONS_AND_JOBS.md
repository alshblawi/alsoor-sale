# Scheduled jobs and Edge Function requirements

## pg_cron jobs (created by `20261101001500_scheduled_jobs.sql`)

The migration enables `pg_cron` and schedules these jobs when the extension is
available (it is on hosted Supabase; it was **not** available in local
validation, so the schedule block itself is untested). All functions are
batched, idempotent and safe to overlap (`FOR UPDATE SKIP LOCKED`,
notification dedupe keys).

| Job name | Schedule (UTC) | Function | Effect |
| --- | --- | --- | --- |
| `foursale-expire-listings` | every 5 min | `private.expire_listings(1000)` | live listings past `expires_at` → `expired`; seller notified |
| `foursale-expiring-reminders` | hourly at :17 | `private.notify_expiring_listings()` | 24 h reminder to renew (once per expiry) |
| `foursale-event-outbox` | every minute | `private.process_event_outbox(200)` | price-drop, followed-seller and saved-search alerts |
| `foursale-campaigns` | every minute | `private.dispatch_due_campaigns(5000)` | scheduled campaign fan-out in batches |
| `foursale-company-licenses` | daily 05:00 | `private.notify_company_license_expiry()` | warn owners 30 days before/after license expiry |
| `foursale-ownership-transfers` | hourly at :23 | `private.expire_ownership_transfers()` | unanswered transfer requests expire after 7 days |
| `foursale-housekeeping` | daily 03:00 | `private.housekeeping()` | prune rate-limit windows, view dedupe, processed outbox/cleanup rows |
| `foursale-daily-stats` | daily 00:15 | `private.rollup_platform_daily_stats()` | yesterday's dashboard rollup |

Listings past `expires_at` are hidden by RLS immediately, so the expiry job
only has to keep `status` and notifications in sync.

Verify after deployment:

```sql
select jobname, schedule, command, active from cron.job where jobname like 'foursale-%';
select * from cron.job_run_details order by start_time desc limit 20;
```

## Edge Functions to build (service role, server-side only)

None of these exist yet. Each must read `SUPABASE_SERVICE_ROLE_KEY` from
Edge Function secrets; the key must never be added to the Flutter app,
`config/supabase.json`, or source control.

### 1. `push-dispatcher` (required for push notifications)

Source: `supabase/functions/push-dispatcher/index.ts`. Not deployed by the app.

* The function accepts only a `service_role` JWT. It reads
  `FIREBASE_SERVICE_ACCOUNT` from Edge Function secrets and sends through
  FCM HTTP v1. Firebase delivers iOS alerts with the APNs keys already
  stored in the Firebase project.
* `claim_push_notifications` leases a pending row for three minutes without
  changing `push_status`. The row becomes `sent` only after FCM accepts a
  device. An expired lease or a transient FCM failure can be retried, up to
  five attempts. Chat dedupe and `muted_until` are still applied when the
  notification is created.
* `20261114202000_push_dispatcher_webhook.sql` is the webhook. After a
  notification insert, and every minute, `private.dispatch_pending_pushes`
  POSTs the function through `pg_net` when these vault secrets exist:
  `push_dispatcher_url` and `push_dispatcher_bearer` (the service-role key).
  The key is not stored in the migration or the Flutter app. Until the
  function is deployed and both secrets exist, pending rows are left queued.

### 2. `storage-cleanup` (required)

* Schedule: every 10 minutes.
* `rpc('service_claim_storage_cleanup', { p_limit: 100 })` → delete objects
  via `storage.from(bucket).remove([...])` → `rpc('service_complete_storage_cleanup', { p_ids })`.

### 3. `account-deletion` (required for account deletion)

* Schedule: hourly.
* For `account_deletion_requests` with `status = 'pending'` and
  `scheduled_for <= now()`: set `processing`; if the user owns companies,
  block and notify (ownership must be transferred first, because
  `companies.owner_id` is `ON DELETE RESTRICT`); delete user storage objects;
  call `auth.admin.deleteUser(user_id)` (cascades profile data, nulls chat
  senders); set `completed`, `processed_at`.

### 4. `session-revocation` (recommended)

* Called after `admin_set_user_status(..., 'banned')`: `auth.admin.signOut`
  for the user's sessions. Until then an existing JWT stays valid for up to
  `jwt_expiry` (1 h); database writes are already refused by
  `assert_active_user()`, but reads allowed to signed-in users continue.

### 5. `media-processing` (recommended)

* On upload to `listing-images` / `chat-attachments`: verify magic bytes,
  strip EXIF/GPS, generate thumbnails; for `listing-videos` transcode and
  enforce duration ≤ 180 s; virus-scan `company-documents`, `cv-files`,
  `support-attachments`. Reject or quarantine on failure.

### 6. `public-rate-limit` / edge protection (recommended)

* Anonymous endpoints (`record_listing_view`, `record_listing_share`,
  `record_banner_event`, `search_listings`) cannot be rate-limited in the
  database. Put them behind a CDN/WAF rule or an Edge Function proxy that
  limits per IP / install id.

### 7. `email-notifications` (deferred)

* `notification_preferences.email_enabled` exists; delivery via a
  transactional email provider is not implemented.

## Realtime

The hardening migration adds `messages`, `conversations`,
`conversation_participants` and `notifications` to the `supabase_realtime`
publication. `postgres_changes` evaluates RLS per subscriber and change; this
is fine at launch. For scale, switch chat delivery to Realtime **Broadcast**
with private channels (`realtime.messages` RLS, topic
`conversation:<id>`) and use Presence for online state and typing indicators.
