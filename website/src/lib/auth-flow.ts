import type { EmailOtpType } from "@supabase/supabase-js";

const otpTypes = new Set<EmailOtpType>([
  "signup",
  "invite",
  "magiclink",
  "recovery",
  "email_change",
  "email",
]);

export type ConfirmationReason = "expired" | "reused" | "invalid";

export type ConfirmationPlan =
  | { action: "verify_otp"; tokenHash: string; type: EmailOtpType }
  | { action: "exchange_code"; code: string }
  | { action: "fail"; reason: ConfirmationReason };

export type ConfirmationStatus = "success" | ConfirmationReason;

type AuthError = { code?: string | null; message?: string | null } | null;

function read(params: URLSearchParams, name: string) {
  const value = params.get(name)?.trim();
  return value ? value : null;
}

export function isEmailOtpType(value: string): value is EmailOtpType {
  return otpTypes.has(value as EmailOtpType);
}

/** One confirmation attempt. A link is never both exchanged and verified. */
export function confirmationPlan(params: URLSearchParams): ConfirmationPlan {
  const providerError = read(params, "error") || read(params, "error_code");
  if (providerError) {
    return {
      action: "fail",
      reason: confirmationFailure({
        code: read(params, "error_code"),
        message: read(params, "error_description") || read(params, "error"),
      }),
    };
  }

  const tokenHash = read(params, "token_hash");
  if (tokenHash) {
    const type = read(params, "type");
    if (!type || !isEmailOtpType(type)) return { action: "fail", reason: "invalid" };
    return { action: "verify_otp", tokenHash, type };
  }

  const code = read(params, "code");
  if (code) return { action: "exchange_code", code };
  return { action: "fail", reason: "invalid" };
}

export function confirmationFailure(error: AuthError): ConfirmationReason {
  const code = (error?.code ?? "").toLowerCase();
  const message = (error?.message ?? "").toLowerCase();
  if (
    code === "flow_state_expired" ||
    code === "flow_state_not_found" ||
    /already (been )?used|reused|already consumed/.test(message)
  ) {
    return "reused";
  }
  if (code === "otp_expired" || message.includes("expired")) return "expired";
  return "invalid";
}

export function confirmationResult(plan: ConfirmationPlan, error: AuthError): ConfirmationStatus {
  if (plan.action === "fail") return plan.reason;
  if (!error) return "success";
  return confirmationFailure(error);
}

export function verifiedLocation(status: ConfirmationStatus) {
  return status === "success" ? "/auth/verified" : `/auth/verified?status=${status}`;
}

export type ConfirmAttempt =
  | { kind: "preview" }
  | { kind: "recovery" }
  | ConfirmationPlan;

/** Email scanners call GET and HEAD. Only an explicit POST may use the token. */
export function confirmAttempt(method: string, params: URLSearchParams): ConfirmAttempt {
  if (method.toUpperCase() !== "POST") return { kind: "preview" };
  const type = params.get("type")?.trim().toLowerCase() ?? "";
  if (type === "recovery") return { kind: "recovery" };
  const plan = confirmationPlan(params);
  if (plan.action !== "verify_otp") return { action: "fail", reason: "invalid" };
  if (plan.type !== "signup" && plan.type !== "email") return { action: "fail", reason: "invalid" };
  return plan;
}

export type SignupOtpError = "otp_invalid" | "otp_expired" | "otp_used" | "rate_limited" | "connection_failed";

/** Maps a signup `verifyOtp` failure without treating a wrong code as success. */
export function signupOtpFailure(error: AuthError): SignupOtpError {
  const code = (error?.code ?? "").toLowerCase();
  const message = (error?.message ?? "").toLowerCase();
  if (code.includes("rate") || /rate limit|too many/.test(message)) return "rate_limited";
  if (/fetch failed|failed to fetch|network|econn|timed out|timeout|socket/i.test(message)) {
    return "connection_failed";
  }
  if (/already (been )?used|reused|already consumed/.test(message)) return "otp_used";
  if (code === "otp_expired" || code === "flow_state_expired" || message.includes("expired")) return "otp_expired";
  if (message.includes("invalid")) return "otp_invalid";
  return "otp_invalid";
}

/** Six numeric digits, or null when the entry cannot be verified. */
export function signupOtpCode(value: string) {
  const digits = value.replace(/\D/g, "");
  return /^\d{6}$/.test(digits) ? digits : null;
}

export function signInDecision(error: AuthError) {
  if (!error) return { status: "success" as const };
  const code = (error.code ?? "").toLowerCase();
  const message = error.message ?? "";
  if (code === "email_not_confirmed" || /email not confirmed/i.test(message)) {
    return { status: "unconfirmed" as const, error: "email_not_confirmed" };
  }
  if (code === "invalid_credentials" || /invalid login credentials/i.test(message)) {
    return { status: "invalid" as const, error: "invalid_credentials" };
  }
  if (/fetch failed|failed to fetch|network|econn|timed out|timeout|socket/i.test(message)) {
    return { status: "error" as const, error: "connection_failed" };
  }
  return { status: "error" as const, error: message || "connection_failed" };
}
