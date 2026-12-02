import Link from "next/link";
import { EmptyNote } from "@/components/site-chrome";
import { t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function FollowsPage() {
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from("follows")
    .select("followed_user_id, profiles!follows_followed_user_id_fkey(display_name)")
    .eq("follower_id", user?.id ?? "");
  return (
    <section className="space-y-4">
      <h1 className="text-3xl font-extrabold">{copy.follows}</h1>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      {(data ?? []).length === 0 ? <EmptyNote>{copy.noFollows}</EmptyNote> : null}
      <ul className="space-y-3">
        {(data ?? []).map((row) => {
          const profile = row.profiles as { display_name?: string } | { display_name?: string }[] | null;
          const name = Array.isArray(profile) ? profile[0]?.display_name : profile?.display_name;
          const id = row.followed_user_id as string;
          return (
            <li key={id}>
              <Link href={`/sellers/${id}`} className="panel block px-4 py-4 font-semibold transition hover:-translate-y-0.5">{name || "ALSOOR"}</Link>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
