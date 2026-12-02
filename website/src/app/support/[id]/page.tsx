import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { publicRedirect } from "@/lib/public-redirect";
import { SupportReplyForm } from "@/components/support-form";
import { formatWhen } from "@/lib/format";
import { labelFrom, t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export const metadata: Metadata = {
  robots: { index: false, follow: false },
  title: "دعم السور",
};

export default async function SupportTicketPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await publicRedirect(`/auth/sign-in?next=/support/${id}`);
    return null;
  }
  const { data: ticket } = await supabase
    .from("support_tickets")
    .select("id, subject, status, category")
    .eq("id", id)
    .maybeSingle();
  if (!ticket) notFound();
  const { data: messages, error } = await supabase
    .from("support_messages")
    .select("id, body, is_staff, created_at")
    .eq("ticket_id", id)
    .order("created_at", { ascending: true });
  return (
    <section className="mx-auto max-w-2xl space-y-5">
      <Link href="/support" className="text-sm font-semibold text-muted">{copy.support}</Link>
      <header className="space-y-1">
        <h1 className="text-3xl font-extrabold">{ticket.subject as string}</h1>
        <p className="text-sm text-muted">
          {labelFrom(copy.ticketCategory as Record<string, string>, String(ticket.category))}
          {" · "}
          {labelFrom(copy.ticketStatus as Record<string, string>, String(ticket.status))}
        </p>
      </header>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      <ol className="space-y-3">
        {(messages ?? []).map((message) => {
          const staff = message.is_staff === true;
          return (
            <li key={message.id as string} className={`max-w-xl rounded-2xl px-4 py-3 ${staff ? "bg-surface" : "ms-auto bg-brand text-white"}`}>
              <p className="text-xs font-semibold opacity-80">{staff ? copy.supportStaff : copy.supportYou}</p>
              <p className="mt-1 whitespace-pre-wrap">{message.body as string}</p>
              {message.created_at ? <p className="mt-2 text-xs opacity-70">{formatWhen(String(message.created_at), locale)}</p> : null}
            </li>
          );
        })}
      </ol>
      <SupportReplyForm locale={locale} ticketId={id} />
    </section>
  );
}
