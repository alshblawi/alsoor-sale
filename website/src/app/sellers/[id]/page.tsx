import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { reportContent, toggleFollow } from "@/app/actions";
import { JsonLd } from "@/components/json-ld";
import { ListingGrid } from "@/components/listing-card";
import { ListingImage } from "@/components/listing-image";
import { errorText, t } from "@/lib/i18n";
import { sellerListings } from "@/lib/listings";
import { publicAvatarUrl } from "@/lib/media";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";
import { SITE_URL } from "@/lib/site";
import { createClient } from "@/lib/supabase/server";

const reasons = [
  ["spam", "إزعاج", "Spam"],
  ["fraud", "احتيال", "Fraud"],
  ["harassment", "مضايقة", "Harassment"],
  ["offensive", "مسيء", "Offensive"],
  ["misleading", "مضلل", "Misleading"],
  ["other", "أخرى", "Other"],
] as const;

export async function generateMetadata({ params }: { params: Promise<{ id: string }> }): Promise<Metadata> {
  const { id } = await params;
  const seller = await sellerListings(id);
  if (!seller.found && seller.listings.length === 0) return {};
  return publicMetadata({
    title: seller.name,
    description: `إعلانات ${seller.name} على السور ALSOOR.`,
    path: `/sellers/${id}`,
  });
}

export default async function SellerPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ error?: string; notice?: string }>;
}) {
  const { id } = await params;
  const { error, notice } = await searchParams;
  const seller = await sellerListings(id);
  if (!seller.found && seller.listings.length === 0) notFound();
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const following = user && user.id !== id
    ? Boolean((await supabase.from("follows").select("id").eq("follower_id", user.id).eq("followed_user_id", id).maybeSingle()).data)
    : false;
  const admin = user ? await supabase.rpc("current_user_is_admin") : { data: false };
  let profilePhone: string | null = null;
  if (admin.data === true) {
    const phone = await supabase.rpc("admin_profile_phone", { p_user_id: id });
    const value = typeof phone.data === "string" ? phone.data.trim() : "";
    profilePhone = /^\+[1-9]\d{6,14}$/.test(value) ? value : null;
  }
  const avatar = publicAvatarUrl(seller.avatarPath, process.env.NEXT_PUBLIC_SUPABASE_URL ?? "");
  return (
    <section className="space-y-8">
      <JsonLd
        data={{
          "@context": "https://schema.org",
          "@type": "BreadcrumbList",
          itemListElement: [
            { "@type": "ListItem", position: 1, name: "ALSOOR", item: SITE_URL },
            { "@type": "ListItem", position: 2, name: seller.name, item: `${SITE_URL}/sellers/${id}` },
          ],
        }}
      />
      <div className="panel flex flex-col gap-5 p-6 sm:flex-row sm:items-center">
        <span className="relative h-24 w-24 overflow-hidden rounded-full bg-[var(--media)]">
          <ListingImage src={avatar} alt="" sizes="96px" emptyLabel={copy.noPhoto} errorLabel={copy.photoError} />
        </span>
        <div className="min-w-0 flex-1 space-y-2">
          <p className="kicker">{copy.seller}</p>
          <h1 className="text-3xl font-extrabold tracking-tight">{seller.name}</h1>
          {seller.bio ? <p className="max-w-2xl text-sm leading-7 text-muted">{seller.bio}</p> : null}
          {seller.userNumber != null ? (
            <p className="text-sm text-muted">
              {copy.userNumber} <span dir="ltr">{String(seller.userNumber)}</span>
            </p>
          ) : null}
          {profilePhone ? (
            <p className="text-sm text-muted">
              {copy.profilePhone} <span dir="ltr">{profilePhone}</span>
            </p>
          ) : null}
        </div>
        {user?.id !== id ? (
          <form action={toggleFollow}>
            <input type="hidden" name="user_id" value={id} />
            <button className="btn btn-primary" type="submit">{following ? copy.unfollow : copy.follow}</button>
          </form>
        ) : null}
      </div>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, error)}</p> : null}
      {notice === "reported" ? <p className="text-sm">{copy.reportSent}</p> : null}
      <ListingGrid listings={seller.listings} locale={locale} />
      {user && user.id !== id ? (
        <form action={reportContent} className="panel max-w-xl space-y-3 p-5">
          <h2 className="text-lg font-extrabold">{copy.report}</h2>
          <input type="hidden" name="target_type" value="user" />
          <input type="hidden" name="target_id" value={id} />
          <select name="reason" className="field" defaultValue="other">
            {reasons.map(([value, ar, en]) => <option key={value} value={value}>{locale === "ar" ? ar : en}</option>)}
          </select>
          <textarea name="details" maxLength={1000} className="field" placeholder={copy.reportDetails} />
          <button className="btn btn-line" type="submit">{copy.report}</button>
        </form>
      ) : null}
    </section>
  );
}
