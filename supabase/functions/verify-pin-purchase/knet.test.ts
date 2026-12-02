import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { knetPinDecision } from "./knet.ts";

const listing = "11111111-1111-4111-8111-111111111111";

const captured = {
  paymentId: "knet-1",
  productId: "knet.pin.7d",
  status: "CAPTURED",
  amountFils: 500,
  listingId: listing,
};

Deno.test("a captured KNET payment for the same listing can be applied", () => {
  const decision = knetPinDecision(captured, listing);
  assertEquals(decision.ok, true);
  if (decision.ok) assertEquals(decision.days, 7);
});

Deno.test("a KNET payment that is not captured does not pin", () => {
  const decision = knetPinDecision({ ...captured, status: "PENDING" }, listing);
  assertEquals(decision, { ok: false, reason: "pin_verification_unavailable" });
});

Deno.test("a KNET payment for the wrong amount does not pin", () => {
  const decision = knetPinDecision({ ...captured, amountFils: 1 }, listing);
  assertEquals(decision.ok, false);
});

Deno.test("a KNET payment cannot be applied to another listing", () => {
  const decision = knetPinDecision(captured, "22222222-2222-4222-8222-222222222222");
  assertEquals(decision.ok, false);
});
