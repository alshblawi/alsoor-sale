#!/usr/bin/env bash
# Applies every migration to a throwaway local PostgreSQL cluster and runs the
# SQL tests in supabase/tests/database. It never connects to a remote host.
#
# Usage:
#   supabase/tests/run_local_validation.sh            # temporary cluster + stub
#   DB_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres \
#     supabase/tests/run_local_validation.sh          # a local `supabase start` stack
#
# With DB_URL the Supabase stub is skipped (the real auth/storage schemas
# exist), and the host must be localhost / 127.0.0.1.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MIGRATIONS="$ROOT/supabase/migrations"
SUPPORT="$ROOT/supabase/tests/support"
TESTS="$ROOT/supabase/tests/database"
PSQL_OPTS=(-X -q -v ON_ERROR_STOP=1)

cleanup() {
  if [[ -n "${PGTMP:-}" ]]; then
    pg_ctl -D "$PGTMP/data" -m immediate stop >/dev/null 2>&1 || true
    rm -rf "$PGTMP"
  fi
}
trap cleanup EXIT

if [[ -n "${DB_URL:-}" ]]; then
  if [[ ! "$DB_URL" =~ @(localhost|127\.0\.0\.1)(:|/) ]]; then
    echo "Refusing to run against a non-local database: $DB_URL" >&2
    exit 2
  fi
  CONN=("$DB_URL")
  USE_STUB=0
  echo "Using local database at $DB_URL"
else
  command -v initdb >/dev/null || { echo "initdb not found (install PostgreSQL)" >&2; exit 2; }
  PGTMP="$(mktemp -d /tmp/foursale_pg.XXXXXX)"
  PORT="${PGPORT_OVERRIDE:-54329}"
  initdb -D "$PGTMP/data" -U postgres --auth=trust -E UTF8 --locale=C >/dev/null
  pg_ctl -D "$PGTMP/data" -o "-p $PORT -k $PGTMP -c listen_addresses=''" \
    -l "$PGTMP/server.log" -w start >/dev/null
  createdb -h "$PGTMP" -p "$PORT" -U postgres foursale_test
  CONN=(-h "$PGTMP" -p "$PORT" -U postgres -d foursale_test)
  USE_STUB=1
  echo "Started temporary PostgreSQL $(postgres --version | awk '{print $3}') in $PGTMP"
fi

run_sql() { psql "${PSQL_OPTS[@]}" "${CONN[@]}" -f "$1"; }

if [[ "$USE_STUB" == 1 ]]; then
  echo "== Applying Supabase stub"
  run_sql "$SUPPORT/supabase_stub.sql"
fi

echo "== Applying migrations"
for file in "$MIGRATIONS"/*.sql; do
  echo "   $(basename "$file")"
  run_sql "$file"
done

echo "== Installing test helpers"
run_sql "$SUPPORT/test_helpers.sql"

echo "== Running tests"
failed=0
total=0
for file in "$TESTS"/*.sql; do
  name="$(basename "$file")"
  psql "${PSQL_OPTS[@]}" "${CONN[@]}" -c "truncate tests.results;" >/dev/null
  output="$(psql "${PSQL_OPTS[@]}" "${CONN[@]}" -f "$file" 2>&1)" && status=0 || status=$?
  passed="$(grep -c 'ok - ' <<<"$output" | tr -d ' ' || true)"
  bad="$(grep -c 'not ok - ' <<<"$output" | tr -d ' ' || true)"
  passed=$((passed - bad))
  total=$((total + passed + bad))
  if [[ $status -ne 0 || $bad -ne 0 ]]; then
    failed=$((failed + 1))
    echo "FAIL $name ($passed passed, $bad failed)"
    grep -E 'not ok - |ERROR|TEST FILE FAILED' <<<"$output" | sed 's/^/     /'
  else
    echo "PASS $name ($passed assertions)"
  fi
done

echo "== $total assertions across $(ls "$TESTS"/*.sql | wc -l | tr -d ' ') files; $failed file(s) failed"
[[ $failed -eq 0 ]]
