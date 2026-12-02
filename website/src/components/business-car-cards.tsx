import Link from "next/link";
import { ListingImage } from "@/components/listing-image";
import { formatBusinessCarPrice } from "@/lib/business-car-display";
import { t, type Locale } from "@/lib/i18n";
import type { BusinessCarAdvertisement } from "@/lib/listings";

export function BusinessCarGrid({
  listings,
  locale,
}: {
  listings: BusinessCarAdvertisement[];
  locale: Locale;
}) {
  const copy = t(locale);
  return (
    <ul className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-3">
      {listings.map((listing) => (
        <li key={listing.id} className="min-w-0">
          <BusinessCarCard listing={listing} locale={locale} missingPrice={copy.priceNotSpecified} emptyPhoto={copy.noPhoto} />
        </li>
      ))}
    </ul>
  );
}

export function BusinessCarCard({
  listing,
  locale,
  missingPrice,
  emptyPhoto,
}: {
  listing: BusinessCarAdvertisement;
  locale: Locale;
  missingPrice: string;
  emptyPhoto: string;
}) {
  const price = formatBusinessCarPrice(listing.price);
  return (
    <article className="listing-card group flex h-full flex-col overflow-hidden rounded-[22px] border border-line bg-surface shadow-[var(--shadow)]">
      <Link href={`/listings/${listing.id}`} className="flex h-full flex-col">
        <span className="relative block aspect-[1.15] overflow-hidden bg-[var(--media)]">
          {listing.imageUrl ? (
            <ListingImage
              src={listing.imageUrl}
              alt=""
              sizes="(max-width: 639px) 50vw, 33vw"
              fit="cover"
              emptyLabel={emptyPhoto}
              errorLabel={emptyPhoto}
            />
          ) : (
            <span className="absolute inset-0 flex items-center justify-center text-muted" data-placeholder="vehicle">
              <svg viewBox="0 0 24 24" className="h-9 w-9" fill="none" stroke="currentColor" strokeWidth="1.6" aria-hidden="true">
                <path d="M4 14h16l-1.4-4.2a2 2 0 0 0-1.9-1.3H7.3a2 2 0 0 0-1.9 1.3L4 14Z" strokeLinejoin="round" />
                <path d="M6 14v2.5M18 14v2.5M4 14h16" />
                <circle cx="7.5" cy="16.5" r="1.2" />
                <circle cx="16.5" cy="16.5" r="1.2" />
              </svg>
              <span className="sr-only">{emptyPhoto}</span>
            </span>
          )}
        </span>
        <span className="flex min-w-0 flex-1 flex-col gap-1 px-3 py-2.5 text-start">
          <span className="line-clamp-2 break-words text-[15px] font-bold leading-5">{listing.title}</span>
          <span className="truncate text-base font-extrabold" dir="ltr">
            {price ?? missingPrice}
          </span>
          {listing.description ? (
            <span className="line-clamp-2 break-words text-[12px] leading-4 text-muted">{listing.description}</span>
          ) : null}
        </span>
      </Link>
    </article>
  );
}
