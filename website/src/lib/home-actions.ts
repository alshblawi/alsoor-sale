"use server";

import { cookies, headers } from "next/headers";
import { loadHomeListings } from "@/lib/home-feed";
import { homeCarouselPage, type HomeSectionName } from "@/lib/listings";
import { mergeHomeCards, type HomeCursor } from "@/lib/home-families";
import { requestPreferences } from "@/lib/preferences";
import { recommendationCookieValue, rememberSeenIds, parseIdList } from "@/lib/recommendations";

export async function refreshHomeListings() {
  const { country } = await requestPreferences();
  const cookieStore = await cookies();
  const headerStore = await headers();
  const sessionId = headerStore.get("x-alsoor-visit") ?? cookieStore.get("alsoor-visit")?.value ?? "";
  const savedRaw = cookieStore.get("alsoor-rec")?.value;
  const seenRaw = cookieStore.get("alsoor-seen")?.value;
  const result = await loadHomeListings(country, sessionId, savedRaw, seenRaw);
  if (result.persist && sessionId && result.listings.length > 0) {
    cookieStore.set(
      "alsoor-rec",
      recommendationCookieValue(
        result.listings.map((listing) => listing.id),
        result.issuedAt,
        sessionId,
      ),
      { path: "/", sameSite: "lax", maxAge: 60 * 60 * 24 * 30 },
    );
    cookieStore.set(
      "alsoor-seen",
      rememberSeenIds(parseIdList(seenRaw), result.listings.map((listing) => listing.id)).join(","),
      { path: "/", sameSite: "lax", maxAge: 60 * 60 * 24 * 180 },
    );
  }
  return {
    recommended: result.listings,
    pinned: result.pinned,
    electronics: result.electronics,
    vehicles: result.vehicles,
    services: result.services,
    cursors: result.cursors,
    hasMore: result.hasMore,
    errors: result.errors,
  };
}

const homeSections = new Set<HomeSectionName>([
  "pinned",
  "recommended",
  "electronics",
  "vehicles",
  "services",
]);

export async function loadMoreHomeSection(section: HomeSectionName, cursor: HomeCursor) {
  if (!homeSections.has(section)) {
    return { listings: [], cursor: null, hasMore: false, error: "section" };
  }
  const { country } = await requestPreferences();
  const page = await homeCarouselPage(country, section, cursor);
  return {
    listings: page.error ? [] : mergeHomeCards([], page.listings),
    cursor: page.error ? cursor : page.cursor,
    hasMore: page.error ? true : page.hasMore,
    error: page.error,
  };
}
