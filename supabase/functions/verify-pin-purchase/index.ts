// Apple and KNET payments are paused. The handler returns before any receipt
// is verified and before a listing can be pinned. The verification below is
// not reached. ALLOW_XCODE_PIN_IAP must stay unset in production.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { allowXcodePins, pinDecision } from "./policy.ts";

Deno.serve(async (request) => {
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  // Apple and KNET are paused. Do not verify a receipt or pin a listing.
  return json({ pinned: false, reason: "pin_payments_paused" }, 503);
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const authorization = request.headers.get("Authorization") ?? "";
  if (!supabaseUrl || !anonKey || !serviceKey || !authorization.startsWith("Bearer ")) {
    return json({ pinned: false, reason: "pin_verification_unavailable" }, 503);
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const userResult = await userClient.auth.getUser();
  const userId = userResult.data.user?.id;
  if (!userId) return json({ pinned: false, reason: "forbidden" }, 401);

  let body: Record<string, unknown> = {};
  try {
    const parsed = await request.json();
    if (parsed && typeof parsed === "object") body = parsed as Record<string, unknown>;
  } catch {
    return json({ pinned: false, reason: "pin_purchase_invalid" }, 400);
  }
  const listingId = typeof body.listing_id === "string" ? body.listing_id : "";
  const signedTransaction = typeof body.signed_transaction === "string"
    ? body.signed_transaction
    : "";
  const claims = decodeClaims(signedTransaction);
  if (!claims) return json({ pinned: false, reason: "pin_purchase_invalid" }, 400);

  const decision = pinDecision(claims, listingId, allowXcodePins(Deno.env.get("ALLOW_XCODE_PIN_IAP")));
  if (!decision.ok) {
    const status = decision.reason === "pin_verification_unavailable" ? 503 : 400;
    return json({ pinned: false, reason: decision.reason }, status);
  }

  if (decision.environment !== "Xcode") {
    const confirmed = await appleConfirms(decision, signedTransaction);
    if (!confirmed) return json({ pinned: false, reason: "pin_verification_unavailable" }, 503);
  }

  const admin = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const applied = await admin.rpc("apply_pin_purchase", {
    p_owner_id: userId,
    p_listing_id: decision.listingId,
    p_product_id: decision.productId,
    p_transaction_id: decision.transactionId,
    p_environment: decision.environment,
    p_days: decision.days,
  });
  if (applied.error) {
    return json({ pinned: false, reason: applied.error.message || "pin_purchase_invalid" }, 409);
  }
  return json({ pinned: true, result: applied.data }, 200);
});

function decodeClaims(jws: string): Record<string, unknown> | null {
  const parts = jws.split(".");
  if (parts.length !== 3 || parts.some((part) => part.length === 0)) return null;
  try {
    const json = JSON.parse(decodeBase64Url(parts[1]));
    return json && typeof json === "object" ? json as Record<string, unknown> : null;
  } catch {
    return null;
  }
}

function decodeBase64Url(value: string): string {
  const padded = value.replaceAll("-", "+").replaceAll("_", "/")
    + "=".repeat((4 - (value.length % 4)) % 4);
  return atob(padded);
}

/// Asks Apple for the transaction. Without the App Store Server API key this
/// returns false, so a client-supplied payload never pins a listing.
async function appleConfirms(
  decision: Extract<ReturnType<typeof pinDecision>, { ok: true }>,
  signedTransaction: string,
): Promise<boolean> {
  const issuer = Deno.env.get("APPLE_IAP_ISSUER_ID") ?? "";
  const keyId = Deno.env.get("APPLE_IAP_KEY_ID") ?? "";
  const privateKey = Deno.env.get("APPLE_IAP_PRIVATE_KEY") ?? "";
  if (!issuer || !keyId || !privateKey || !signedTransaction.includes(".")) return false;
  const host = decision.environment === "Sandbox"
    ? "https://api.storekit-sandbox.itunes.apple.com"
    : "https://api.storekit.itunes.apple.com";
  try {
    const token = await appleJwt(issuer, keyId, privateKey);
    const response = await fetch(
      `${host}/inApps/v1/transactions/${encodeURIComponent(decision.transactionId)}`,
      { headers: { Authorization: `Bearer ${token}` } },
    );
    if (!response.ok) return false;
    const payload = await response.json();
    const appleClaims = decodeClaims(
      typeof payload?.signedTransactionInfo === "string" ? payload.signedTransactionInfo : "",
    );
    if (!appleClaims) return false;
    const confirmed = pinDecision(appleClaims, decision.listingId, false);
    return confirmed.ok
      && confirmed.transactionId === decision.transactionId
      && confirmed.productId === decision.productId
      && confirmed.environment === decision.environment;
  } catch {
    return false;
  }
}

async function appleJwt(issuer: string, keyId: string, pkcs8: string): Promise<string> {
  const header = { alg: "ES256", kid: keyId, typ: "JWT" };
  const now = Math.floor(Date.now() / 1000);
  const claims = {
    iss: issuer,
    iat: now,
    exp: now + 300,
    aud: "appstoreconnect-v1",
    bid: "com.alsoor.app",
  };
  const encoded = `${base64Url(JSON.stringify(header))}.${base64Url(JSON.stringify(claims))}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(pkcs8),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    new TextEncoder().encode(encoded),
  );
  return `${encoded}.${base64UrlBytes(new Uint8Array(signature))}`;
}

function pemToBytes(pem: string): ArrayBuffer {
  const body = pem.replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const binary = atob(body);
  const bytes = new Uint8Array(binary.length);
  for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
  return bytes.buffer;
}

function base64Url(value: string): string {
  return base64UrlBytes(new TextEncoder().encode(value));
}

function base64UrlBytes(bytes: Uint8Array): string {
  let text = "";
  for (const byte of bytes) text += String.fromCharCode(byte);
  return btoa(text).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}
