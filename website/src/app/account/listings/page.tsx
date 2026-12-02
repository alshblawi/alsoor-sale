import Link from "next/link";
import { removeListing, renewListing, setListingStatus } from "@/app/actions";
import { PinListingButton } from "@/components/pin-offer";
import { ListingImage } from "@/components/listing-image";
import { EmptyNote } from "@/components/site-chrome";
import { formatPrice, numericPrice } from "@/lib/format";
import { errorText, labelFrom, t } from "@/lib/i18n";
import { coverFromMedia } from "@/lib/listings";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function MyListingsPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; notice?: string }>;
}) {
  const { error: pageError, notice } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from("listings")
    .select("id, title, status, price_kwd, expires_at, listing_media(media_type, storage_path, position, mime_type)")
    .eq("owner_id", user?.id ?? "")
    .order("created_at", { ascending: false });
  return (
    <section className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-3xl font-extrabold tracking-tight">{copy.myAds}</h1>
        <Link href="/account/listings/new" className="btn btn-primary">{copy.add}</Link>
      </div>
      {pageError ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, pageError)}</p> : null}
      {notice === "pin_ios" ? <p className="text-sm text-muted">{copy.pinOfferIos}</p> : null}
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      {(data ?? []).length === 0 ? <EmptyNote>{copy.noListings}</EmptyNote> : null}
      <ul className="space-y-3">
        {(data ?? []).map((listing) => {
          const image = coverFromMedia(listing.listing_media);
          const status = String(listing.status);
          const amount = numericPrice(listing.price_kwd);
          const price = amount === null ? copy.priceOnRequest : `${formatPrice(amount)} ${copy.kwd}`;
          const id = listing.id as string;
          const expired = status === "expired";
          return (
            <li key={id} className="panel grid gap-4 p-3 sm:grid-cols-[9rem_minmax(0,1fr)]">
              <span className="relative h-32 overflow-hidden rounded-2xl bg-[var(--media)]">
                <ListingImage src={image} alt="" sizes="180px" emptyLabel={copy.noPhoto} errorLabel={copy.photoError} />
              </span>
              <div className="flex min-w-0 flex-col gap-3">
                <div>
                  <Link href={`/listings/${id}`} className="text-lg font-semibold">{listing.title as string}</Link>
                  <p className="mt-1 text-sm text-muted">
                    {labelFrom(copy.listingStatus as Record<string, string>, status)}
                    {" · "}
                    {price}
                  </p>
                </div>
                <div className="flex flex-wrap gap-2">
                  <Link href={`/account/listings/${id}/edit`} className="btn btn-line h-10 px-3 text-sm">{copy.edit}</Link>
                  {status === "active" || status === "reserved" || status === "draft" ? <PinListingButton locale={locale} /> : null}
                  {status === "active" ? <Status id={id} status="reserved" label={copy.markReserved} /> : null}
                  {status === "reserved" || status === "sold" ? <Status id={id} status="active" label={copy.markAvailable} /> : null}
                  {status === "active" || status === "reserved" ? <Status id={id} status="sold" label={copy.markSold} /> : null}
                  {expired ? (
                    <form action={renewListing}>
                      <input type="hidden" name="listing_id" value={id} />
                      <button className="btn btn-line h-10 px-3 text-sm" type="submit">{copy.renew}</button>
                    </form>
                  ) : null}
                  <form action={removeListing}>
                    <input type="hidden" name="listing_id" value={id} />
                    <button className="btn h-10 bg-[#9f2d2d] px-3 text-sm text-white" type="submit">{copy.removeListing}</button>
                  </form>
                </div>
              </div>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

function Status({ id, status, label }: { id: string; status: string; label: string }) {
  return (
    <form action={setListingStatus}>
      <input type="hidden" name="listing_id" value={id} />
      <input type="hidden" name="status" value={status} />
      <button className="btn btn-line h-10 px-3 text-sm" type="submit">{label}</button>
    </form>
  );
}
