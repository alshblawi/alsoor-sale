import { markNotificationsRead } from "@/app/actions";
import { EmptyNote } from "@/components/site-chrome";
import { formatWhen } from "@/lib/format";
import { t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function NotificationsPage() {
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from("notifications")
    .select("id, title_ar, title_en, body_ar, body_en, entity_type, entity_id, read_at, created_at")
    .eq("user_id", user?.id ?? "")
    .order("created_at", { ascending: false })
    .limit(50);
  return (
    <section className="space-y-4">
      <div className="flex flex-col items-center gap-3">
        <h1 className="text-3xl font-extrabold">{copy.notifications}</h1>
        <form action={markNotificationsRead}>
          <button className="btn btn-line" type="submit">{copy.markRead}</button>
        </form>
      </div>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      {(data ?? []).length === 0 ? <EmptyNote>{copy.noNotifications}</EmptyNote> : null}
      <ul className="space-y-3">
        {(data ?? []).map((row) => {
          const href = row.entity_type === "car_business" && typeof row.entity_id === "string"
            ? `/account/car-business?id=${row.entity_id}`
            : null;
          const title = locale === "ar" ? (row.title_ar as string) : (row.title_en as string);
          const body = locale === "ar" ? (row.body_ar as string) : (row.body_en as string);
          return (
            <li key={row.id as string} className="panel px-4 py-3">
              {href ? (
                <a href={href} className="block text-center">
                  <p className="font-semibold">{title}</p>
                  <p className="mt-1 text-sm leading-6 text-muted">{body}</p>
                </a>
              ) : (
                <>
                  <p className="font-semibold">{title}</p>
                  <p className="mt-1 text-sm leading-6 text-muted">{body}</p>
                </>
              )}
              {row.created_at ? <p className="mt-2 text-xs text-muted">{formatWhen(String(row.created_at), locale)}</p> : null}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
