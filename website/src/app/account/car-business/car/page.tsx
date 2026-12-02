import Link from "next/link";
import { redirect } from "next/navigation";
import { BusinessCarForm } from "@/components/business-car-form";
import { businessCarErrorText } from "@/lib/business-car-listing";
import { publicMediaUrl } from "@/lib/media";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function BusinessCarPage({
  searchParams,
}: {
  searchParams: Promise<{ business?: string; listing?: string; error?: string }>;
}) {
  const { business, listing, error } = await searchParams;
  const { locale } = await requestPreferences();
  const arabic = locale !== "en";
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const next = `/account/car-business/car?business=${encodeURIComponent(business ?? "")}${listing ? `&listing=${encodeURIComponent(listing)}` : ""}`;
  if (!user) redirect(`/auth/sign-in?next=${encodeURIComponent(next)}`);
  const owned = business
    ? await supabase.from("car_businesses").select("id").eq("id", business).eq("owner_id", user.id).maybeSingle()
    : { data: null };
  if (!owned.data) {
    return (
      <section className="mx-auto max-w-xl space-y-4">
        <p role="alert">{businessCarErrorText("forbidden", arabic)}</p>
        <Link className="btn btn-primary" href="/account/car-business">{arabic ? "العودة" : "Back"}</Link>
      </section>
    );
  }
  let price = "";
  let description = "";
  let photos: { id: string; url: string }[] = [];
  if (listing) {
    const row = await supabase
      .from("listings")
      .select("id, description, price_kwd, owner_id, car_business_id")
      .eq("id", listing)
      .eq("owner_id", user.id)
      .eq("car_business_id", owned.data.id)
      .maybeSingle();
    if (!row.data) {
      return (
        <section className="mx-auto max-w-xl space-y-4">
          <p role="alert">{businessCarErrorText("forbidden", arabic)}</p>
          <Link className="btn btn-primary" href={`/account/car-business?id=${owned.data.id}`}>{arabic ? "إعادة المحاولة" : "Retry"}</Link>
        </section>
      );
    }
    description = typeof row.data.description === "string" ? row.data.description : "";
    price = row.data.price_kwd == null ? "" : String(row.data.price_kwd);
    const media = await supabase
      .from("listing_media")
      .select("id, storage_path, position")
      .eq("listing_id", listing)
      .eq("media_type", "image")
      .order("position");
    photos = (media.data ?? []).flatMap((item) => {
      if (typeof item.id !== "string" || typeof item.storage_path !== "string") return [];
      const url = publicMediaUrl(item.storage_path, "image", process.env.NEXT_PUBLIC_SUPABASE_URL ?? "");
      return url ? [{ id: item.id, url }] : [];
    });
  }
  return (
    <section className="mx-auto max-w-xl space-y-4">
      <h1 className="text-2xl font-extrabold">{listing ? (arabic ? "تعديل السيارة" : "Edit car") : (arabic ? "أضف سيارة" : "Add a car")}</h1>
      <BusinessCarForm
        key={`${listing ?? "new"}:${price}:${description}:${photos.map((photo) => photo.id).join(",")}`}
        businessId={owned.data.id}
        listingId={listing}
        price={price}
        description={description}
        photos={photos}
        arabic={arabic}
        error={error ? businessCarErrorText(error, arabic) : undefined}
      />
    </section>
  );
}
