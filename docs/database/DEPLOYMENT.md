# Deployment instructions

**Status: production already has the schema through `20261116090000`. Do not run these steps without explicit approval.**
Target project: `dzbdaizfljhzjcsywcmm`.

Eight local migrations after `20261116090000` are not on production. Do not
reset the schema, repair migration history, or edit an already applied file.
Applied migrations are not designed to be re-run. Fix a failed push forward
with a new migration.

## 0. Prerequisites

* Supabase CLI ≥ 2.100 (`supabase --version`; currently 2.101.0, 2.122.0
  available).
* Database password for the project (Dashboard → Project Settings →
  Database). Do not commit it.
* A restorable backup. On 17 Nov 2026 the linked project had WAL-G enabled,
  PITR disabled, and `supabase backups list` returned no backup objects.
  Confirm a current backup in Dashboard → Database → Backups before pushing.
  Do not treat an empty `public` schema as expected; production already has
  the application tables.

## 1. Validate locally

```sh
supabase/tests/run_local_validation.sh
supabase/tests/concurrency/quota_race.sh
```

Preferably also against a real local stack (requires Docker):

```sh
supabase start
supabase db reset          # applies supabase/migrations to the LOCAL stack only
DB_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres supabase/tests/run_local_validation.sh
supabase db lint
```

## 2. Staging first (recommended)

Create a separate staging project, link it, push, and test the Flutter app
against it before production:

```sh
supabase link --project-ref <staging-ref>
supabase db push --dry-run
supabase db push
```

## 3. Production

```sh
supabase link --project-ref dzbdaizfljhzjcsywcmm
supabase migration list --linked   # remote must already include 20261101000100 through 20261116090000
supabase db push --dry-run         # review the exact list of migrations
supabase db push                   # applies pending migrations in filename order
```

If a migration fails, the CLI stops at that file; earlier migrations remain applied.
Fix forward with a new migration rather than editing applied files.

## 4. Configure Auth (Dashboard → Authentication)

* Providers → Email: enabled, **Confirm email** on, **Secure password change**
  on.
* Password policy: minimum 10 characters, lower/upper letters and digits
  (mirrors `supabase/config.toml`).
* MFA: not required (all accounts, including the administrator, use email
  and password).
* URL configuration: set Site URL and redirect URLs for the app. The deep-link
  scheme is not decided yet (`forsale://` is accepted by the database).
* SMTP: configure a production email provider.
* Attack protection: enable CAPTCHA and leaked-password protection.

## 5. Assign the administrator (manual, owner only)

1. Create the admin account through normal email/password sign-up (or
   Dashboard → Authentication → Add user) with a long, unique password, and
   confirm the email. There is no admin sign-up screen or API.
2. In the SQL editor (runs as the project owner):
   ```sql
   insert into private.admin_users (user_id, note)
   select id, 'Platform administrator' from auth.users where email = '<admin email>';
   select count(*) from private.admin_users;   -- must be exactly 1
   ```
   The singleton constraint rejects a second row. To replace the admin,
   delete the row and insert the new one in the same SQL session.
3. Sign in to the admin tool with that email and password; admin RPCs such as
   `admin_dashboard_stats()` now succeed for this account only.

## 6. Post-deployment checks

```sql
-- every public table has RLS
select relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and relkind = 'r' and not relrowsecurity;      -- expect 0 rows

-- cron jobs
select jobname, schedule, active from cron.job where jobname like 'foursale-%';  -- expect 8 rows

-- buckets
select id, public, file_size_limit from storage.buckets order by id;              -- expect 8 rows

-- realtime publication
select tablename from pg_publication_tables where pubname = 'supabase_realtime';
```

Then run the Dashboard Security Advisor and Performance Advisor and resolve
any findings.

## 7. Edge Functions and secrets

Deploy the functions described in EDGE_FUNCTIONS_AND_JOBS.md and store the
service role key, FCM/APNs credentials and SMTP credentials only as Edge
Function secrets:

```sh
supabase secrets set FCM_SERVICE_ACCOUNT_JSON=... APNS_KEY=...
supabase functions deploy push-dispatcher
```

## 8. Rollback strategy

Migrations are forward-only. Before go-live, the safest rollback is restoring
the pre-deployment backup. After go-live, write a new corrective migration.
