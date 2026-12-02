import Link from "next/link";
import { deleteSavedSearch } from "@/app/actions";
import { EmptyNote } from "@/components/site-chrome";
import { t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function SavedSearchesPage({
  searchParams,
}: {
  searchParams: Promise<{ notice?: string }>;
}) {
  const { notice } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from("saved_searches")
    .select("id, name, query, notify_new_listings")
    .eq("user_id", user?.id ?? "")
    .order("updated_at", { ascending: false });
  return (
    <section className="space-y-4">
      <h1 className="text-3xl font-extrabold tracking-tight">{copy.savedSearches}</h1>
      {notice === "saved" ? <p className="rounded-xl bg-[var(--media)] px-4 py-3 text-sm">{copy.searchSaved}</p> : null}
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      {(data ?? []).length === 0 ? <EmptyNote>{copy.noSavedSearches}</EmptyNote> : null}
      <ul className="space-y-3">
        {(data ?? []).map((row) => {
          const query = String(row.query ?? "");
          return (
            <li key={row.id as string} className="panel flex flex-wrap items-center justify-between gap-3 px-4 py-3">
              <div>
                <Link href={`/search?q=${encodeURIComponent(query)}`} className="font-semibold">{String(row.name)}</Link>
                {query ? <p className="text-sm text-muted">{query}</p> : null}
              </div>
              <form action={deleteSavedSearch}>
                <input type="hidden" name="id" value={row.id as string} />
                <button className="btn btn-line h-10" type="submit">{copy.deleteSearch}</button>
              </form>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
