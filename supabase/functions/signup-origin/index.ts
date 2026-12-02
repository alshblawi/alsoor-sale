// Stamps a Flutter signup only after Apple App Attest verification.
// SUPABASE_SERVICE_ROLE_KEY stays in the function environment. The app and
// the website never receive it. This file is not deployed by itself.
//
// The verifier refuses every attestation until a complete Apple certificate
// check exists. Client signup_channel values are ignored.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { signupStampDecision, verifyAppAttest } from "./policy.ts";

Deno.serve(async (request) => {
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const authorization = request.headers.get("Authorization") ?? "";
  if (!supabaseUrl || !anonKey || !serviceKey || !authorization.startsWith("Bearer ")) {
    return json({ counted: false, reason: "attestation_unavailable" }, 503);
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const userResult = await userClient.auth.getUser();
  const userId = userResult.data.user?.id;
  if (!userId) return json({ counted: false, reason: "forbidden" }, 401);

  let body: Record<string, unknown> = {};
  try {
    const parsed = await request.json();
    if (parsed && typeof parsed === "object") body = parsed as Record<string, unknown>;
  } catch {
    return json({ counted: false, reason: "invalid_challenge" }, 400);
  }
  const metadataChannel = typeof body.signup_channel === "string" ? body.signup_channel : "";
  const admin = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  if (body.action === "challenge") {
    if (metadataChannel) return json({ counted: false, reason: "untrusted_metadata" }, 400);
    const issued = await admin.rpc("issue_signup_attest_challenge", { p_user: userId });
    if (issued.error || !issued.data) {
      return json({ counted: false, reason: "attestation_unavailable" }, 503);
    }
    return json(issued.data, 200);
  }

  if (body.action !== "attest") {
    return json({ counted: false, reason: "invalid_challenge" }, 400);
  }

  const challengeId = typeof body.challengeId === "string" ? body.challengeId : "";
  const keyId = typeof body.keyId === "string" ? body.keyId : "";
  const attestation = typeof body.attestation === "string" ? body.attestation : "";
  const proof = verifyAppAttest({ keyId, attestation, challenge: challengeId });
  if (metadataChannel || !proof.valid) {
    const decision = signupStampDecision({
      metadataChannel,
      challengeFresh: true,
      attestationValid: proof.valid,
      keyBoundToOtherUser: false,
      alreadyStamped: false,
    });
    return json({ counted: false, reason: decision.reason }, 200);
  }
  const consumed = await admin.rpc("consume_signup_attest_challenge", {
    p_user: userId,
    p_challenge_id: challengeId,
  });
  let keyBoundToOtherUser = false;
  if (consumed.data === true && keyId) {
    const bound = await admin.rpc("bind_signup_attest_key", {
      p_user: userId,
      p_key_id: keyId,
    });
    keyBoundToOtherUser = Boolean(bound.error) || bound.data === "other_user";
  }
  const decision = signupStampDecision({
    metadataChannel,
    challengeFresh: consumed.data === true,
    attestationValid: proof.valid,
    keyBoundToOtherUser,
    alreadyStamped: false,
  });
  if (!decision.stamp) return json({ counted: false, reason: decision.reason }, 200);

  const stamped = await admin.rpc("stamp_signup_origin", {
    p_user: userId,
    p_channel: "flutter",
  });
  if (stamped.error) return json({ counted: false, reason: "attestation_unavailable" }, 503);
  return json({ counted: true, reason: "verified" }, 200);
});

function json(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}
