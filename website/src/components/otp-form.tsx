"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { useActionState } from "react";
import { resendConfirmation, verifySignupOtp } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";

const cooldownSeconds = 60;
const attemptLimit = 5;

type State = { error?: string; message?: string; email?: string } | null;

export function OtpForm({ locale, email, sent }: { locale: Locale; email: string; sent: boolean }) {
  const copy = t(locale);
  const [digits, setDigits] = useState(["", "", "", "", "", ""]);
  const [seconds, setSeconds] = useState(sent ? cooldownSeconds : 0);
  const [locked, setLocked] = useState(false);
  const attempts = useRef(0);
  const inputs = useRef<Array<HTMLInputElement | null>>([]);
  const counted = useRef<State>(null);
  const token = digits.join("");
  const [verifyState, verifyAction, verifyPending] = useActionState(
    async (_state: State, formData: FormData) => (await verifySignupOtp(formData)) ?? null,
    null,
  );
  const [resendState, resendAction, resendPending] = useActionState(
    async (_state: State, formData: FormData) => (await resendConfirmation(formData)) ?? null,
    null,
  );

  useEffect(() => {
    if (seconds <= 0) return;
    const timer = window.setTimeout(() => setSeconds((value) => value - 1), 1000);
    return () => window.clearTimeout(timer);
  }, [seconds]);

  useEffect(() => {
    if (!verifyState?.error || counted.current === verifyState) return;
    counted.current = verifyState;
    if (verifyState.error === "otp_expired" || verifyState.error === "otp_used") {
      setLocked(true);
      return;
    }
    if (verifyState.error !== "otp_invalid") return;
    attempts.current += 1;
    if (attempts.current >= attemptLimit) setLocked(true);
  }, [verifyState]);

  useEffect(() => {
    if (resendState?.message !== "resent") return;
    setDigits(["", "", "", "", "", ""]);
    attempts.current = 0;
    setLocked(false);
    setSeconds(cooldownSeconds);
    inputs.current[0]?.focus();
  }, [resendState]);

  function write(index: number, value: string) {
    const incoming = value.replace(/\D/g, "");
    if (!incoming) {
      setDigits((current) => current.map((digit, item) => (item === index ? "" : digit)));
      return;
    }
    const next = [...digits];
    incoming.slice(0, 6 - index).split("").forEach((digit, offset) => {
      next[index + offset] = digit;
    });
    setDigits(next);
    const focusAt = Math.min(index + incoming.length, 5);
    inputs.current[focusAt]?.focus();
  }

  function onKeyDown(index: number, key: string) {
    if (key !== "Backspace" || digits[index]) return;
    if (index === 0) return;
    inputs.current[index - 1]?.focus();
  }

  const blocked = locked || verifyPending || token.length !== 6;
  return (
    <div className="mx-auto max-w-md space-y-4">
      <form action={verifyAction} className="panel space-y-4 p-6">
        <h1 className="text-2xl font-extrabold">{copy.otpTitle}</h1>
        <p className="text-sm leading-6 text-muted">{copy.otpBody}</p>
        {email ? <p className="text-sm font-semibold" dir="ltr">{email}</p> : null}
        <input type="hidden" name="email" value={email} />
        <input type="hidden" name="token" value={token} />
        <fieldset className="space-y-2">
          <legend className="text-sm font-semibold">{copy.otpLabel}</legend>
          <div className="grid grid-cols-6 gap-2" dir="ltr">
            {digits.map((digit, index) => (
              <input
                key={index}
                ref={(node) => {
                  inputs.current[index] = node;
                }}
                value={digit}
                inputMode="numeric"
                autoComplete={index === 0 ? "one-time-code" : "off"}
                aria-label={`${copy.otpLabel} ${index + 1}`}
                maxLength={index === 0 ? 6 : 1}
                disabled={verifyPending || locked}
                className="otp-digit"
                onChange={(event) => write(index, event.target.value)}
                onKeyDown={(event) => onKeyDown(index, event.key)}
                onPaste={(event) => {
                  event.preventDefault();
                  write(index, event.clipboardData.getData("text"));
                }}
              />
            ))}
          </div>
        </fieldset>
        {verifyState?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, verifyState.error)}</p> : null}
        {locked ? <p className="text-sm text-muted">{copy.resendConfirmation}</p> : null}
        <button disabled={blocked} className="btn btn-primary w-full" type="submit">{verifyPending ? "…" : copy.otpVerify}</button>
        <p className="text-sm">
          <Link href={`/auth/register?email=${encodeURIComponent(email)}`} className="font-semibold">{copy.otpChangeEmail}</Link>
        </p>
      </form>
      <form action={resendAction} className="panel space-y-3 p-6">
        <input type="hidden" name="email" value={email} />
        {resendState?.message === "resent" ? <p className="text-sm">{copy.resendSent}</p> : null}
        {resendState?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, resendState.error)}</p> : null}
        <button disabled={resendPending || seconds > 0 || !email} className="btn btn-line w-full" type="submit">
          {resendPending ? "…" : seconds > 0 ? `${copy.otpResendIn} ${seconds} ${copy.seconds}` : copy.resendConfirmation}
        </button>
      </form>
    </div>
  );
}
