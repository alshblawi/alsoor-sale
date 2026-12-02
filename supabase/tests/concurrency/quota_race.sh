#!/usr/bin/env bash
# Concurrency check for the 3-active-listing limit. Two sessions publish a
# draft at the same time for a user who already has 2 live listings; exactly
# one must succeed. Uses its own temporary local PostgreSQL cluster.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PGTMP="$(mktemp -d /tmp/foursale_race.XXXXXX)"
PORT="${PGPORT_OVERRIDE:-54331}"
trap 'pg_ctl -D "$PGTMP/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$PGTMP"' EXIT

initdb -D "$PGTMP/data" -U postgres --auth=trust -E UTF8 --locale=C >/dev/null
pg_ctl -D "$PGTMP/data" -o "-p $PORT -k $PGTMP -c listen_addresses=''" -l "$PGTMP/server.log" -w start >/dev/null
createdb -h "$PGTMP" -p "$PORT" -U postgres race
CONN=(-X -q -h "$PGTMP" -p "$PORT" -U postgres -d race)

for f in "$ROOT/supabase/tests/support/supabase_stub.sql" "$ROOT"/supabase/migrations/*.sql \
         "$ROOT/supabase/tests/support/test_helpers.sql"; do
  psql "${CONN[@]}" -v ON_ERROR_STOP=1 -f "$f" >/dev/null 2>&1
done

psql "${CONN[@]}" -v ON_ERROR_STOP=1 >/dev/null <<'SQL'
select tests.set_id('u', tests.create_user('race@example.com', 'Racer'));
select tests.create_live_listing(tests.id('u'), 'Live one');
select tests.create_live_listing(tests.id('u'), 'Live two');
insert into public.listings (owner_id, category_id, country_id, title)
select tests.id('u'), (select id from public.categories where slug = 'miscellaneous'),
       (select id from public.countries where code = 'KW'), t
from unnest(array['Draft A', 'Draft B']) t;
SQL
USER_ID="$(psql "${CONN[@]}" -Atc "select id from auth.users where email = 'race@example.com'")"

publish() {
  psql "${CONN[@]}" -v ON_ERROR_STOP=1 2>&1 <<SQL || true
begin;
select set_config('request.jwt.claims', json_build_object('sub', '$USER_ID', 'role', 'authenticated')::text, true);
set local role authenticated;
select 'published ' || (public.publish_listing((select id from public.listings where title = '$1'))).title;
select pg_sleep(2);
commit;
SQL
}

publish 'Draft A' >"$PGTMP/a.txt" &
publish 'Draft B' >"$PGTMP/b.txt" &
wait

successes="$(cat "$PGTMP/a.txt" "$PGTMP/b.txt" | grep -c 'published Draft' || true)"
rejections="$(cat "$PGTMP/a.txt" "$PGTMP/b.txt" | grep -c 'active_listing_limit_reached' || true)"
live="$(psql "${CONN[@]}" -Atc "select count(*) from public.listings where owner_id = '$USER_ID' and status = 'active'")"

echo "successful publishes: $successes, rejected: $rejections, live listings: $live"
if [[ "$successes" == 1 && "$rejections" == 1 && "$live" == 3 ]]; then
  echo "PASS quota holds under concurrent publishing"
else
  echo "FAIL quota race"; cat "$PGTMP/a.txt" "$PGTMP/b.txt"; exit 1
fi
