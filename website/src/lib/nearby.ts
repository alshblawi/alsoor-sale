export const nearbyRadiiKm = [1, 5, 10, 25] as const;

export type NearbyListing = {
  id: string;
  title: string;
  description?: string;
  latitude: number;
  longitude: number;
  categorySlug: string;
  price?: number | null;
  imageUrl?: string | null;
};

/** Great-circle distance in kilometres. */
export function distanceKm(lat1: number, lon1: number, lat2: number, lon2: number) {
  const earth = 6371;
  const rad = (degrees: number) => (degrees * Math.PI) / 180;
  const dLat = rad(lat2 - lat1);
  const dLon = rad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLon / 2) * Math.sin(dLon / 2);
  return earth * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function savedPin(listing: NearbyListing) {
  return (
    Number.isFinite(listing.latitude) &&
    Number.isFinite(listing.longitude) &&
    listing.latitude >= -90 &&
    listing.latitude <= 90 &&
    listing.longitude >= -180 &&
    listing.longitude <= 180 &&
    listing.id.length > 0
  );
}

function matchesCategory(slug: string, categorySlug?: string) {
  if (!categorySlug) return true;
  return slug === categorySlug || slug.startsWith(`${categorySlug}-`);
}

/// Pins already stored on listings, inside the selected distance.
/// A listing without a saved coordinate is left out.
function matchesQuery(listing: NearbyListing, query?: string) {
  const words = (query ?? "").trim().toLowerCase().split(/\s+/).filter(Boolean);
  if (words.length === 0) return true;
  const haystack = `${listing.title} ${listing.description ?? ""}`.toLowerCase();
  return words.every((word) => haystack.includes(word));
}

export function nearbyPins(
  listings: NearbyListing[],
  origin: { latitude: number; longitude: number } | null,
  radiusKm: number,
  categorySlug?: string,
  query?: string,
) {
  if (!origin) return [];
  return listings.filter((listing) => {
    if (!savedPin(listing) || !matchesCategory(listing.categorySlug, categorySlug)) return false;
    if (!matchesQuery(listing, query)) return false;
    return distanceKm(origin.latitude, origin.longitude, listing.latitude, listing.longitude) <= radiusKm;
  });
}
