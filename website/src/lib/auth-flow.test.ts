import assert from "node:assert/strict";
import test from "node:test";
import {
  confirmAttempt,
  confirmationPlan,
  confirmationResult,
  signupOtpCode,
  signupOtpFailure,
  signInDecision,
  verifiedLocation,
} from "./auth-flow.ts";

test("a valid token_hash link is verified once", () => {
  const plan = confirmationPlan(new URLSearchParams("token_hash=abc&type=signup&code=ignored"));
  assert.deepEqual(plan, { action: "verify_otp", tokenHash: "abc", type: "signup" });
  assert.equal(confirmationResult(plan, null), "success");
  assert.equal(verifiedLocation("success"), "/auth/verified");
});

test("a valid PKCE code is exchanged once", () => {
  const plan = confirmationPlan(new URLSearchParams("code=pkce-code"));
  assert.deepEqual(plan, { action: "exchange_code", code: "pkce-code" });
  assert.equal(confirmationResult(plan, null), "success");
});

test("an expired confirmation link is not verified again", () => {
  const plan = confirmationPlan(new URLSearchParams("error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid+or+has+expired"));
  assert.equal(plan.action, "fail");
  assert.equal(confirmationResult(plan, null), "expired");
  assert.equal(
    confirmationResult(
      { action: "verify_otp", tokenHash: "old", type: "signup" },
      { code: "otp_expired", message: "Email link is invalid or has expired" },
    ),
    "expired",
  );
  assert.equal(verifiedLocation("expired"), "/auth/verified?status=expired");
});

test("a reused confirmation link is rejected once", () => {
  const plan = confirmationPlan(new URLSearchParams("token_hash=used&type=signup"));
  assert.equal(
    confirmationResult(plan, { code: "otp_expired", message: "Token has already been used" }),
    "reused",
  );
  assert.equal(
    confirmationResult(
      { action: "exchange_code", code: "used" },
      { code: "flow_state_expired", message: "Flow state has expired" },
    ),
    "reused",
  );
  assert.equal(verifiedLocation("reused"), "/auth/verified?status=reused");
});

test("an invalid confirmation link has nothing to verify", () => {
  assert.deepEqual(confirmationPlan(new URLSearchParams("")), { action: "fail", reason: "invalid" });
  assert.deepEqual(confirmationPlan(new URLSearchParams("token_hash=abc&type=nope")), {
    action: "fail",
    reason: "invalid",
  });
  assert.equal(
    confirmationResult(
      { action: "exchange_code", code: "bad" },
      { code: "validation_failed", message: "Invalid token" },
    ),
    "invalid",
  );
});

test("GET and HEAD leave a signup token unused until POST", () => {
  const params = new URLSearchParams("token_hash=live-token&type=signup");
  assert.deepEqual(confirmAttempt("GET", params), { kind: "preview" });
  assert.deepEqual(confirmAttempt("HEAD", params), { kind: "preview" });
  assert.deepEqual(confirmAttempt("POST", params), {
    action: "verify_otp",
    tokenHash: "live-token",
    type: "signup",
  });
  assert.deepEqual(confirmAttempt("POST", new URLSearchParams("token_hash=reset&type=recovery")), {
    kind: "recovery",
  });
  assert.deepEqual(confirmAttempt("POST", new URLSearchParams("code=pkce-code")), {
    action: "fail",
    reason: "invalid",
  });
});

test("a signup code is six digits and nothing else", () => {
  assert.equal(signupOtpCode("123456"), "123456");
  assert.equal(signupOtpCode("12 34-56"), "123456");
  assert.equal(signupOtpCode("12345"), null);
  assert.equal(signupOtpCode("1234567"), null);
});

test("signup verification distinguishes a wrong, expired, and used code", () => {
  assert.equal(signupOtpFailure({ code: "otp_expired", message: "Token has expired or is invalid" }), "otp_expired");
  assert.equal(signupOtpFailure({ message: "Failed to fetch" }), "connection_failed");
  assert.equal(signupOtpFailure({ code: "otp_expired", message: "Token has expired" }), "otp_expired");
  assert.equal(signupOtpFailure({ code: "otp_expired", message: "Token has already been used" }), "otp_used");
  assert.equal(signupOtpFailure({ code: "over_request_rate_limit", message: "Too many requests" }), "rate_limited");
});

test("a confirmed account can sign in and an unconfirmed account cannot", () => {
  assert.deepEqual(signInDecision(null), { status: "success" });
  assert.deepEqual(signInDecision({ code: "email_not_confirmed", message: "Email not confirmed" }), {
    status: "unconfirmed",
    error: "email_not_confirmed",
  });
  assert.deepEqual(signInDecision({ message: "Invalid login credentials" }), {
    status: "invalid",
    error: "invalid_credentials",
  });
  assert.deepEqual(signInDecision({ message: "TypeError: fetch failed" }), {
    status: "error",
    error: "connection_failed",
  });
});
