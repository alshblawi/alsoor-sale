import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const sql = readFileSync(
  new URL("../../../supabase/migrations/20261124160000_unlimited_car_businesses.sql", import.meta.url),
  "utf8",
);

test("unlimited car businesses drop only the one-owner lock", () => {
  assert.match(sql, /drop constraint if exists car_businesses_owner_id_key/i);
  assert.match(sql, /owner_id stays a foreign key to public\.profiles/);
  assert.match(sql, /car_businesses_owner_idx/);
  assert.match(sql, /gen_random_uuid/);
  assert.match(sql, /owns_car_business_object/);
  assert.doesNotMatch(sql, /car_business_exists/);
  assert.doesNotMatch(sql, /delete from/i);
  assert.doesNotMatch(sql, /drop table/i);
  assert.doesNotMatch(sql, /update public\.car_businesses/i);
  assert.doesNotMatch(sql, /drop constraint if exists car_businesses_owner_id_fkey/i);
  assert.doesNotMatch(sql, /drop constraint if exists car_businesses_slug_key/i);
});

const notice = readFileSync(
  new URL("../../../supabase/migrations/20261124170000_car_business_activation_notice.sql", import.meta.url),
  "utf8",
);

test("activation notices use the existing inbox and one row per business", () => {
  assert.match(notice, /private\.notify\(/);
  assert.match(notice, /p_type := 'account_status'/);
  assert.match(notice, /p_entity_type := 'car_business'/);
  assert.match(notice, /car-business-created:/);
  assert.match(notice, /تم تفعيل مكتب السيارات/);
  assert.match(notice, /تم تفعيل وكالة السيارات/);
  assert.match(notice, /تم تفعيل مكتب التأجير/);
  assert.match(notice, /Your car dealership is active/);
  assert.match(notice, /Your car agency is active/);
  assert.match(notice, /Your rental office is active/);
  assert.match(notice, /exception/);
  assert.match(notice, /new\.owner_id/);
  assert.doesNotMatch(notice, /auth\.uid\(\)/);
  assert.doesNotMatch(notice, /delete from public\.notifications/i);
});
