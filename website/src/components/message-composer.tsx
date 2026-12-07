"use client";

import { useActionState } from "react";
import { sendMessage } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";

export function MessageComposer({ id, locale }: { id: string; locale: Locale }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: { error?: string } | null, formData: FormData) => (await sendMessage(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="space-y-2">
      <div className="flex items-center gap-2">
        <input type="hidden" name="conversation_id" value={id} />
        <label className="sr-only" htmlFor="message-body">{copy.writeMessage}</label>
        <input id="message-body" name="body" dir="auto" required maxLength={4000} className="field h-12 text-start" placeholder={copy.writeMessage} />
        <button disabled={pending} className="btn btn-primary h-12 shrink-0 px-5" type="submit">{pending ? copy.sending : copy.send}</button>
      </div>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
    </form>
  );
}
