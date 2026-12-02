import assert from "node:assert/strict";
import test from "node:test";
import { placeQuickMenu, vehicleAttributeQuery, vehicleQuickYears, vehicleYear } from "./vehicle-filters.ts";

test("manufacturing years run from 2027 down to 1900", () => {
  const years = vehicleQuickYears();
  assert.equal(years[0], 2027);
  assert.equal(years.at(-1), 1900);
  assert.equal(years.length, 2027 - 1900 + 1);
  assert.equal(vehicleYear("2020"), 2020);
  assert.equal(vehicleYear("1899"), null);
  assert.equal(vehicleYear("2028"), null);
});

test("quick menus stay inside the screen in both directions", () => {
  const rtl = placeQuickMenu({
    trigger: { left: 300, right: 430, top: 80, bottom: 116 },
    viewport: { width: 440, height: 956 },
    rtl: true,
  });
  assert.ok(rtl.left >= 12);
  assert.ok(rtl.left + rtl.width <= 428);
  assert.ok(rtl.top >= 12);
  assert.ok(rtl.top + rtl.maxHeight <= 956);
  const low = placeQuickMenu({
    trigger: { left: 8, right: 140, top: 520, bottom: 556 },
    viewport: { width: 320, height: 568 },
    rtl: false,
  });
  assert.equal(low.above, true);
  assert.ok(low.top >= 12);
  assert.ok(low.top + low.maxHeight <= 524);
});

test("brand, model, and year combine as stored listing attributes", () => {
  const query = vehicleAttributeQuery({ make: "toyota", model: "land-cruiser", year: "2020" }, 2020);
  assert.deepEqual(query, { make: "toyota", model: "land-cruiser", year: 2020 });
});
