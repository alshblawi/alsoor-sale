import assert from "node:assert/strict";
import test from "node:test";
import { distanceKm, nearbyPins, type NearbyListing } from "./nearby.ts";

const kuwait: NearbyListing = {
  id: "near",
  title: "Near",
  latitude: 29.34,
  longitude: 48,
  categorySlug: "vehicles-used-cars",
};
const dubai: NearbyListing = {
  id: "far",
  title: "Far",
  latitude: 25.2,
  longitude: 55.27,
  categorySlug: "vehicles",
};
const missing = {
  id: "missing",
  title: "Missing",
  latitude: Number.NaN,
  longitude: 47.9,
  categorySlug: "services",
} as NearbyListing;

test("nearby uses saved coordinates and the selected distance", () => {
  assert.ok(distanceKm(29.3759, 47.9774, 29.34, 48) < 10);
  const origin = { latitude: 29.3759, longitude: 47.9774 };
  assert.deepEqual(
    nearbyPins([kuwait, dubai, missing], origin, 10, "vehicles").map((item) => item.id),
    ["near"],
  );
  assert.deepEqual(
    nearbyPins([kuwait, dubai, missing], origin, 25).map((item) => item.id),
    ["near"],
  );
  assert.equal(nearbyPins([kuwait], null, 25).length, 0);
  assert.deepEqual(
    nearbyPins(
      [{ ...kuwait, title: "Gaming mouse", description: "Razer pad" }],
      origin,
      25,
      undefined,
      "razer",
    ).map((item) => item.id),
    ["near"],
  );
});
