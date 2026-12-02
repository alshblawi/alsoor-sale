import type { Metadata } from "next";
import Link from "next/link";
import { SupportForm } from "@/components/support-form";
import { formatWhen } from "@/lib/format";
import { labelFrom, t } from "@/lib/i18n";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export const metadata: Metadata = publicMetadata({
  title: "دعم السور | ALSOOR Support",
  description: "دعم ALSOOR: سجّل الدخول وافتح تذكرة دعم فني. لا يُنشر بريد أو رقم منفصل للدعم.",
  path: "/support",
});

export default async function SupportPage({
  searchParams,
}: {
  searchParams: Promise<{ sent?: string; desk?: string }>;
}) {
  const { sent, desk } = await searchParams;
  const administration = desk === "administration";
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const tickets = user
    ? await supabase
        .from("support_tickets")
        .select("id, subject, status, category, updated_at")
        .order("updated_at", { ascending: false })
        .limit(20)
    : { data: null, error: null };
  return (
    <article className="space-y-8">
      <header className="prose-alsoor">
        <h1>{administration ? copy.contactAdmin : locale === "ar" ? "دعم السور" : "ALSOOR Support"}</h1>
        <p>{copy.supportLead}</p>
        <p>
          {locale === "ar"
            ? "هذه الصفحة هي عنوان الدعم لموقع وتطبيق السور. لا يُنشر بريد أو رقم هاتف منفصل للدعم الفني."
            : "This page is the support address for the ALSOOR website and app. No separate support email or phone number is published."}
        </p>
      </header>
      {sent ? <p className="rounded-xl bg-[var(--media)] px-4 py-3 text-sm">{copy.supportSent}</p> : null}
      {user ? (
        <div className="mx-auto flex w-full max-w-xl flex-col gap-6">
          <SupportForm locale={locale} department={administration ? "administration" : undefined} />
          <section className="space-y-3">
            <h2 className="text-xl font-extrabold">{copy.yourTickets}</h2>
            {tickets.error ? <p role="alert" className="text-sm text-[var(--danger)]">{tickets.error.message}</p> : null}
            {(tickets.data ?? []).length === 0 ? <p className="text-muted">{copy.supportEmpty}</p> : null}
            <ul className="space-y-3">
              {(tickets.data ?? []).map((ticket) => (
                <li key={ticket.id as string}>
                  <Link href={`/support/${ticket.id}`} className="panel block p-4">
                    <span className="font-semibold">{ticket.subject as string}</span>
                    <span className="mt-1 block text-sm text-muted">
                      {labelFrom(copy.ticketCategory as Record<string, string>, String(ticket.category))}
                      {" · "}
                      {labelFrom(copy.ticketStatus as Record<string, string>, String(ticket.status))}
                      {ticket.updated_at ? ` · ${formatWhen(String(ticket.updated_at), locale)}` : ""}
                    </span>
                  </Link>
                </li>
              ))}
            </ul>
          </section>
        </div>
      ) : (
        <div className="panel space-y-4 p-5">
          <p>{copy.supportSignIn}</p>
          <div className="flex flex-col items-center gap-2">
            <Link href={`/auth/sign-in?next=${encodeURIComponent(administration ? "/support?desk=administration" : "/support")}`} className="btn btn-primary">{copy.signIn}</Link>
            <Link href="/auth/register" className="btn btn-line">{copy.register}</Link>
          </div>
        </div>
      )}
    </article>
  );
}
