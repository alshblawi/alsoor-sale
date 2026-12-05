"use client";

import Link from "next/link";
import { useActionState, useState } from "react";
import { completePasswordReset, requestPasswordReset, resendConfirmation, signIn, signUp } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";

type State = { error?: string; message?: string; email?: string } | null;

export function SignInForm({ next, locale, notice }: { next: string; locale: Locale; notice?: string }) {
  const copy = t(locale);
  const noticeText = notice === "confirm" ? copy.confirmEmail : notice === "created" ? copy.accountCreated : notice === "confirmed" ? copy.emailConfirmed : notice === "reset" ? copy.passwordUpdated : "";
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await signIn(formData)) ?? null,
    null,
  );
  const showResend = notice === "confirm" || state?.error === "email_not_confirmed";
  return (
    <div className="mx-auto max-w-md space-y-4">
      <form action={action} className="panel space-y-4 p-6">
        <h1 className="text-2xl font-extrabold">{copy.signIn}</h1>
        {noticeText ? <p className="rounded-xl bg-[var(--media)] px-3 py-2 text-sm">{noticeText}</p> : null}
        <input type="hidden" name="next" value={next} />
        <AuthControl key={state?.email ?? "sign-in-email"} label={copy.emailAddress} name="email" type="email" required defaultValue={state?.email ?? ""} autoComplete="email" placeholder="name@example.com" enterKeyHint="next" invalid={Boolean(state?.error)} />
        <AuthControl label={copy.password} name="password" type="password" required autoComplete="current-password" placeholder="••••••••" enterKeyHint="done" showLabel={copy.showPassword} hideLabel={copy.hidePassword} invalid={Boolean(state?.error)} />
        {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
        <button disabled={pending} className="btn btn-primary w-full" type="submit">{pending ? "…" : copy.signIn}</button>
        <p className="flex flex-wrap justify-between gap-2 text-sm text-muted">
          <Link href="/auth/forgot?method=email" className="font-semibold">{copy.forgotPassword}</Link>
          <Link href="/auth/register?method=email" className="font-semibold">{copy.register}</Link>
        </p>
        {showResend ? (
          <p className="text-sm">
            <Link href={`/auth/verify?email=${encodeURIComponent(state?.email ?? "")}`} className="font-semibold">{copy.otpVerify}</Link>
          </p>
        ) : null}
      </form>
      {showResend ? (
        <div className="panel p-6">
          <ResendConfirmation locale={locale} email={state?.email} />
        </div>
      ) : null}
    </div>
  );
}

export function RegisterForm({
  locale,
  email = "",
}: {
  locale: Locale;
  email?: string;
}) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await signUp(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="panel mx-auto max-w-md space-y-4 p-6">
      <h1 className="text-2xl font-extrabold">{copy.register}</h1>
      <AuthControl label={copy.name} name="name" required autoComplete="name" enterKeyHint="next" />
      <AuthControl label={copy.emailAddress} name="email" type="email" required defaultValue={email} autoComplete="email" placeholder="name@example.com" enterKeyHint="next" />
      <AuthControl label={copy.password} name="password" type="password" required minLength={8} autoComplete="new-password" placeholder="••••••••" enterKeyHint="done" showLabel={copy.showPassword} hideLabel={copy.hidePassword} />
      <label className="auth-field">
        <span className="auth-field-label">{copy.sidebarLanguage}</span>
        <select name="language" defaultValue={locale} className="auth-input">
          <option value="ar">العربية</option>
          <option value="en">English</option>
        </select>
      </label>
      <label className="flex flex-col items-center gap-2 text-sm">
        <span>{copy.legal}</span>
        <input name="legal" type="checkbox" required />
      </label>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary w-full" type="submit">{pending ? "…" : copy.register}</button>
      <p className="text-sm text-muted">
        <Link href="/auth/sign-in" className="font-semibold">{copy.signIn}</Link>
      </p>
    </form>
  );
}

export function ForgotPasswordForm({ locale }: { locale: Locale }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await requestPasswordReset(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="panel mx-auto max-w-md space-y-4 p-6">
      <h1 className="text-2xl font-extrabold">{copy.resetPassword}</h1>
      <AuthControl label={copy.emailAddress} name="email" type="email" required defaultValue={state?.email ?? ""} autoComplete="email" placeholder="name@example.com" enterKeyHint="done" invalid={Boolean(state?.error)} />
      {state?.message === "reset_sent" ? <p className="text-sm">{copy.resetSent}</p> : null}
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary w-full" type="submit">{pending ? copy.sending : copy.resetPassword}</button>
      <p className="text-sm text-muted">
        <Link href="/auth/sign-in" className="font-semibold">{copy.signIn}</Link>
      </p>
    </form>
  );
}

export function ResetPasswordForm({ locale, tokenHash }: { locale: Locale; tokenHash: string }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await completePasswordReset(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="space-y-4">
      <input type="hidden" name="token_hash" value={tokenHash} />
      <AuthControl label={copy.newPassword} name="password" type="password" required minLength={8} autoComplete="new-password" placeholder="••••••••" enterKeyHint="done" showLabel={copy.showPassword} hideLabel={copy.hidePassword} invalid={Boolean(state?.error)} />
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary w-full" type="submit">{pending ? copy.saving : copy.resetPassword}</button>
    </form>
  );
}

export function ResendConfirmation({ locale, email = "" }: { locale: Locale; email?: string }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await resendConfirmation(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="space-y-3">
      <AuthControl label={copy.emailAddress} name="email" type="email" required defaultValue={email} autoComplete="email" placeholder="name@example.com" enterKeyHint="done" invalid={Boolean(state?.error)} />
      {state?.message === "resent" ? <p className="text-sm">{copy.resendSent}</p> : null}
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-line w-full" type="submit">{pending ? "…" : copy.resendConfirmation}</button>
    </form>
  );
}

function AuthControl({
  label,
  name,
  type = "text",
  autoComplete,
  defaultValue,
  placeholder,
  required,
  minLength,
  enterKeyHint,
  invalid = false,
  showLabel,
  hideLabel,
}: {
  label: string;
  name: string;
  type?: "text" | "email" | "password";
  autoComplete?: string;
  defaultValue?: string;
  placeholder?: string;
  required?: boolean;
  minLength?: number;
  enterKeyHint?: "next" | "done";
  invalid?: boolean;
  showLabel?: string;
  hideLabel?: string;
}) {
  const [shown, setShown] = useState(false);
  const password = type === "password";
  const email = type === "email";
  return (
    <label className="auth-field">
      <span className="auth-field-label">{label}</span>
      <span className="auth-field-box">
        <input
          className="auth-input"
          name={name}
          type={password && shown ? "text" : type}
          required={required}
          minLength={minLength}
          defaultValue={defaultValue}
          placeholder={placeholder}
          autoComplete={autoComplete}
          autoCapitalize={email || password ? "none" : undefined}
          autoCorrect={email || password ? "off" : undefined}
          spellCheck={email || password ? false : undefined}
          inputMode={email ? "email" : undefined}
          enterKeyHint={enterKeyHint}
          dir={email ? "ltr" : undefined}
          aria-invalid={invalid || undefined}
          data-invalid={invalid ? "true" : undefined}
        />
        {password ? (
          <button
            className="auth-reveal"
            type="button"
            aria-pressed={shown}
            aria-label={shown ? hideLabel : showLabel}
            onClick={() => setShown((value) => !value)}
          >
            {shown ? <EyeOffIcon /> : <EyeIcon />}
          </button>
        ) : null}
      </span>
    </label>
  );
}

function EyeIcon() {
  return (
    <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M2.5 12S6 6.5 12 6.5 21.5 12 21.5 12 18 17.5 12 17.5 2.5 12 2.5 12Z" stroke="currentColor" strokeWidth="1.8" />
      <circle cx="12" cy="12" r="2.6" stroke="currentColor" strokeWidth="1.8" />
    </svg>
  );
}

function EyeOffIcon() {
  return (
    <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M4 5.5 19 19" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
      <path d="M9.2 6.9A9 9 0 0 1 12 6.5c6 0 9.5 5.5 9.5 5.5a16 16 0 0 1-3.2 3.6M6.1 8.2C3.8 9.8 2.5 12 2.5 12S6 17.5 12 17.5c1.1 0 2.1-.2 3-.6" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
    </svg>
  );
}
