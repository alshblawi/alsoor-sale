import assert from "node:assert/strict";
import test from "node:test";
import { signupStampDecision, verifyAppAttest } from "./policy.ts";

const fresh = {
  challengeFresh: true,
  attestationValid: true,
  keyBoundToOtherUser: false,
  alreadyStamped: false,
};

test("a verified fresh attestation stamps once", () => {
  assert.deepEqual(signupStampDecision(fresh), { stamp: true, reason: "verified" });
  assert.equal(
    signupStampDecision({ ...fresh, alreadyStamped: true }).stamp,
    false,
  );
});

test("website metadata, forged metadata, and missing proof do not stamp", () => {
  for (const channel of ["website", "flutter", "ios"]) {
    assert.equal(
      signupStampDecision({ ...fresh, metadataChannel: channel }).reason,
      "untrusted_metadata",
    );
  }
  assert.equal(
    signupStampDecision({ ...fresh, attestationValid: false }).reason,
    "attestation_unavailable",
  );
  assert.equal(verifyAppAttest({ attestation: "forged", keyId: "k", challenge: "ab" }).valid, false);
});

test("replayed challenges and reused keys do not stamp", () => {
  assert.equal(
    signupStampDecision({ ...fresh, challengeFresh: false }).reason,
    "invalid_challenge",
  );
  assert.equal(
    signupStampDecision({ ...fresh, keyBoundToOtherUser: true }).reason,
    "key_reused",
  );
});

test("two consumers of one challenge produce one stamp", () => {
  let used = false;
  const results = [0, 1].map(() => {
    const freshChallenge = !used;
    used = true;
    return signupStampDecision({ ...fresh, challengeFresh: freshChallenge }).stamp;
  });
  assert.deepEqual(results, [true, false]);
});
