"use client";

import { useActionState } from "react";
import { saveCompany } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";

export function CompanyForm({
  locale,
}: {
  locale: Locale;
}) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: { error?: string } | null, formData: FormData) => (await saveCompany(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="panel space-y-4 p-5">
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.tradeName}</span>
        <input name="name" required minLength={2} maxLength={120} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.licenseNumber}</span>
        <input name="license" required maxLength={60} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.authority}</span>
        <input name="authority" required maxLength={200} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.expiresOn}</span>
        <input name="expires_on" type="date" required className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.phone}</span>
        <input name="phone" required inputMode="numeric" pattern="[0-9]{8}" maxLength={8} dir="ltr" placeholder="xxxxxxxx" className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.companyEmail}</span>
        <input name="email" type="email" required className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.description}</span>
        <textarea name="description" maxLength={2000} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.licenseNumber}</span>
        <input name="document" type="file" accept="image/jpeg,image/png" className="block w-full text-sm" />
      </label>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary" type="submit">{pending ? copy.saving : copy.save}</button>
    </form>
  );
}
