import { updateProfile } from "@/app/actions";
import { AdminAccountLinks } from "@/components/admin-account-links";
import { OwnedBusinesses } from "@/components/owned-businesses";
import { OwnedBusinessesRefresh } from "@/components/owned-businesses-refresh";
import { loadOwnCarBusinesses } from "@/lib/car-businesses";
import { ListingImage } from "@/components/listing-image";
import { errorText, t } from "@/lib/i18n";
import { publicAvatarUrl } from "@/lib/media";
import { requestPreferences } from "@/lib/preferences";
import { adminListingInventory } from "@/lib/admin-listing-count";
import { createClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function AccountPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; notice?: string }>;
}) {
  const { error, notice } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data: profile } = await supabase
    .from("profiles")
    .select("display_name, bio, avatar_path, preferred_language, country_id, is_verified, user_number, account_type")
    .eq("id", user?.id ?? "")
    .maybeSingle();
  const avatar = publicAvatarUrl(profile?.avatar_path as string | null, process.env.NEXT_PUBLIC_SUPABASE_URL ?? "");
  const listingCount = user
    ? await supabase.from("listings").select("id", { count: "exact", head: true }).eq("owner_id", user.id)
    : null;
  const followerRow = user
    ? await supabase.from("profiles").select("follower_count").eq("id", user.id).maybeSingle()
    : null;
  const stats = user
    ? {
        listings: listingCount?.error ? null : listingCount?.count ?? null,
        followers: followerRow?.error ? null : Number(followerRow?.data?.follower_count ?? 0),
      }
    : null;
  const metadata = user?.user_metadata as { full_name?: string; display_name?: string } | undefined;
  const name = (profile?.display_name as string) || metadata?.full_name || metadata?.display_name || "ALSOOR";
  const admin = await supabase.rpc("current_user_is_admin");
  const isAdmin = admin.data === true;
  const adminStatus = admin.error ? "unknown" : isAdmin ? "admin" : "member";
  const owned = user ? await loadOwnCarBusinesses() : { businesses: [], error: null };
  const inventory = isAdmin
    ? await adminListingInventory(async () => {
        const total = await supabase.from("listings").select("id", { count: "exact", head: true });
        const active = await supabase
          .from("listings")
          .select("id", { count: "exact", head: true })
          .eq("status", "active");
        return {
          total: { count: total.count, error: total.error },
          active: { count: active.count, error: active.error },
        };
      })
    : null;
  return (
    <div className="flex w-full flex-col gap-5">
      <section className="panel flex flex-col items-start gap-4 px-6 py-8">
        <span className="relative h-28 w-28 overflow-hidden rounded-full bg-[var(--media)] ring-4 ring-[var(--cream)]">
          <ListingImage src={avatar} alt="" sizes="112px" emptyLabel={copy.noPhoto} errorLabel={copy.photoError} />
        </span>
        <div className="space-y-1">
          {notice === "profile" ? <p className="text-sm font-semibold text-[var(--ok)]">{copy.profileSaved}</p> : null}
          <h1 className="text-2xl font-extrabold tracking-tight">{name}</h1>
          {isAdmin ? <p className="text-sm font-bold text-[#DC2626]">{locale === "ar" ? "الإدارة" : "Administration"}</p> : null}
          {isAdmin ? <a href="/admin" className="btn btn-line">{locale === "ar" ? "فتح لوحة الإدارة" : "Open admin dashboard"}</a> : null}
          {inventory ? (
            <p className="text-sm font-bold" data-testid="admin-listing-total">
              {locale === "ar" ? "إجمالي الإعلانات" : "Total listings"}{" "}
              <span dir="ltr">{inventory.total ?? "—"}</span>
              {" · "}
              {locale === "ar" ? "النشطة" : "Active"}{" "}
              <span dir="ltr">{inventory.active ?? "—"}</span>
            </p>
          ) : null}
          {adminStatus === "member" ? null : (
            <AdminAccountLinks
              status={adminStatus}
              storesLabel={locale === "ar" ? "المتاجر الرقمية" : "Digital stores"}
              agenciesLabel={locale === "ar" ? "وكالات السيارات" : "Official Car Agencies"}
            />
          )}
          <p className="text-sm text-muted" dir="ltr">{user?.email}</p>
          {profile?.user_number != null ? (
            <p className="text-sm text-muted">
              {copy.userNumber} <span dir="ltr">{String(profile.user_number)}</span>
            </p>
          ) : null}
        </div>
        <p className="text-sm leading-6 text-muted">{copy.accountWelcome}</p>
        <OwnedBusinessesRefresh />
        <OwnedBusinesses businesses={owned.businesses} error={owned.error} locale={locale} />
        {stats ? (
          <div className="grid w-full grid-cols-2 divide-x divide-[#E6E6E6] rounded-2xl border border-[#E6E6E6]" data-testid="account-stats">
            <a href="/account/listings" className="px-4 py-3 text-center">
              <p className="text-lg font-extrabold" dir="ltr">{stats.listings ?? "—"}</p>
              <p className="text-xs font-semibold text-[#8E8E93]">{copy.myAds}</p>
            </a>
            <a href="/account/follows" className="px-4 py-3 text-center">
              <p className="text-lg font-extrabold" dir="ltr">{stats.followers ?? "—"}</p>
              <p className="text-xs font-semibold text-[#8E8E93]">{locale === "ar" ? "المتابعون" : "Followers"}</p>
            </a>
          </div>
        ) : null}
      </section>
      <section className="panel p-6">
        {error ? <p role="alert" className="mb-4 text-sm text-[var(--danger)]">{errorText(locale, error)}</p> : null}
        <form action={updateProfile} className="space-y-4">
          <label className="block space-y-1.5 text-sm font-semibold">
            <span>{copy.avatar}</span>
            <input name="avatar" type="file" accept="image/jpeg,image/png,image/webp" className="block w-full text-sm" />
          </label>
          <label className="block space-y-1.5 text-sm font-semibold">
            <span>{copy.name}</span>
            <input name="display_name" defaultValue={(profile?.display_name as string) ?? ""} required maxLength={80} className="field" />
          </label>
          <label className="block space-y-1.5 text-sm font-semibold">
            <span>{copy.bio}</span>
            <textarea name="bio" defaultValue={(profile?.bio as string) ?? ""} maxLength={500} rows={4} className="field" />
          </label>
          <input type="hidden" name="language" value={(profile?.preferred_language as string) === "en" ? "en" : "ar"} />
          <button className="btn btn-primary" type="submit">{copy.save}</button>
        </form>
      </section>
    </div>
  );
}
