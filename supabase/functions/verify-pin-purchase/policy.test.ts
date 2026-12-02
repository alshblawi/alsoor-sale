import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { allowXcodePins, pinDecision } from "./policy.ts";

const listing = "11111111-1111-4111-8111-111111111111";

const base = {
  bundleId: "com.alsoor.app",
  productId: "com.alsoor.app.pin.7d",
  transactionId: "tx-1",
  environment: "Sandbox",
  appAccountToken: listing,
};

Deno.test("a sandbox transaction for the same listing can proceed to Apple verification", () => {
  const decision = pinDecision(base, listing, false);
  assertEquals(decision.ok, true);
});

Deno.test("production does not accept a local StoreKit transaction", () => {
  const decision = pinDecision({ ...base, environment: "Xcode" }, listing, false);
  assertEquals(decision, { ok: false, reason: "pin_verification_unavailable" });
  assertEquals(allowXcodePins(undefined), false);
  assertEquals(allowXcodePins("false"), false);
});

Deno.test("a transaction cannot be applied to a different listing", () => {
  const decision = pinDecision(base, "22222222-2222-4222-8222-222222222222", false);
  assertEquals(decision.ok, false);
});

Deno.test("an unknown product is rejected", () => {
  const decision = pinDecision({ ...base, productId: "com.alsoor.app.pin.1d" }, listing, false);
  assertEquals(decision.ok, false);
});
