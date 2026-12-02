export type SignupStampInput = {
  metadataChannel?: string;
  challengeFresh: boolean;
  attestationValid: boolean;
  keyBoundToOtherUser: boolean;
  alreadyStamped: boolean;
};

export type SignupStampDecision = {
  stamp: boolean;
  reason: string;
};

/// A Flutter signup is counted only after a fresh, server-checked attestation
/// for this account. Client metadata, a replayed challenge, a reused key,
/// and a second confirmation never produce another stamp.
export function signupStampDecision(input: SignupStampInput): SignupStampDecision {
  if (input.metadataChannel) {
    return { stamp: false, reason: "untrusted_metadata" };
  }
  if (!input.challengeFresh) {
    return { stamp: false, reason: "invalid_challenge" };
  }
  if (!input.attestationValid) {
    return { stamp: false, reason: "attestation_unavailable" };
  }
  if (input.keyBoundToOtherUser) {
    return { stamp: false, reason: "key_reused" };
  }
  if (input.alreadyStamped) {
    return { stamp: false, reason: "already_counted" };
  }
  return { stamp: true, reason: "verified" };
}

/// Apple App Attest verification is not available in this build.
///
/// The App Attest entitlement is absent, the Simulator cannot create a
/// proof, and Apple's attestation root was not available to embed. A
/// present or forged payload is rejected. There is no fallback that treats
/// a client flag as a Flutter signup.
export function verifyAppAttest(_input: {
  keyId?: string;
  attestation?: string;
  challenge?: string;
}): { valid: boolean; reason: string } {
  return { valid: false, reason: "attestation_unavailable" };
}
