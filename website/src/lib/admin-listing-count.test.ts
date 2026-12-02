import assert from "node:assert/strict";
import test from "node:test";
import { adminListingInventory } from "./admin-listing-count.ts";

test("admin listing inventory keeps the full total and the active total", async () => {
  const inventory = await adminListingInventory(async () => ({
    total: { count: 79, error: null },
    active: { count: 79, error: null },
  }));

  assert.deepEqual(inventory, { total: 79, active: 79 });
});

test("a failed listing count stays blank instead of becoming zero", async () => {
  const inventory = await adminListingInventory(async () => ({
    total: { count: null, error: { message: "failed" } },
    active: { count: 79, error: null },
  }));

  assert.deepEqual(inventory, { total: null, active: 79 });
});
