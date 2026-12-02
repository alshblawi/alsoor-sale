import assert from "node:assert/strict";
import test from "node:test";
import { activeLeafSubcategories, simulatedCategorySlug, type CategoryNode } from "./leaf-categories.ts";

const rows: CategoryNode[] = [
  { id: "vehicles", slug: "vehicles", parent_id: null, is_active: true },
  { id: "cars", slug: "vehicles-cars", parent_id: "vehicles", is_active: true },
  { id: "new", slug: "vehicles-new-cars", parent_id: "cars", is_active: true },
  { id: "stores", slug: "digital-stores", parent_id: null, is_active: true },
  { id: "store-child", slug: "digital-stores-one", parent_id: "stores", is_active: true },
  { id: "hidden", slug: "vehicles-hidden", parent_id: "vehicles", is_active: false },
];

test("only active marketplace leaves are generation targets", () => {
  const leaves = activeLeafSubcategories(rows).map((row) => row.slug);
  assert.deepEqual(leaves, ["vehicles-new-cars"]);
});

test("a leaf slug is accepted and a parent label is not a free-form value", () => {
  assert.equal(simulatedCategorySlug("electronics-pc-keyboards"), "electronics-pc-keyboards");
  assert.equal(simulatedCategorySlug("Electronics"), "");
  assert.equal(simulatedCategorySlug("vehicles cars"), "");
});
