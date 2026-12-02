"use client";

import { useEffect, useState } from "react";
import { lookupCarBusinessOwner } from "@/app/actions";

export function CarBusinessOwnerField({
  arabic,
  required = false,
}: {
  arabic: boolean;
  required?: boolean;
}) {
  const [name, setName] = useState("");
  const [error, setError] = useState("");
  useEffect(() => {
    if (!required) return;
    const input = document.getElementsByName("owner")[0];
    const form = input instanceof HTMLInputElement ? input.form : null;
    const submit = form?.querySelector("button[type=submit]");
    if (submit instanceof HTMLButtonElement) submit.disabled = true;
  }, [required]);
  const setSubmitEnabled = (form: HTMLFormElement | null, enabled: boolean) => {
    const submit = form?.querySelector("button[type=submit]");
    if (submit instanceof HTMLButtonElement) submit.disabled = !enabled;
  };
  return (
    <div className="space-y-2">
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "رقم المستخدم الظاهر في الملف" : "Owner profile number"}</span>
        <input
          name="owner"
          required={required}
          inputMode="numeric"
          className="field"
          onChange={(event) => {
            setName("");
            setError("");
            setSubmitEnabled(event.currentTarget.form, !required);
          }}
        />
      </label>
      <button
        className="text-sm font-bold"
        type="button"
        onClick={async (event) => {
          const form = event.currentTarget.form;
          const input = form?.elements.namedItem("owner");
          const current = form?.elements.namedItem("id");
          const query = input instanceof HTMLInputElement ? input.value : "";
          const exceptId = current instanceof HTMLInputElement ? current.value : "";
          const result = await lookupCarBusinessOwner(query, exceptId);
          if ("error" in result) {
            setName("");
            setError(arabic ? "رقم المستخدم غير موجود." : "That profile number was not found.");
            setSubmitEnabled(form, true);
            return;
          }
          setName(result.name);
          setError("");
          setSubmitEnabled(form, true);
        }}
      >
        {arabic ? "بحث عن المالك" : "Find owner"}
      </button>
      {name ? <p className="text-sm font-bold">{name}</p> : null}
      {error ? <p className="text-sm text-[var(--danger)]">{error}</p> : null}
    </div>
  );
}
