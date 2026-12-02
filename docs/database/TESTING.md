# SQL verification tests

## Running

```sh
# Temporary PostgreSQL cluster + Supabase stub (no Docker needed)
supabase/tests/run_local_validation.sh

# Against a local Supabase stack started with `supabase start` (stub skipped)
DB_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres supabase/tests/run_local_validation.sh

# Concurrency check for the listing quota
supabase/tests/concurrency/quota_race.sh
```

The runner refuses non-local hosts. Each test file runs in
`BEGIN … ROLLBACK`, so nothing persists. Override the port with
`PGPORT_OVERRIDE` if 54329 is taken.

## How tests impersonate users

`tests.login(user_id)` sets `request.jwt.claims` as PostgREST does for an
email/password session (`aal1`), then the file runs `set role authenticated` (or `anon` /
`service_role`). Assertions: `tests.ok`, `tests.eq`, `tests.throws(sql, name,
sqlstate, message_like)`, `tests.lives`, `tests.affects(sql, rows)` (for RLS,
which filters UPDATE/DELETE silently). `tests.finish()` fails the file if any
assertion failed; a deliberate failing assertion was used to confirm the
harness reports failures.

## Coverage (360 assertions + 1 concurrency test)

| File | Assertions | Focus |
| --- | --- | --- |
| `01_security_model.sql` | 25 | RLS on all tables, definer `search_path`, function allow-lists, private tables, privileged column grants, single admin, no admin-writing functions, no MFA dependency, admin check ignores metadata, bucket privacy, seed data and stable category slugs |
| `02_profiles_admin.sql` | 36 | sign-up trigger, profile ownership, privileged profile columns, contact privacy, email/password admin recognised, forged admin claims rejected, unconfirmed/banned admin account rejected, admin RPC denial, ban flow, audit log immutability, deletion requests |
| `03_listings.sql` | 66 | draft/publish/expire/renew, 7-day expiry, quota (incl. reserved), status/expiry protection, edits keep expiry, core-field lock, duplicates, attribute validation, location consistency, coordinates, media limits, storage existence, cross-user denial, contact reveal, view/contact stats, analytics privacy, Arabic/English search, filters, pagination limit, similar listings, price history/outbox, fraud flags, banned users |
| `04_companies.sql` | 49 | registration, pending restrictions, document/license privacy, approval requires license, badge, unlimited listings, invitations, self-escalation, direct membership edits, manager limits, owner protection, activity log, license expiry blocks, bulk renewal, transfer flow and approvals, multiple companies |
| `05_chat.sql` | 45 | conversation creation/idempotency, muting, notifications, outsider denial, search scope, presence privacy, reciprocal receipts, unread counts, blocking, delete-for-everyone window, per-user deletion, attachments and storage, cleanup queue, admin access after report, company chat permissions, departed employees |
| `06_social_reviews.sql` | 28 | favorites, follows, saved-search validation, outbox alerts (price drop, followed seller, saved search), review eligibility, duplicates, self-review, moderation, aggregates |
| `07_jobs.sql` | 22 | job details ownership/category, CV upload folders, employer visibility before/after application and after withdrawal, duplicates, status changes, history, notifications |
| `08_moderation_support_notifications.sql` | 44 | reports and cases, fraud feed, report privacy, listing suspension/appeal/restore, support privacy, staff flag, ticket status, ratings, notification privacy/immutability, preferences, push token reassignment |
| `09_storage.sql` | 19 | avatar/company logo folders, listing media ownership, banner admin-only, company document privacy and retention, anon access, suspended listings |
| `10_banners_campaigns_jobs.sql` | 26 | banner admin-only writes, scheduling, serving, CTR analytics, campaign targeting and server-only status, deep-link validation, scheduled jobs, service-only RPCs |
| `concurrency/quota_race.sh` | 1 | two simultaneous publishes at 2/3 → exactly one succeeds |

## What the tests do not prove

* They run on plain PostgreSQL 16 with a stub of Supabase's `auth` and
  `storage` schemas. The hosted project runs PostgreSQL 17 with the real
  Supabase services. PostgREST, the Storage API (size/MIME enforcement,
  `owner_id`), Realtime and Auth are not exercised.
* `pg_cron` scheduling is skipped locally (extension unavailable).
* A passing suite shows the tested rules hold; it does not prove the absence
  of other authorization gaps. Review policies when adding tables and add
  tests for every new rule.
