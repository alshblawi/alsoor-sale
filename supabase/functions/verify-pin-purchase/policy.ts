export const pinProducts: Record<string, number> = {
  "com.alsoor.app.pin.7d": 7,
  "com.alsoor.app.pin.14d": 14,
  "com.alsoor.app.pin.30d": 30,
};

export const pinBundleId = "com.alsoor.app";

export type PinDecision =
  | {
      ok: true;
      days: number;
      productId: string;
      transactionId: string;
      environment: "Production" | "Sandbox" | "Xcode";
      listingId: string;
    }
  | { ok: false; reason: string };

type TransactionClaims = {
  bundleId?: unknown;
  productId?: unknown;
  transactionId?: unknown;
  environment?: unknown;
  appAccountToken?: unknown;
};

/// Decides whether a decoded StoreKit transaction may be considered at all.
/// A passing decision still requires Apple's signature check unless the
/// explicit Xcode testing flag is on. Production never enables that flag.
export function pinDecision(
  claims: TransactionClaims,
  listingId: string,
  allowXcode: boolean,
): PinDecision {
  const productId = typeof claims.productId === "string" ? claims.productId : "";
  const days = pinProducts[productId];
  const transactionId = typeof claims.transactionId === "string" ? claims.transactionId.trim() : "";
  const environment = claims.environment;
  const bundleId = typeof claims.bundleId === "string" ? claims.bundleId : "";
  const account = typeof claims.appAccountToken === "string"
    ? claims.appAccountToken.toLowerCase()
    : "";
  if (!days || !transactionId) return { ok: false, reason: "pin_purchase_invalid" };
  if (bundleId !== pinBundleId) return { ok: false, reason: "pin_purchase_invalid" };
  if (account !== listingId.toLowerCase()) return { ok: false, reason: "pin_purchase_invalid" };
  if (environment !== "Production" && environment !== "Sandbox" && environment !== "Xcode") {
    return { ok: false, reason: "pin_purchase_invalid" };
  }
  if (environment === "Xcode" && !allowXcode) {
    return { ok: false, reason: "pin_verification_unavailable" };
  }
  return {
    ok: true,
    days,
    productId,
    transactionId,
    environment,
    listingId,
  };
}

export function allowXcodePins(flag: string | undefined): boolean {
  return flag === "true";
}
