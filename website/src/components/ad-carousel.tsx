"use client";

import { useEffect, useRef, useState } from "react";
import { bannerSlideMs, type HomeBanner } from "@/lib/banner-types";
import type { Locale } from "@/lib/i18n";
import { ListingImage } from "./listing-image";

/** Exact 3:1 frame (1200×400 / 2400×800). */
const bannerRatio = 3;
/**
 * Same derivation as Flutter AdvertisingBannerSection.multiViewportFraction:
 * peek each side = 0.25 · slideWidth ⇒ viewportFraction = 2/3.
 */
const viewportFraction = 2 / 3;
/** Logical gap between banner cards (10–12 px range). */
const bannerGapPx = 11;

export function AdCarousel({ banners, locale }: { banners: HomeBanner[]; locale: Locale }) {
  const root = useRef<HTMLDivElement>(null);
  const [index, setIndex] = useState(0);
  const [paused, setPaused] = useState(false);
  const [onScreen, setOnScreen] = useState(true);
  const [pageVisible, setPageVisible] = useState(true);
  const [generation, setGeneration] = useState(0);
  const [origin, setOrigin] = useState<number | null>(null);
  const swiped = useRef(false);
  const count = banners.length;
  const current = count === 0 ? 0 : ((index % count) + count) % count;
  const rtl = locale === "ar";

  useEffect(() => {
    const node = root.current;
    if (!node || typeof IntersectionObserver === "undefined") return;
    const observer = new IntersectionObserver(
      ([entry]) => setOnScreen(entry.isIntersecting),
      { threshold: 0.5 },
    );
    observer.observe(node);
    return () => observer.disconnect();
  }, [count]);

  useEffect(() => {
    const sync = () => setPageVisible(document.visibilityState === "visible");
    sync();
    document.addEventListener("visibilitychange", sync);
    return () => document.removeEventListener("visibilitychange", sync);
  }, []);

  useEffect(() => {
    if (count < 2 || paused || !onScreen || !pageVisible) return;
    const timer = window.setInterval(() => {
      setIndex((value) => value + 1);
    }, bannerSlideMs);
    return () => window.clearInterval(timer);
  }, [count, paused, onScreen, pageVisible, generation]);

  if (count === 0) return null;

  function go(delta: number) {
    setGeneration((value) => value + 1);
    setIndex((value) => value + delta);
  }

  const offsets = count < 2 ? [0] : [-1, 0, 1];
  const slidePercent = count < 2 ? 100 : viewportFraction * 100;

  return (
    <div
      ref={root}
      className="overflow-visible"
      onPointerDown={(event) => {
        if (event.pointerType === "mouse" && event.button !== 0) return;
        setPaused(true);
        setOrigin(event.clientX);
        swiped.current = false;
      }}
      onPointerUp={(event) => {
        setPaused(false);
        if (origin === null || count < 2) {
          setOrigin(null);
          return;
        }
        const delta = event.clientX - origin;
        setOrigin(null);
        if (Math.abs(delta) < 36) return;
        swiped.current = true;
        const towardNext = rtl ? delta > 0 : delta < 0;
        go(towardNext ? 1 : -1);
      }}
      onPointerCancel={() => {
        setPaused(false);
        setOrigin(null);
      }}
    >
      {/*
        Overflow stays visible so light and dark both show ~25% neighbor peeks.
        Previous overflow-hidden + heavy scale clipped peeks in light mode.
      */}
      <div
        className="relative mx-auto w-full max-w-5xl overflow-visible py-3"
        style={{
          // Content height from banner width: (viewportFraction * W - gap) / 3.
          aspectRatio:
            count < 2
              ? bannerRatio
              : bannerRatio / viewportFraction,
        }}
      >
        {offsets.map((offset) => {
          const item = banners[((current + offset) % count + count) % count];
          const active = offset === 0;
          const direction = rtl ? -1 : 1;
          // Neighbor centers are one slide slot (+ gap) away from the active center.
          const shift =
            offset === 0
              ? "0px"
              : `calc(${offset * direction} * (${viewportFraction} * 100% + ${bannerGapPx}px))`;
          const scale = active ? 1 : 0.96;
          const frame = (
            <div
              style={{ aspectRatio: bannerRatio }}
              className="relative w-full overflow-hidden rounded-[22px] bg-[var(--media)] shadow-[0_10px_24px_rgba(0,0,0,0.16)]"
            >
              <ListingImage
                src={item.imageUrl}
                alt={item.alt || item.title}
                sizes="(min-width: 1024px) 900px, 80vw"
                fit="contain"
                priority={active && current === 0}
                emptyLabel={locale === "ar" ? "لا توجد صورة" : "No photo"}
                errorLabel={locale === "ar" ? "تعذر عرض الصورة" : "Photo unavailable"}
              />
            </div>
          );
          return (
            <div
              key={`${item.id}-${offset}`}
              className="absolute top-1/2 left-1/2"
              style={{
                zIndex: active ? 2 : 1,
                width: `${slidePercent}%`,
                paddingInline: count < 2 ? 0 : bannerGapPx / 2,
                transform: `translate(-50%, -50%) translateX(${shift}) scale(${scale})`,
                boxSizing: "border-box",
              }}
            >
              {active && item.href ? (
                <a
                  href={item.href}
                  className="block"
                  onClick={(event) => {
                    if (!swiped.current) return;
                    event.preventDefault();
                    swiped.current = false;
                  }}
                >
                  {frame}
                </a>
              ) : active ? (
                frame
              ) : (
                <button type="button" className="block w-full" onClick={() => go(offset)}>
                  {frame}
                </button>
              )}
            </div>
          );
        })}
      </div>
      {count > 1 ? (
        <span className="mt-3 flex items-center justify-center gap-2">
          {banners.map((item, itemIndex) => (
            <button
              key={item.id}
              type="button"
              aria-label={`${itemIndex + 1}`}
              aria-current={itemIndex === current ? "true" : undefined}
              onClick={() => go(itemIndex - current)}
              className={`h-1.5 rounded-full ${itemIndex === current ? "w-4 bg-foreground" : "w-1.5 bg-[#8e8e93]"}`}
            />
          ))}
        </span>
      ) : null}
    </div>
  );
}
