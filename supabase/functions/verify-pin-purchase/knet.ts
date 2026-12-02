// A future KNET callback can use this decision before apply_pin_purchase.
// A payment that is not captured, or that does not match the plan amount,
// must not pin a listing. This module does not contact KNET.

export const knetPinPlans: Record<string, { days: number; amountFils: number }> = {
  "knet.pin.7d": { days: 7, amountFils: 500 },
  "knet.pin.14d": { days: 14, amountFils: 1000 },
  "knet.pin.30d": { days: 30, amountFils: 2000 },
};

export type KnetPinDecision =
  | {
    ok: true;
    days: number;
    productId: string;
    paymentId: string;
    listingId: string;
  }
  | { ok: false; reason: string };

type KnetPayment = {
  paymentId?: unknown;
  productId?: unknown;
  status?: unknown;
  amountFils?: unknown;
  listingId?: unknown;
};

export function knetPinDecision(payment: KnetPayment, listingId: string): KnetPinDecision {
  const productId = typeof payment.productId === "string" ? payment.productId : "";
  const plan = knetPinPlans[productId];
  const paymentId = typeof payment.paymentId === "string" ? payment.paymentId.trim() : "";
  const status = typeof payment.status === "string" ? payment.status : "";
  const amount = typeof payment.amountFils === "number" ? payment.amountFils : Number.NaN;
  const paidListing = typeof payment.listingId === "string" ? payment.listingId.toLowerCase() : "";
  if (!plan || !paymentId || paidListing !== listingId.toLowerCase()) {
    return { ok: false, reason: "pin_purchase_invalid" };
  }
  if (status !== "CAPTURED" || amount !== plan.amountFils) {
    return { ok: false, reason: "pin_verification_unavailable" };
  }
  return {
    ok: true,
    days: plan.days,
    productId,
    paymentId,
    listingId,
  };
}
