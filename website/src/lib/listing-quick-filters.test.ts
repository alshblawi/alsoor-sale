import assert from "node:assert/strict";
import test from "node:test";
import { listingQuickFilterKeys, listingQuickQuery } from "./listing-quick-filters.ts";

test("real estate listing filters omit the chosen transaction and property type", () => {
  assert.deepEqual(listingQuickFilterKeys("real-estate-sale-house"), [
    "bedrooms",
    "bathrooms",
    "area_sqm",
    "furnished",
  ]);
  assert.deepEqual(listingQuickFilterKeys("real-estate-sale-land"), ["area_sqm"]);
  assert.equal(listingQuickFilterKeys("real-estate-sale").includes("listing_purpose"), false);
  assert.equal(listingQuickFilterKeys("real-estate-sale").includes("property_type"), true);
});

test("electronics and jobs keep their own quick fields", () => {
  assert.deepEqual(listingQuickFilterKeys("electronics-iphone"), ["manufacturer", "model", "storage"]);
  assert.equal(listingQuickFilterKeys("vehicles-used-cars").length, 0);
  const query = listingQuickQuery("real-estate-sale-house", { bedrooms: "3", furnished: "true", area_sqm: "400" });
  assert.equal(query.minimums.bedrooms, 3);
  assert.equal(query.minimums.area_sqm, 400);
  assert.equal(query.attributes.furnished, true);
});
