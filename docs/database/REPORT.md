# Implementation report

## Revision: administrator authentication and rename check

* Admin sign-in is email + password only; the MFA (`aal2`) requirement and
  the `require_mfa` column were removed from the (undeployed) foundation
  migration, and TOTP is disabled in `supabase/config.toml`.
* `private.is_admin()` now also requires the admin's `auth.users` record to be
  email-confirmed, non-anonymous, not banned and not deleted.
* The rename to "forsale" changed no database identifiers. Category slugs and
  the Supabase project ref are unchanged; cron job names (`foursale-*`),
  storage policy names (`4sale …`) and the local CLI `project_id` are internal
  and kept. Only the campaign deep-link check was widened to accept
  `forsale://`; migration header comments and docs now say "forsale".

Date: 2026-11-01. Nothing has been deployed or executed against the remote
project `dzbdaizfljhzjcsywcmm`.

## Validation performed

| Check | Result |
| --- | --- |
| All 16 migrations applied in order to a fresh local PostgreSQL 16.15 cluster with a Supabase `auth`/`storage` stub | ✅ pass (migration 1600 also self-checks RLS, definer `search_path` and private-table grants) |
| SQL verification tests (`supabase/tests/database`, 10 files) | ✅ 360 / 360 assertions pass (re-run after the admin-auth change) |
| Concurrency test: two simultaneous publishes at 2/3 live listings | ✅ exactly one succeeds |
| Harness self-check (a deliberately false assertion fails the file) | ✅ |
| `pg_cron` schedule block | ⚠️ skipped locally (extension not installed); untested |
| `supabase start` / real Supabase stack | ❌ not run — Docker is not installed |
| `supabase db lint`, PostgREST / Storage API / Realtime end-to-end | ❌ not run (needs a running Supabase stack) |
| Hosted PostgreSQL 17 | ❌ not tested; local server is 16 |

Defects found and fixed during validation: client-default logic inside
SECURITY DEFINER triggers (where `current_user` is the owner), a missing
SELECT path for company creators on `INSERT … RETURNING`, row locks taken
before authorization in several RPCs/triggers, a text-array concatenation
bug in search, suspension of drafts violating a check constraint, and a
unique-violation handler that could never fire.

## Implemented

1. **Auth & profiles** — Supabase Auth trigger creates profile, contact,
   privacy and presence rows; personal/company account types; avatar paths;
   contact preferences; deletion requests with grace period; suspensions and
   bans with user-visible sanctions; creation timestamps.
2. **GCC locations** — 6 countries, 39 cities, districts table; approximate
   coordinates; KWD pricing.
3. **Categories** — 14 stable slugs, Arabic/English names, typed
   category-specific attributes with validation.
4. **Listings** — individual/company ads; 3-active limit (race-safe);
   unlimited for approved, licensed companies; free 7-day publish; manual and
   bulk renewal; all 7 statuses; 5 new images / 1 video of at most 30 seconds; edits keep expiry;
   duplicate prevention; automated expiry; fraud flags; view/contact/
   favorite/share stats; similar listings; Arabic/English search with
   filters and keyset pagination.
5. **Companies** — registration, licenses, documents, admin approval,
   verification badge, license expiry tracking and blocking, unlimited
   members, custom permissions, append-only activity log, multiple companies
   per user, ownership transfer with recipient confirmation and admin approval.
6. **Chat** — listing-linked conversations; text/image/video/document/voice
   messages and attachments; delivery/read watermarks; presence privacy;
   24 h delete-for-everyone; per-user deletion; muting; shared-media index;
   message search; blocking; Realtime publication.
7. **Favorites & following** — favorites, user/company follows, saved
   searches, price-drop events, new-listing and saved-search alerts.
8. **Reviews** — 1–5 ratings with text, two-way-contact requirement, no
   duplicates/self-reviews, moderation, aggregates.
9. **Jobs** — postings, applicant profiles, CVs, applications, status
   history, employer-only access.
10. **Reports & support** — reports on all target types, moderation cases
    and actions, appeals, tickets with replies, attachments, statuses and
    satisfaction ratings.
11. **Notifications** — inbox, push tokens, per-type preferences, campaigns
    targeted by country/category/account type/language, delivery logs,
    expiry/renewal, chat, favorite, job and price-drop notifications.
12. **Administration** — exactly one admin signing in with email and
    password (no MFA), verified server-side against `private.admin_users` and
    the live `auth.users` record; admin-only policies and RPCs, moderation
    actions, audit log, dashboard analytics, daily rollup, no registration or
    elevation path.
13. **Banners** — placement, country/category/language targeting, schedule,
    priority and ordering, rotation metadata, impressions/clicks/CTR.
14. **Storage** — 4 public and 4 private buckets with size/MIME limits and
    path-based ownership policies.
15. **Security** — see SECURITY_CHECKLIST.md (column grants, guard triggers,
    definer hygiene, in-database rate limits, function allow-lists).
16. **Performance** — partial indexes for live feeds and filters, GIN FTS,
    trigram, JSONB attribute index, capped page sizes and fan-out batches,
    counters instead of `count(*)` for stats.

## Deferred (by instruction or scope)

* Flutter integration, authentication screens and any UI (instructed).
* Edge Functions: push dispatcher, storage cleanup, account deletion,
  session revocation, media processing, email delivery (requirements in
  EDGE_FUNCTIONS_AND_JOBS.md; no code written).
* District and subcategory seed data; attribute sets for the remaining
  categories.
* Phone-number verification (Supabase phone OTP), CAPTCHA, SMTP.
* Seller replies to reviews, per-message "delete for me", message editing,
  typing indicators (Realtime Presence/Broadcast).
* Realtime Authorization for private Broadcast channels.
* Dedicated search engine for very large catalogs.

## Security limitations and risks

* **Not verified on real Supabase services.** The Storage API, PostgREST,
  Realtime and Auth behaviour, PostgreSQL 17 and pg_cron were not exercised.
  Passing tests do not prove the security model is complete.
* **Public media buckets**: files are reachable by anyone with the URL,
  including images of drafts or suspended listings until cleanup.
* **Anonymous counters** (views, shares, banner events) and anonymous search
  cannot be rate-limited in the database; protect them at the edge.
* **Database rate limits are per user**, not per IP; mass account creation
  must be limited by Auth rate limits and CAPTCHA.
* **Banned users keep reading** with their existing JWT until it expires
  (≤ 1 h) unless sessions are revoked; all writes are refused immediately.
* **Single administrator, password only.** By decision, the admin account is
  protected by its password alone; a phished or reused password grants full
  admin rights. Mitigations: unique long password, admin-only email address,
  Auth rate limits/CAPTCHA, leaked-password protection, audit-log review, and
  the ability to revoke access instantly by banning the account in Auth or
  deleting the `admin_users` row. It is also a single point of failure; a
  documented manual procedure replaces the admin.
* **Client-declared MIME types**; magic-byte checks and malware scanning need
  an Edge Function.
* **Fraud heuristics are basic** (links, duplicates, bursts, reports).
* **Realtime `postgres_changes`** evaluates RLS per subscriber and may not
  scale for chat; Broadcast is recommended later.
* **Account deletion** is blocked while the user owns a company (intentional
  `ON DELETE RESTRICT`); the deletion function must handle it.

## Next steps before production deployment

1. Review the migrations and docs; approve the design.
2. Install Docker, run `supabase start`, `supabase db reset`, the test suite
   against the real local stack, and `supabase db lint`.
3. Create a staging project, `supabase db push` there, and test the app,
   Storage uploads, Realtime and PostgREST error mapping end-to-end.
4. Implement and deploy the required Edge Functions (push, storage cleanup,
   account deletion) with secrets stored only in Supabase.
5. Configure Auth (email/password with confirmation, password policy, SMTP,
   CAPTCHA, leaked-password protection, redirect URLs) and confirm exposed
   schemas.
6. Take a backup, then follow DEPLOYMENT.md for production, assign the
   administrator manually, and run the post-deployment checks and advisors.
