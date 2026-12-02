import type { ListingCard } from "./listings";

/// Pinned rows stay first. Newest and price sorts stay inside each group.
/// Year, mileage, and relevance keep the order already returned for that group.
export function orderPinnedFirst(listings: ListingCard[], sort = "newest") {
  const seen = new Set<string>();
  const unique = listings.filter((listing) => {
    if (!listing.id || seen.has(listing.id)) return false;
    seen.add(listing.id);
    return true;
  });
  if (
    sort === "year_asc" ||
    sort === "year_desc" ||
    sort === "mileage_asc" ||
    sort === "mileage_desc" ||
    sort === "relevance"
  ) {
    return [
      ...unique.filter((listing) => listing.pinned),
      ...unique.filter((listing) => !listing.pinned),
    ];
  }
  const value = (listing: ListingCard) => {
    if (sort === "price_asc" || sort === "price_desc") {
      if (listing.price === null) {
        return sort === "price_asc" ? Number.POSITIVE_INFINITY : Number.NEGATIVE_INFINITY;
      }
      return listing.price;
    }
    const time = Date.parse(listing.createdAt);
    return Number.isFinite(time) ? time : 0;
  };
  const direction = sort === "price_asc" || sort === "oldest" ? 1 : -1;
  const compare = (a: ListingCard, b: ListingCard) => {
    const left = value(a);
    const right = value(b);
    if (left !== right) return left < right ? -direction : direction;
    return a.id < b.id ? -1 : 1;
  };
  return [
    ...unique.filter((listing) => listing.pinned).sort(compare),
    ...unique.filter((listing) => !listing.pinned).sort(compare),
  ];
}
