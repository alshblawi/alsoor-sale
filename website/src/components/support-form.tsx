"use client";

import { useActionState } from "react";
import { openSupportTicket, replySupportTicket } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";

type State = { error?: string } | null;

const categories = ["technical", "account", "listing", "chat", "company", "jobs", "safety", "other"] as const;

export function SupportForm({ locale, department }: { locale: Locale; department?: string }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await openSupportTicket(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="panel space-y-4 p-5">
      {department === "administration" ? <input type="hidden" name="department" value="administration" /> : null}
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.supportSubject}</span>
        <input name="subject" required minLength={3} maxLength={150} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.categories}</span>
        <select name="category" defaultValue={department === "administration" ? "other" : "technical"} className="field">
          {categories.map((category) => (
            <option key={category} value={category}>{copy.ticketCategory[category]}</option>
          ))}
        </select>
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.supportMessage}</span>
        <textarea name="body" required minLength={1} maxLength={5000} className="field" />
      </label>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary" type="submit">{pending ? copy.sending : copy.supportSend}</button>
    </form>
  );
}

export function SupportReplyForm({ locale, ticketId }: { locale: Locale; ticketId: string }) {
  const copy = t(locale);
  const [state, action, pending] = useActionState(
    async (_state: State, formData: FormData) => (await replySupportTicket(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="space-y-3">
      <input type="hidden" name="ticket_id" value={ticketId} />
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.supportReply}</span>
        <textarea name="body" required maxLength={5000} className="field" />
      </label>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary" type="submit">{pending ? copy.sending : copy.send}</button>
    </form>
  );
}
