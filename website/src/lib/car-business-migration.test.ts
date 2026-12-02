import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const sql = readFileSync(
  new URL("../../../supabase/migrations/20261123210000_multiple_car_businesses.sql", import.meta.url),
  "utf8",
);

test("pending car business migration keeps one owner and required categories", () => {
  assert.doesNotMatch(sql, /drop constraint if exists car_businesses_owner_id_key/i);
  assert.doesNotMatch(sql, /category_id drop not null/i);
  assert.doesNotMatch(sql, /delete from/i);
  assert.doesNotMatch(sql, /gen_random_uuid/i);
  assert.match(sql, /new\.slug := 'cb-' \|\| substr\(replace\(new\.owner_id::text/);
  assert.match(sql, /car_business_exists/);
  assert.match(sql, /add column if not exists location/);
  assert.match(sql, /p_decision = 'active'/);
  for (const slug of [
    "vehicles-new-cars",
    "vehicles-used-cars",
    "vehicles-classic-cars",
    "vehicles-scrap-cars",
  ]) {
    assert.match(sql, new RegExp(slug));
  }
  assert.match(sql, /vehicles-rentals/);
});
