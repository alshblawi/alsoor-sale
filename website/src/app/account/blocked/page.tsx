import { unblockUser } from "@/app/actions";
import { EmptyNote } from "@/components/site-chrome";
import { errorText, t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function BlockedPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string }>;
}) {
  const { error: pageError } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("list_blocked_users");
  const rows = Array.isArray(data) ? data : [];
  return (
    <section className="space-y-4">
      <h1 className="text-3xl font-extrabold tracking-tight">{copy.blocked}</h1>
      {pageError ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, pageError)}</p> : null}
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      {rows.length === 0 ? <EmptyNote>{copy.noBlocked}</EmptyNote> : null}
      <ul className="space-y-3">
        {rows.map((row) => {
          const record = row as { user_id?: string; display_name?: string };
          const id = String(record.user_id ?? "");
          if (!id) return null;
          return (
            <li key={id} className="panel flex items-center justify-between gap-3 px-4 py-3">
              <span className="font-semibold">{record.display_name || "ALSOOR"}</span>
              <form action={unblockUser}>
                <input type="hidden" name="user_id" value={id} />
                <button className="btn btn-line h-10" type="submit">{copy.unblock}</button>
              </form>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
