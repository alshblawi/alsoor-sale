import { ListingGrid } from "@/components/listing-card";
import { t } from "@/lib/i18n";
import { listingById, type ListingCard } from "@/lib/listings";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function FavoritesPage() {
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from("favorites")
    .select("listing_id")
    .eq("user_id", user?.id ?? "")
    .order("created_at", { ascending: false });
  const listings = (
    await Promise.all((data ?? []).map((row) => listingById(row.listing_id as string)))
  ).filter((listing): listing is NonNullable<typeof listing> => listing !== null);
  const cards: ListingCard[] = listings.map((listing) => ({
    id: listing.id,
    title: listing.title,
    price: listing.price,
    cityEn: listing.cityEn,
    cityAr: listing.cityAr,
    categorySlug: listing.categorySlug,
    ownerId: listing.ownerId,
    imageUrl: listing.imageUrl,
    sold: listing.sold,
    status: listing.status,
    createdAt: listing.createdAt,
    simulated: listing.simulated,
    inAppChat: listing.inAppChat,
    pinned: listing.pinned,
    modelYear: listing.modelYear,
    mileageText: listing.mileageText,
    sellerVerified: listing.sellerVerified,
    companyVerified: listing.companyVerified,
  }));
  return (
    <section className="space-y-4">
      <h1 className="text-3xl font-extrabold">{copy.favorites}</h1>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      <ListingGrid listings={cards} locale={locale} />
    </section>
  );
}
