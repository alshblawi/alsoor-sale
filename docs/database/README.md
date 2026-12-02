# forsale database

Supabase PostgreSQL foundation for the forsale GCC classifieds marketplace.
Nothing in this folder has been deployed. Project ref: `dzbdaizfljhzjcsywcmm`.

Database identifiers created before the rename (cron job names `foursale-*`,
storage policy names `4sale …`, the local CLI `project_id = "foursale_pro"`)
are internal and intentionally unchanged; they do not depend on the app's
display name.

| Document | Contents |
| --- | --- |
| [SCHEMA.md](SCHEMA.md) | Tables, enums, functions and business rules per domain |
| [RLS_POLICIES.md](RLS_POLICIES.md) | Access model, per-table policy matrix, privileged-column protection |
| [STORAGE.md](STORAGE.md) | Buckets, path conventions, limits and storage policies |
| [EDGE_FUNCTIONS_AND_JOBS.md](EDGE_FUNCTIONS_AND_JOBS.md) | pg_cron jobs and the trusted Edge Functions still to build |
| [SECURITY_CHECKLIST.md](SECURITY_CHECKLIST.md) | Security controls, rate limits, pre-production checklist |
| [TESTING.md](TESTING.md) | How the SQL verification tests work and what they cover |
| [DEPLOYMENT.md](DEPLOYMENT.md) | Step-by-step deployment instructions (requires approval) |
| [REPORT.md](REPORT.md) | Implemented features, deferred work, known limitations |

## Layout

```
supabase/
  config.toml                     local Supabase CLI config (auth hardened)
  migrations/                     versioned migrations, applied in order
    20261101000100_foundation.sql
    20261101000200_locations_categories.sql
    20261101000300_profiles.sql
    20261101000400_notifications_core.sql
    20261101000500_companies.sql
    20261101000600_listings.sql
    20261101000700_chat.sql
    20261101000800_social.sql
    20261101000900_jobs.sql
    20261101001000_moderation_support.sql
    20261101001100_notification_campaigns.sql
    20261101001200_banners.sql
    20261101001300_admin.sql
    20261101001400_storage.sql
    20261101001500_scheduled_jobs.sql
    20261101001600_security_hardening.sql
  tests/
    run_local_validation.sh       applies migrations to a throwaway Postgres and runs tests
    concurrency/quota_race.sh     concurrent publish test for the 3-listing limit
    database/*.sql                SQL verification tests (360 assertions)
    support/                      Supabase stub + assertion helpers (test-only)
```

## Architecture in one page

* **Schemas.** `public` holds client-facing tables and callable RPCs and is the
  only application schema exposed by the Data API. `private` holds helpers,
  server-only tables (administrator, rate limits, outbox, cleanup queue) and
  must never be exposed.
* **Default deny.** Every public table has RLS enabled, every table's grants
  are revoked from `anon`/`authenticated` and re-granted explicitly (often per
  column), and `EXECUTE` on every function is revoked and re-granted from an
  allow-list. The final migration aborts if any of these invariants fail.
* **Privileged actions are server-side.** Workflow changes (publish, renew,
  status, approvals, membership, moderation) happen only in
  `SECURITY DEFINER` RPCs with `search_path = ''`. Clients cannot write
  status, expiry, moderation, statistics or ownership columns: column grants
  block it, and `private.protect_columns()` triggers block it again.
* **Administrator.** Exactly one Supabase Auth user listed in
  `private.admin_users` (one-row table, no API to write it), signing in with
  email and password. `private.is_admin()` verifies the JWT subject against
  that row and the live `auth.users` record (confirmed, not banned/deleted).
* **Async work.** Domain events go to `private.event_outbox`; pg_cron jobs
  expire listings, send reminders, fan out alerts and dispatch campaigns.
  Push delivery, storage cleanup and account deletion need Edge Functions
  using the service role key (never shipped to the app).

## Quick validation

```sh
supabase/tests/run_local_validation.sh      # needs PostgreSQL 16+ binaries
supabase/tests/concurrency/quota_race.sh
```
