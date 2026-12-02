"use client";

import { useActionState } from "react";
import { submitVerification } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";

export function VerificationForm({ locale, status }: { locale: Locale; status?: string | null }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: { error?: string } | null, formData: FormData) => (await submitVerification(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="panel space-y-4 p-5">
      {status ? <p className="rounded-xl bg-[var(--media)] px-3 py-2 text-sm">{status}</p> : null}
      <label className="flex items-start gap-3 text-sm">
        <input name="consent" type="checkbox" required className="mt-1" />
        <span>{copy.verificationConsent}</span>
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.identityPhoto}</span>
        <input name="identity" type="file" accept="image/jpeg,image/png,image/webp" required className="block w-full text-sm" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.selfiePhoto}</span>
        <input name="selfie" type="file" accept="image/jpeg,image/png,image/webp" required className="block w-full text-sm" />
      </label>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary" type="submit">{pending ? copy.sending : copy.submitVerification}</button>
    </form>
  );
}
