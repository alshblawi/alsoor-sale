import { homeCarouselPage, type HomeCarouselPage, type ListingCard } from "@/lib/listings";
import {
  isElectronicsSlug,
  isServicesContractingSlug,
  isVehicleSlug,
  mergeHomeCards,
  type HomeCursor,
} from "@/lib/home-families";

export type HomeFeedCursors = {
  recommended: HomeCursor | null;
  pinned: HomeCursor | null;
  electronics: HomeCursor | null;
  vehicles: HomeCursor | null;
  services: HomeCursor | null;
};

export type HomeFeedFlags = {
  recommended: boolean;
  pinned: boolean;
  electronics: boolean;
  vehicles: boolean;
  services: boolean;
};

function withoutPinned(listings: ListingCard[], pinnedIds: Set<string>) {
  return mergeHomeCards(
    [],
    listings.filter((listing) => listing.id && !pinnedIds.has(listing.id)),
  );
}

function familyRows(page: HomeCarouselPage, pinnedIds: Set<string>, accept: (slug: string) => boolean) {
  return withoutPinned(page.listings, pinnedIds).filter(
    (listing) => !listing.categorySlug || accept(listing.categorySlug),
  );
}

export async function loadHomeListings(
  country: string,
  _sessionId: string,
  _savedRaw: string | undefined,
  _seenRaw: string | undefined,
) {
  const [recommended, pinned, electronics, vehicles, services] = await Promise.all([
    homeCarouselPage(country, "recommended"),
    homeCarouselPage(country, "pinned"),
    homeCarouselPage(country, "electronics"),
    homeCarouselPage(country, "vehicles"),
    homeCarouselPage(country, "services"),
  ]);
  const pinnedIds = new Set(pinned.listings.map((listing) => listing.id));
  return {
    listings: withoutPinned(recommended.listings, pinnedIds),
    pinned: mergeHomeCards([], pinned.listings),
    electronics: familyRows(electronics, pinnedIds, isElectronicsSlug),
    vehicles: familyRows(vehicles, pinnedIds, isVehicleSlug),
    services: familyRows(services, pinnedIds, isServicesContractingSlug),
    cursors: {
      recommended: recommended.cursor,
      pinned: pinned.cursor,
      electronics: electronics.cursor,
      vehicles: vehicles.cursor,
      services: services.cursor,
    } satisfies HomeFeedCursors,
    hasMore: {
      recommended: recommended.hasMore,
      pinned: pinned.hasMore,
      electronics: electronics.hasMore,
      vehicles: vehicles.hasMore,
      services: services.hasMore,
    } satisfies HomeFeedFlags,
    issuedAt: Date.now(),
    persist: false,
    error:
      recommended.error ??
      pinned.error ??
      electronics.error ??
      vehicles.error ??
      services.error,
    errors: {
      recommended: recommended.error,
      pinned: pinned.error,
      electronics: electronics.error,
      vehicles: vehicles.error,
      services: services.error,
    },
  };
}
