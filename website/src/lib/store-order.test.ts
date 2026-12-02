import assert from "node:assert/strict";
import test from "node:test";
import { compareStoresByDisplayOrder, moveStorePosition } from "./store-order.ts";

test("stores sort by display_order, then id, never by name", () => {
  const stores = [
    { id: "b", name: "Amber", display_order: 1 },
    { id: "a", name: "Zebra", display_order: 1 },
    { id: "c", name: "متجر", display_order: 2 },
  ];
  const ordered = [...stores].sort(compareStoresByDisplayOrder);
  assert.deepEqual(
    ordered.map((store) => store.id),
    ["a", "b", "c"],
  );
});

test("moving a store shifts the positions in between", () => {
  const stores = ["a", "b", "c", "d", "e"].map((id) => ({ id }));
  assert.deepEqual(
    moveStorePosition(stores, "e", 2).map((store) => store.id),
    ["a", "e", "b", "c", "d"],
  );
  assert.deepEqual(
    moveStorePosition(stores, "b", 5).map((store) => store.id),
    ["a", "c", "d", "e", "b"],
  );
  assert.equal(moveStorePosition(stores, "c", 3).length, stores.length);
});
