import type { FormEvent } from "react";
import { t, type Locale } from "@/lib/i18n";

export function FieldRequirement({ required, locale }: { required: boolean; locale: Locale }) {
  const copy = t(locale);
  return (
    <span className={`shrink-0 text-[11px] font-bold leading-none ${required ? "text-[#EF4444]" : "font-semibold text-muted"}`}>
      {required ? copy.requiredMark : copy.optionalMark}
    </span>
  );
}

export function fieldMessage(message: string) {
  return {
    onInvalid: (event: FormEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>) => {
      event.currentTarget.setCustomValidity(message);
    },
    onInput: (event: FormEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>) => {
      event.currentTarget.setCustomValidity("");
    },
  };
}
