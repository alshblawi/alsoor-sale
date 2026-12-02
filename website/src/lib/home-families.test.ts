import assert from "node:assert/strict";
import test from "node:test";
import {
  homeKeysetFilter,
  isElectronicsSlug,
  isServicesContractingSlug,
  isVehicleSlug,
  mergeHomeCards,
  retainHomeRows,
} from "./home-families.ts";

test("recommended home listings stay in electronics, including nested leaves", () => {
  assert.equal(isElectronicsSlug("electronics"), true);
  assert.equal(isElectronicsSlug("electronics-iphone"), true);
  assert.equal(isElectronicsSlug("electronics-services"), true);
  assert.equal(isElectronicsSlug("electronics-playstation"), true);
  assert.equal(isElectronicsSlug("games"), true);
  assert.equal(isElectronicsSlug("vehicles"), false);
  assert.equal(isElectronicsSlug("services"), false);
});

test("vehicle home listings include every vehicle child and exclude other families", () => {
  assert.equal(isVehicleSlug("vehicles"), true);
  assert.equal(isVehicleSlug("vehicles-used-cars"), true);
  assert.equal(isVehicleSlug("vehicles-boat-services"), true);
  assert.equal(isVehicleSlug("electronics"), false);
  assert.equal(isVehicleSlug("services-moving"), false);
});

test("homepage pages keep a stable cursor and skip duplicates", () => {
  const id = "06d9dbca-ee55-4fb4-a11e-8f1d87bb2141";
  assert.equal(
    homeKeysetFilter("created_at", { at: "2026-11-21T10:00:00.000Z", id }),
    `created_at.lt."2026-11-21T10:00:00.000Z",and(created_at.eq."2026-11-21T10:00:00.000Z",id.lt.${id})`,
  );
  assert.equal(homeKeysetFilter("pinned_at", { at: "bad,value", id }), null);
  assert.equal(homeKeysetFilter("created_at", { at: "2026-11-21T10:00:00.000Z", id: "nope" }), null);
  const merged = mergeHomeCards(
    [{ id: "a" }, { id: "b" }],
    [{ id: "b" }, { id: "" }, { id: "c" }, { id: "c" }],
  );
  assert.deepEqual(merged.map((item) => item.id), ["a", "b", "c"]);
});

test("a refresh cannot replace loaded homepage cards with an empty list", () => {
  const loaded = [{ id: "pin" }, { id: "car" }, { id: "service" }];
  assert.deepEqual(retainHomeRows(loaded, []), loaded);
  assert.deepEqual(retainHomeRows([], []), []);
  assert.deepEqual(
    retainHomeRows(loaded, [{ id: "car" }, { id: "new" }]).map((item) => item.id),
    ["pin", "car", "service", "new"],
  );
});

test("services and contracting share one home family", () => {
  assert.equal(isServicesContractingSlug("services"), true);
  assert.equal(isServicesContractingSlug("services-cleaning"), true);
  assert.equal(isServicesContractingSlug("contracting"), true);
  assert.equal(isServicesContractingSlug("contracting-plumbing"), true);
  assert.equal(isServicesContractingSlug("electronics-services"), false);
  assert.equal(isServicesContractingSlug("vehicles-services-other"), false);
});
