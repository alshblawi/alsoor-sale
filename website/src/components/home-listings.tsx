"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ListingStrip } from "@/components/listing-card";
import { categoryLabel } from "@/lib/categories";
import { t, type Locale } from "@/lib/i18n";
import { loadMoreHomeSection, refreshHomeListings } from "@/lib/home-actions";
import type { HomeFeedCursors, HomeFeedFlags } from "@/lib/home-feed";
import { mergeHomeCards, retainHomeRows, type HomeCursor } from "@/lib/home-families";
import type { HomeSectionName, ListingCard } from "@/lib/listings";
import { createBrowserSupabase } from "@/lib/supabase/browser";

function SectionHeading({ title }: { title: string }) {
  return (
    <h2 className="mb-4 text-center text-lg font-extrabold tracking-tight text-foreground">
      {title}
      <span className="mx-auto mt-1.5 block h-[3px] w-10 rounded-full bg-line" />
    </h2>
  );
}

function HomeCarousel({
  title,
  listings,
  locale,
  unavailable,
  onNearEnd,
  className = "",
}: {
  title: string;
  listings: ListingCard[];
  locale: Locale;
  unavailable?: boolean;
  onNearEnd?: () => void;
  className?: string;
}) {
  return (
    <section className={className} aria-label={title}>
      <SectionHeading title={title} />
      {listings.length === 0 ? (
        unavailable ? null : (
          <p className="rounded-2xl border border-dashed border-line bg-surface px-4 py-4 text-center text-sm text-muted">
            {t(locale).empty}
          </p>
        )
      ) : (
        <ListingStrip listings={listings} locale={locale} onNearEnd={onNearEnd} />
      )}
    </section>
  );
}

function useHomeSlice(initial: ListingCard[], cursor: HomeCursor | null, hasMore: boolean) {
  const [rows, setRows] = useState(initial);
  const [next, setNext] = useState(cursor);
  const [more, setMore] = useState(hasMore);
  const cursorRef = useRef(cursor);
  const moreRef = useRef(hasMore);
  const busy = useRef(false);
  const again = useRef(false);
  const countRef = useRef(initial.length);
  useEffect(() => {
    setRows((current) => {
      const next = retainHomeRows(current, initial);
      countRef.current = next.length;
      return next;
    });
    if (initial.length === 0 || countRef.current > initial.length) return;
    setNext(cursor);
    setMore(hasMore);
    cursorRef.current = cursor;
    moreRef.current = hasMore;
  }, [initial, cursor, hasMore]);
  return { rows, setRows, next, setNext, more, setMore, cursorRef, moreRef, busy, again };
}

export function HomeListingSections({
  locale,
  recommended,
  pinned,
  electronics,
  vehicles,
  services,
  cursors,
  hasMore,
  sectionErrors,
}: {
  locale: Locale;
  recommended: ListingCard[];
  pinned: ListingCard[];
  electronics: ListingCard[];
  vehicles: ListingCard[];
  services: ListingCard[];
  cursors: HomeFeedCursors;
  hasMore: HomeFeedFlags;
  sectionErrors?: HomeFeedFlags;
}) {
  const copy = t(locale);
  const recommendedSlice = useHomeSlice(recommended, cursors.recommended, hasMore.recommended);
  const pinnedSlice = useHomeSlice(pinned, cursors.pinned, hasMore.pinned);
  const electronicsSlice = useHomeSlice(electronics, cursors.electronics, hasMore.electronics);
  const vehicleSlice = useHomeSlice(vehicles, cursors.vehicles, hasMore.vehicles);
  const serviceSlice = useHomeSlice(services, cursors.services, hasMore.services);
  const slices = useRef({
    recommended: recommendedSlice,
    pinned: pinnedSlice,
    electronics: electronicsSlice,
    vehicles: vehicleSlice,
    services: serviceSlice,
  });
  slices.current = {
    recommended: recommendedSlice,
    pinned: pinnedSlice,
    electronics: electronicsSlice,
    vehicles: vehicleSlice,
    services: serviceSlice,
  };

  useEffect(() => {
    let supabase: ReturnType<typeof createBrowserSupabase> | null = null;
    let timer: ReturnType<typeof setTimeout> | undefined;
    try {
      supabase = createBrowserSupabase();
    } catch {
      return;
    }
    const channel = supabase
      .channel("home-listing-changes")
      .on("postgres_changes", { event: "*", schema: "public", table: "listing_changes" }, () => {
        if (timer) clearTimeout(timer);
        timer = setTimeout(() => {
          void refreshHomeListings()
            .then((next) => {
              const current = slices.current;
              const apply = (
                slice: ReturnType<typeof useHomeSlice>,
                incoming: ListingCard[],
                cursor: HomeCursor | null,
                more: boolean,
                failed: boolean,
              ) => {
                if (failed) return;
                const loadedFurther = slice.rows.length > incoming.length && incoming.length > 0;
                slice.setRows((current) => retainHomeRows(current, incoming));
                if (incoming.length === 0 || loadedFurther) return;
                slice.setNext(cursor);
                slice.setMore(more);
                slice.cursorRef.current = cursor;
                slice.moreRef.current = more;
              };
              apply(
                current.recommended,
                next.recommended,
                next.cursors.recommended,
                next.hasMore.recommended,
                Boolean(next.errors?.recommended),
              );
              apply(
                current.pinned,
                next.pinned,
                next.cursors.pinned,
                next.hasMore.pinned,
                Boolean(next.errors?.pinned),
              );
              apply(
                current.electronics,
                next.electronics,
                next.cursors.electronics,
                next.hasMore.electronics,
                Boolean(next.errors?.electronics),
              );
              apply(
                current.vehicles,
                next.vehicles,
                next.cursors.vehicles,
                next.hasMore.vehicles,
                Boolean(next.errors?.vehicles),
              );
              apply(
                current.services,
                next.services,
                next.cursors.services,
                next.hasMore.services,
                Boolean(next.errors?.services),
              );
            })
            .catch(() => undefined);
        }, 400);
      })
      .subscribe();
    return () => {
      if (timer) clearTimeout(timer);
      void supabase?.removeChannel(channel);
    };
  }, []);

  const loadSection = useCallback((section: HomeSectionName) => {
    const slice = slices.current[section];
    if (slice.busy.current) {
      slice.again.current = true;
      return;
    }
    if (!slice.moreRef.current || !slice.cursorRef.current) return;
    slice.busy.current = true;
    slice.again.current = false;
    void (async () => {
      let emptyPages = 0;
      try {
        while (slice.cursorRef.current && slice.moreRef.current && emptyPages < 5) {
          const cursor = slice.cursorRef.current;
          const page = await loadMoreHomeSection(section, cursor);
          if (page.error) break;
          const sameCursor = Boolean(
            page.cursor && page.cursor.at === cursor.at && page.cursor.id === cursor.id,
          );
          if (sameCursor) {
            slice.moreRef.current = false;
            slice.setMore(false);
            break;
          }
          slice.setRows((current) => mergeHomeCards(current, page.listings));
          slice.cursorRef.current = page.cursor;
          slice.moreRef.current = Boolean(page.hasMore && page.cursor);
          slice.setNext(page.cursor);
          slice.setMore(slice.moreRef.current);
          if (page.listings.length > 0 || !slice.moreRef.current) break;
          emptyPages += 1;
        }
      } catch {
        // The cards already on screen stay. The next swipe tries again.
      } finally {
        slice.busy.current = false;
        if (slice.again.current) {
          slice.again.current = false;
          loadSection(section);
        }
      }
    })();
  }, []);

  const loadPinned = useCallback(() => loadSection("pinned"), [loadSection]);
  const loadRecommended = useCallback(() => loadSection("recommended"), [loadSection]);
  const loadElectronics = useCallback(() => loadSection("electronics"), [loadSection]);
  const loadVehicles = useCallback(() => loadSection("vehicles"), [loadSection]);
  const pinnedIds = new Set(pinnedSlice.rows.map((listing) => listing.id));
  const visiblePinned = mergeHomeCards([], pinnedSlice.rows);
  const visibleRecommended = mergeHomeCards(
    [],
    recommendedSlice.rows.filter((listing) => !pinnedIds.has(listing.id)),
  );
  const visibleElectronics = mergeHomeCards(
    [],
    electronicsSlice.rows.filter((listing) => !pinnedIds.has(listing.id)),
  );
  const visibleVehicles = mergeHomeCards(
    [],
    vehicleSlice.rows.filter((listing) => !pinnedIds.has(listing.id)),
  );
  return (
    <div className="home-listing-sections">
      <HomeCarousel
        title={copy.pinned}
        listings={visiblePinned}
        locale={locale}
        unavailable={sectionErrors?.pinned}
        onNearEnd={loadPinned}
      />
      <HomeCarousel
        className="mt-8"
        title={copy.recommended}
        listings={visibleRecommended}
        locale={locale}
        unavailable={sectionErrors?.recommended}
        onNearEnd={loadRecommended}
      />
      <HomeCarousel
        className="mt-8"
        title={categoryLabel("electronics", locale)}
        listings={visibleElectronics}
        locale={locale}
        unavailable={sectionErrors?.electronics}
        onNearEnd={loadElectronics}
      />
      <HomeCarousel
        className="mt-8"
        title={categoryLabel("vehicles", locale)}
        listings={visibleVehicles}
        locale={locale}
        unavailable={sectionErrors?.vehicles}
        onNearEnd={loadVehicles}
      />
    </div>
  );
}
