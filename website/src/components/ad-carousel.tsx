"use client";

import { useEffect, useRef, useState } from "react";
import { bannerSlideMs, type HomeBanner } from "@/lib/banner-types";
import type { Locale } from "@/lib/i18n";
import { ListingImage } from "./listing-image";

const peek = 0.94;
const bannerRatio = 1152 / 418;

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
      <div
        className="relative mx-auto w-full max-w-5xl overflow-hidden [perspective:1400px]"
        style={{ aspectRatio: count < 2 ? bannerRatio : bannerRatio / peek }}
      >
        {offsets.map((offset) => {
          const item = banners[((current + offset) % count + count) % count];
          const active = offset === 0;
          const direction = rtl ? -1 : 1;
          const shift = offset * direction * 88;
          const scale = active ? 1 : 0.78;
          const tilt = active ? 0 : offset * direction * -14;
          const frame = (
            <div style={{ aspectRatio: bannerRatio }} className="relative w-full overflow-hidden rounded-[22px] bg-[var(--media)] shadow-[0_12px_28px_rgba(0,0,0,0.12)]">
              <ListingImage
                src={item.imageUrl}
                alt={item.alt || item.title}
                sizes="(min-width: 1024px) 900px, 80vw"
                fit="cover"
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
                transform: `translate(-50%, -50%) translateX(${shift}%) scale(${scale}) rotateY(${tilt}deg)`,
                width: count < 2 ? "100%" : `${peek * 100}%`,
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
