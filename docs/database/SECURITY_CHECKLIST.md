# Database security checklist

Legend: ✅ implemented and covered by local tests · 🟡 implemented, not
verifiable locally · ⬜ action required before production.

## Access control

- ✅ RLS enabled on every `public` table (migration aborts otherwise; test 01).
- ✅ Grants revoked from `anon`/`authenticated` on every table and re-granted
  explicitly, per column where writes are allowed.
- ✅ `EXECUTE` revoked on all functions; explicit allow-list (6 anon RPCs,
  48 signed-in RPCs, 19 private policy helpers); default privileges revoked
  for future functions.
- ✅ Every SECURITY DEFINER function uses `search_path = ''` and
  schema-qualified names (migration check + test 01).
- ✅ No SECURITY DEFINER function relies on `current_user` (test 01).
- ✅ Privileged columns blocked by grants **and** `protect_columns` triggers.
- ✅ Ownership columns forced from `auth.uid()` on insert.
- ✅ Authorization happens before row locks in RPCs and triggers (prevents
  lock-based interference by unauthorized callers).
- ✅ `private` schema tables unreachable by client roles (and by
  `service_role` except via RPCs).
- ⬜ Confirm in Dashboard → API settings that exposed schemas are only
  `public` and `graphql_public`. Never expose `private`.
- ⬜ Decide whether pg_graphql is needed; if not, disable GraphQL in the
  Dashboard to reduce surface (RLS and grants still apply if left on).

## Administrator

- ✅ Single administrator row (`private.admin_users`, singleton constraint).
- ✅ Admin signs in with email and password; MFA is not required.
- ✅ Admin check is server-side: JWT subject must match the admin row and the
  `auth.users` account must be confirmed, non-anonymous, not banned and not
  deleted. JWT/app/user metadata are never trusted (forged-claim test).
- ✅ No API, RPC, trigger or policy can create or elevate an administrator
  (test scans function bodies; client roles have no grants).
- ✅ Every admin RPC writes `admin_audit_logs` (append-only for all roles) and
  `moderation_actions`.
- ✅ Admin can read private chats only after they are reported.
- ⬜ Give the admin account a long, unique password (password manager) and
  an email address that only the administrator controls; the admin's
  password is the single factor protecting all admin rights.
- ⬜ Keep "Confirm email", "Secure password change" and leaked-password
  protection enabled, and keep Auth sign-in rate limits / CAPTCHA on.
- ⬜ Keep the admin account separate from any seller/buyer account.
- ⬜ Review `admin_audit_logs` regularly; investigate any unexpected admin
  action and rotate the admin password immediately if compromise is suspected.

## Business invariants in the database

- ✅ 3 live listings per individual, race-safe (concurrency test).
- ✅ Unlimited company listings only while approved with a valid license;
  expired license blocks new listings, publishing and renewals.
- ✅ 7-day publish/renew, renewal window, edits keep expiry.
- ✅ Duplicate listing prevention (unique index + pre-check).
- ✅ 5 new images / 1 video of at most 30 seconds per listing, locked counting. Existing media stays.
- ✅ Company membership permissions; no self-escalation; owner-only grants of
  `manage_company`/`manage_members`; single owner; banned users lose
  membership rights.
- ✅ Ownership transfer requires recipient confirmation and admin approval.
- ✅ Chat privacy, blocking, 24 h delete-for-everyone, per-user deletion.
- ✅ Reviews require two-way prior contact; no duplicates or self-reviews.
- ✅ Employer-only access to applications, applicant profiles and CVs.
- ✅ Private storage buckets and path-based ownership checks.

## Rate limiting

Implemented in the database (per authenticated user, fixed windows; rejected
calls return `PT429`):

| Action | Limit |
| --- | --- |
| create listing / publish | 30 / hour each (max 50 drafts) |
| renew / bulk renew | 60 / hour, 20 bulk calls / hour |
| reveal seller contact | 100 / hour |
| send message | 30 / minute and 2000 / day |
| start conversation | 30 / hour |
| favorite / follow | 200 / hour, 100 / hour (caps 500 / 1000) |
| review / report / appeal | 10 / day, 20 / day, 5 / day |
| support ticket / reply | 5 / day (≤ 10 open), 30 / hour |
| register company / upload document / invite | 3 / day (≤ 3 pending), 30 / day, 50 / day |
| ownership transfer request | 5 / day |
| push token registration | 30 / hour |
| job application | 20 / day |
| banner event (signed in) | 600 / hour |

Recommendations (not enforceable in SQL):

- ⬜ Keep Supabase Auth rate limits (sign-in/sign-up 30 per 5 min per IP) and
  enable CAPTCHA (hCaptcha/Turnstile) on sign-up, sign-in and password reset.
- ⬜ Configure custom SMTP before launch (the built-in mailer is limited).
- ⬜ Put anonymous counters (`record_listing_view`, `record_listing_share`,
  `record_banner_event`) and `search_listings` behind CDN/WAF or Edge Function
  IP limits.
- ⬜ Monitor `private.rate_limit_counters` for abuse patterns.

## Secrets and keys

- ✅ No keys in migrations, tests or docs. The Flutter app only reads the
  public anon/publishable key from `--dart-define` / gitignored
  `config/supabase.json`, and rejects `service_role` / `sb_secret_` keys.
- ⬜ Store the service role key only in Edge Function secrets / CI secrets.
- ⬜ Rotate keys immediately if one is ever committed.

## Data protection

- ✅ Approximate coordinates only (rounded to ~110 m).
- ✅ Phone numbers hidden unless `show_phone`; contact reveal requires sign-in
  and is rate-limited.
- ✅ Presence and read receipts honour privacy settings (reciprocal).
- 🟡 Account deletion cascade designed (profile cascade, chat sender set null,
  company ownership restrict) — needs the deletion Edge Function.
- ⬜ Enable Point-in-Time Recovery / daily backups before launch.
- ⬜ Publish a privacy policy covering chat moderation access and retention.

## Pre-production verification

- ⬜ Run the test suite against a real local stack (`supabase start`, then
  `DB_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres
  supabase/tests/run_local_validation.sh`).
- ⬜ Exercise PostgREST, Storage API and Realtime end-to-end from a staging
  project (inserts with `RETURNING`, storage uploads, PT404/PT429 mapping).
- ⬜ Run `supabase db lint` and the Dashboard Security / Performance Advisors
  on staging.
- ⬜ Load-test search and feed queries with realistic data volumes and check
  `EXPLAIN ANALYZE` uses the partial indexes.
