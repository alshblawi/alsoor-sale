"use client";

import { useEffect, useRef } from "react";
import Link from "next/link";
import { categoryLabel } from "@/lib/categories";
import { isImageOnlyListingSlug } from "@/lib/image-only-listings";
import { formatPrice, relativePublicationTime } from "@/lib/format";
import { isVehicleSlug } from "@/lib/home-families";
import { labelFrom, t, type Locale } from "@/lib/i18n";
import type { ListingCard } from "@/lib/listings";
import { FavoriteButton } from "./favorite-button";
import { ListingImage } from "./listing-image";

export function ListingCardLink({
  listing,
  locale,
  priority = false,
  sizes,
  showFavorite = true,
  horizontal = false,
  home = false,
}: {
  listing: ListingCard;
  locale: Locale;
  priority?: boolean;
  sizes: string;
  showFavorite?: boolean;
  horizontal?: boolean;
  home?: boolean;
}) {
  const copy = t(locale);
  const vehicle = isVehicleSlug(listing.categorySlug);
  const photoOnly =
    !vehicle && listing.price === null && isImageOnlyListingSlug(listing.categorySlug);
  const priceLabel =
    listing.price === null
      ? vehicle
        ? copy.priceNotSpecified
        : copy.priceOnRequest
      : `${formatPrice(listing.price)} ${copy.kwd}`;
  const city = locale === "ar" ? listing.cityAr : listing.cityEn;
  const category = categoryLabel(listing.categorySlug, locale);
  const age = relativePublicationTime(listing.createdAt, locale);
  const year = listing.modelYear?.trim() ?? "";
  const mileage = listing.mileageText?.trim() ?? "";
  const badge = listing.status === "sold" || listing.status === "reserved"
    ? labelFrom(copy.listingStatus as Record<string, string>, listing.status)
    : "";
  const placeMeta = (
    <span
      dir={locale === "ar" ? "rtl" : "ltr"}
      className="flex flex-wrap items-center gap-x-1.5 gap-y-0.5 text-[12px] leading-4 text-[#8e8e93]"
    >
      {city ? <span className="whitespace-nowrap">{city}</span> : null}
      {city && age ? <span aria-hidden="true">|</span> : null}
      {age ? <span className="whitespace-nowrap">{age}</span> : null}
    </span>
  );
  return (
    <article className={`listing-card group relative flex h-full flex-col overflow-hidden rounded-[22px] border border-line bg-surface ${home ? "listing-card-home" : "shadow-[var(--shadow)]"}`}>
    <Link href={`/listings/${listing.id}`} className={`flex h-full ${horizontal ? "min-h-[132px] items-center pe-9" : "flex-col"}`}>
      <span className={`relative block overflow-hidden bg-[var(--media)] ${horizontal ? "w-[41%] max-w-[190px] shrink-0 self-stretch rounded-s-[17px] rounded-e-lg m-[3px]" : "aspect-[1.15]"}`}>
        <ListingImage
          src={listing.imageUrl}
          alt=""
          sizes={sizes}
          priority={priority}
          fit="cover"
          watermark
          emptyLabel={copy.noPhoto}
          errorLabel={copy.photoError}
        />
        {listing.simulated ? (
          <span className="pointer-events-none absolute start-3 top-3 rounded-full bg-[#9f2d2d] px-2.5 py-1 text-[11px] font-extrabold tracking-wide text-white shadow-sm">
            {copy.sampleListing}
          </span>
        ) : badge ? (
          <span className={`pointer-events-none absolute start-3 top-3 rounded-full px-2.5 py-1 text-[11px] font-extrabold tracking-wide text-white shadow-sm ${listing.status === "sold" ? "bg-[#9f2d2d]" : "bg-[#8a5a2b]"}`}>
            {badge}
          </span>
        ) : null}
      </span>
      {vehicle ? (
        <span className={`flex min-w-0 flex-1 flex-col px-3 pb-2.5 text-start ${home ? "pt-1.5" : "pt-2.5"} ${horizontal ? "self-stretch" : ""}`}>
          {listing.pinned && !horizontal && !home ? (
            <span className="mb-1 text-[12px] font-extrabold text-[#D32F2F]">{copy.pinnedBadge}</span>
          ) : null}
          <span dir="auto" className="line-clamp-2 break-words text-start text-lg font-extrabold leading-6 text-foreground">{listing.title}</span>
          <span className="mt-auto pt-2">
            {year || mileage ? (
              <span className="mb-0.5 flex items-center gap-2 whitespace-nowrap text-sm font-bold leading-5 text-foreground">
                {year ? <span className="inline-flex h-5 shrink-0 items-center gap-1"><CalendarIcon /><span>{year}</span></span> : null}
                {mileage ? <span className="inline-flex h-5 min-w-0 items-center gap-1"><SpeedIcon /><span className="truncate">{mileage}</span></span> : null}
              </span>
            ) : null}
            <span className="mb-2 block border-t border-line" />
            <span dir="ltr" className={`flex gap-1 ${horizontal ? "flex-col items-start sm:flex-row sm:items-end sm:justify-between" : "items-end justify-between gap-2"}`}>
              {photoOnly ? <span /> : (
                <span className="min-w-0 truncate text-[22px] font-extrabold leading-none text-foreground">{priceLabel}</span>
              )}
              {city || age ? (
                <span className="min-w-0 text-end">{placeMeta}</span>
              ) : null}
            </span>
          </span>
        </span>
      ) : (
        <span className={`flex min-w-0 flex-1 flex-col gap-1 px-3 pb-2.5 text-start ${home ? "pt-1.5" : "pt-2.5"} ${horizontal ? "self-stretch" : ""}`}>
          {listing.pinned && !horizontal && !home ? (
            <span className="text-[11px] font-extrabold text-[#D32F2F]">{copy.pinnedBadge}</span>
          ) : null}
          <span dir="auto" className="line-clamp-2 break-words text-start text-base font-semibold leading-5 text-foreground">{listing.title}</span>
          <span className={`${home ? "mt-1" : ""}`}>
            {home ? placeMeta : (
              <span className="truncate text-[12px] text-[#8e8e93]">{[category, city].filter(Boolean).join(" · ")}</span>
            )}
          </span>
          {photoOnly || (home && listing.price === null) ? null : (
            <span dir="ltr" className="mt-auto block pt-1 text-start text-[22px] font-extrabold leading-none text-foreground">{priceLabel}</span>
          )}
        </span>
      )}
    </Link>
    {(horizontal || home) && listing.pinned ? (
      <span className="pointer-events-none absolute left-1.5 top-1.5 grid size-6 place-items-center rounded-full bg-surface text-[#D32F2F]" title={copy.pinnedBadge}>
        <span className="sr-only">{copy.pinnedBadge}</span>
        <svg viewBox="0 0 24 24" aria-hidden="true" className="size-4" fill="currentColor">
          <path d="M9 3h6l-.7 6 2.7 3v2h-4v6l-1 2-1-2v-6H7v-2l2.7-3L9 3z" />
        </svg>
      </span>
    ) : null}
    {showFavorite ? <FavoriteButton listingId={listing.id} label={copy.favorites} /> : null}
    </article>
  );
}

export function ListingGrid({
  listings,
  locale,
  priorityCount = 0,
}: {
  listings: ListingCard[];
  locale: Locale;
  priorityCount?: number;
}) {
  const copy = t(locale);
  if (listings.length === 0) {
    return <p className="rounded-[1.4rem] border border-dashed border-line bg-surface px-6 py-12 text-center text-muted">{copy.empty}</p>;
  }
  return (
    <ul className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-3 xl:grid-cols-4">
      {listings.map((listing, index) => (
        <li key={listing.id} className="min-w-0">
          <ListingCardLink
            listing={listing}
            locale={locale}
            priority={index < priorityCount}
            sizes="(max-width: 639px) 50vw, (max-width: 1279px) 33vw, 25vw"
          />
        </li>
      ))}
    </ul>
  );
}

export function ListingStack({
  listings,
  locale,
  priorityCount = 0,
}: {
  listings: ListingCard[];
  locale: Locale;
  priorityCount?: number;
}) {
  if (listings.length === 0) return <ListingGrid listings={listings} locale={locale} />;
  return (
    <ul className="space-y-1 max-sm:-mx-2">
      {listings.map((listing, index) => (
        <li key={listing.id} className="min-w-0">
          <ListingCardLink listing={listing} locale={locale} horizontal priority={index < priorityCount} sizes="(max-width: 560px) 37vw, 190px" />
        </li>
      ))}
    </ul>
  );
}

export function distanceToStripEnd(node: HTMLElement) {
  const last = node.lastElementChild;
  if (!(last instanceof HTMLElement)) return 0;
  const strip = node.getBoundingClientRect();
  const edge = last.getBoundingClientRect();
  if (getComputedStyle(node).direction === "rtl") return strip.left - edge.left;
  return edge.right - strip.right;
}

export function ListingStrip({
  listings,
  locale,
  onNearEnd,
}: {
  listings: ListingCard[];
  locale: Locale;
  onNearEnd?: () => void;
}) {
  const ref = useRef<HTMLUListElement>(null);
  useEffect(() => {
    const node = ref.current;
    if (!node || !onNearEnd) return;
    const check = () => {
      if (distanceToStripEnd(node) < 240) onNearEnd();
    };
    check();
    node.addEventListener("scroll", check, { passive: true });
    return () => node.removeEventListener("scroll", check);
  }, [onNearEnd, listings.length]);
  if (listings.length === 0) return null;
  return (
    <ul
      ref={ref}
      dir={locale === "ar" ? "rtl" : "ltr"}
      className="flex w-full min-w-0 max-w-full snap-x snap-proximity gap-3 overflow-x-auto overscroll-x-contain scroll-smooth pb-1 [-webkit-overflow-scrolling:touch]"
    >
      {listings.map((listing) => (
        <li
          key={listing.id}
          className="max-w-[220px] shrink-0 basis-[calc(50%-0.375rem)] snap-start"
        >
          <ListingCardLink
            listing={listing}
            locale={locale}
            sizes="240px"
            showFavorite={false}
            home
          />
        </li>
      ))}
    </ul>
  );
}

function CalendarIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.8" className="h-4 w-4 shrink-0">
      <rect x="4" y="5" width="16" height="15" rx="2" />
      <path d="M8 3.5v3M16 3.5v3M4 10h16" />
    </svg>
  );
}

function SpeedIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.8" className="h-4 w-4 shrink-0">
      <path d="M4 18a8 8 0 1 1 16 0H4Z" />
      <path d="M12 15l4-4" />
    </svg>
  );
}
