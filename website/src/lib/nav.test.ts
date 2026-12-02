import assert from "node:assert/strict";
import test from "node:test";
import { backFallback } from "./nav.ts";

test("category back falls back to the immediate parent", () => {
  assert.equal(backFallback("/categories/real-estate-sale"), "/categories/real-estate");
  assert.equal(
    backFallback("/categories/real-estate-sale", "?sub=real-estate-sale-house"),
    "/categories/real-estate-sale",
  );
  assert.equal(
    backFallback("/categories/real-estate-sale-house"),
    "/categories/real-estate-sale",
  );
  assert.equal(
    backFallback("/categories/electronics-computer-accessories"),
    "/categories/electronics",
  );
  assert.equal(
    backFallback("/categories/electronics-pc-ram"),
    "/categories/electronics-computer-accessories",
  );
  assert.equal(backFallback("/categories/fashion-men"), "/categories/fashion-family");
  assert.equal(backFallback("/categories/fashion-dishdasha"), "/categories/fashion-men");
  assert.equal(backFallback("/categories/vehicles"), "/categories");
  assert.equal(backFallback("/categories/electronics", "?sub=electronics-iphone"), "/categories/electronics");
  assert.equal(backFallback("/listings/abc"), "/");
});
