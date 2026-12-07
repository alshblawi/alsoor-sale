import Link from "next/link";
import { EmptyNote } from "@/components/site-chrome";
import { formatWhen } from "@/lib/format";
import { t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function MessagesPage() {
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("conversations")
    .select("id, listing_id, last_message_at, listings(title)")
    .order("last_message_at", { ascending: false })
    .limit(50);
  return (
    <section className="space-y-4">
      <h1 className="text-3xl font-extrabold">{copy.messages}</h1>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      {(data ?? []).length === 0 ? <EmptyNote>{copy.noMessages}</EmptyNote> : null}
      <ul className="space-y-3">
        {(data ?? []).map((row) => {
          const listing = row.listings as { title?: string } | { title?: string }[] | null;
          const title = Array.isArray(listing) ? listing[0]?.title : listing?.title;
          return (
            <li key={row.id as string}>
              <Link href={`/account/messages/${row.id}`} className="panel block px-4 py-4 transition hover:-translate-y-0.5">
                <span dir="auto" className="block text-start font-semibold">{title || copy.conversation}</span>
                {row.last_message_at ? <span className="mt-1 block text-sm text-muted">{formatWhen(row.last_message_at as string, locale)}</span> : null}
              </Link>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
