"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ListingImage } from "./listing-image";
import { ListingWatermark } from "./listing-watermark";

/** Fullscreen contain photo sized to the pixels so the watermark sits on the image. */
function ContainedListingPhoto({
  src,
  alt,
  emptyLabel,
  errorLabel,
}: {
  src: string;
  alt: string;
  emptyLabel: string;
  errorLabel: string;
}) {
  const [failed, setFailed] = useState(false);
  if (failed) {
    return <span className="text-sm text-white/80">{errorLabel}</span>;
  }
  if (!src) {
    return <span className="text-sm text-white/80">{emptyLabel}</span>;
  }
  return (
    <span className="relative inline-block max-h-full max-w-full">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={src}
        alt={alt}
        className="block max-h-[min(90vh,100%)] max-w-full object-contain"
        decoding="async"
        onError={() => setFailed(true)}
      />
      <ListingWatermark />
    </span>
  );
}

function usePrefersReducedMotion() {
  const [reduced, setReduced] = useState(false);
  useEffect(() => {
    const media = window.matchMedia("(prefers-reduced-motion: reduce)");
    const sync = () => setReduced(media.matches);
    sync();
    media.addEventListener("change", sync);
    return () => media.removeEventListener("change", sync);
  }, []);
  return reduced;
}

function preloadUrl(url: string) {
  if (!url || typeof window === "undefined") return;
  const img = new window.Image();
  img.decoding = "async";
  img.src = url;
}

/** Listing photo gallery with a cheap, gesture-following parallax swipe. */
export function ListingGallery({
  urls,
  title,
  emptyLabel,
  errorLabel,
  soldLabel,
}: {
  urls: string[];
  title: string;
  emptyLabel: string;
  errorLabel: string;
  soldLabel?: string;
}) {
  const [active, setActive] = useState(0);
  const [open, setOpen] = useState(false);
  const [progress, setProgress] = useState(0);
  const trackRef = useRef<HTMLDivElement | null>(null);
  const frameRef = useRef(0);
  const reducedMotion = usePrefersReducedMotion();
  const slides = urls.length > 0 ? urls : [];
  const current = urls[active] ?? null;

  useEffect(() => {
    if (urls.length === 0) return;
    preloadUrl(urls[0]);
    if (urls[1]) preloadUrl(urls[1]);
    let cancelled = false;
    let cursor = 2;
    const pump = () => {
      if (cancelled || cursor >= urls.length) return;
      preloadUrl(urls[cursor++]);
      window.setTimeout(pump, 120);
    };
    const timer = window.setTimeout(pump, 200);
    return () => {
      cancelled = true;
      window.clearTimeout(timer);
    };
  }, [urls]);

  const syncFromScroll = useCallback(() => {
    const node = trackRef.current;
    if (!node) return;
    const width = node.clientWidth || 1;
    const next = Math.abs(node.scrollLeft) / width;
    setProgress(next);
    const index = Math.round(next);
    if (index !== active && index >= 0 && index < slides.length) {
      setActive(index);
      preloadUrl(urls[index + 1] ?? "");
      preloadUrl(urls[index - 1] ?? "");
    }
  }, [active, slides.length, urls]);

  const onScroll = () => {
    if (frameRef.current) return;
    frameRef.current = window.requestAnimationFrame(() => {
      frameRef.current = 0;
      syncFromScroll();
    });
  };

  useEffect(
    () => () => {
      if (frameRef.current) window.cancelAnimationFrame(frameRef.current);
    },
    [],
  );

  if (slides.length === 0) {
    return (
      <div className="relative overflow-hidden rounded-[22px] bg-[var(--media)]">
        <div className="aspect-[4/3] w-full" />
      </div>
    );
  }

  return (
    <div>
      <div className="relative overflow-hidden rounded-[22px] bg-[var(--media)]">
        <div
          ref={trackRef}
          className="flex snap-x snap-mandatory overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden"
          onScroll={onScroll}
        >
          {slides.map((url, index) => {
            const delta = progress - index;
            const depth = Math.min(1, Math.abs(delta));
            const parallax = reducedMotion
              ? undefined
              : {
                  transform: `translate3d(${delta * -4}%, ${depth * 0.8}%, 0) scale(${1 - depth * 0.04})`,
                  transformOrigin: "center center",
                  willChange: "transform" as const,
                };
            return (
              <button
                key={`${url}-${index}`}
                type="button"
                className="relative aspect-[4/3] w-full shrink-0 snap-center overflow-hidden"
                onClick={() => {
                  setActive(index);
                  if (url) setOpen(true);
                }}
              >
                <span className="listing-gallery-parallax absolute inset-0 block overflow-hidden" style={parallax}>
                  <ListingImage
                    src={url || null}
                    alt={index === active ? title : ""}
                    sizes="(min-width: 1024px) 60vw, 100vw"
                    priority={index === 0}
                    fit="cover"
                    watermark
                    emptyLabel={emptyLabel}
                    errorLabel={errorLabel}
                  />
                </span>
              </button>
            );
          })}
        </div>
        {urls.length > 0 ? (
          <span className="pointer-events-none absolute end-3 top-3 rounded-full bg-black/55 px-2.5 py-1 text-[11px] font-semibold text-white">
            {active + 1}/{urls.length}
          </span>
        ) : null}
        {soldLabel ? (
          <span className="pointer-events-none absolute start-3 top-3 rounded-full bg-[#9f2d2d] px-2.5 py-1 text-[11px] font-extrabold tracking-wide text-white shadow-sm">
            {soldLabel}
          </span>
        ) : null}
      </div>
      {urls.length > 1 ? (
        <div className="mt-3 flex items-center justify-center gap-1.5" aria-hidden="true">
          {urls.map((url, index) => {
            const closeness = Math.max(0, 1 - Math.abs(progress - index));
            return (
              <span
                key={`${url}-dot`}
                className="h-1.5 rounded-full bg-[#8e8e93] transition-[width,background-color] duration-150 ease-out"
                style={{
                  width: `${6 + closeness * 10}px`,
                  backgroundColor: closeness > 0.5 ? "var(--foreground)" : undefined,
                }}
              />
            );
          })}
        </div>
      ) : null}
      {open && current ? (
        <div className="fixed inset-0 z-[80] bg-black" role="dialog" aria-label={title}>
          <button type="button" className="absolute inset-0" aria-label={title} onClick={() => setOpen(false)} />
          <button
            type="button"
            className="absolute z-10 flex h-11 w-11 items-center justify-center text-white"
            style={{ top: "max(12px, env(safe-area-inset-top))", right: 20 }}
            onClick={() => setOpen(false)}
            aria-label="Close"
          >
            <svg width="28" height="28" viewBox="0 0 28 28" aria-hidden="true">
              <path d="M7 7l14 14M21 7L7 21" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" />
            </svg>
          </button>
          <span className="pointer-events-none relative mx-auto flex h-full max-h-[90vh] w-full items-center justify-center p-4 pt-16">
            <ContainedListingPhoto
              src={current}
              alt={title}
              emptyLabel={emptyLabel}
              errorLabel={errorLabel}
            />
          </span>
        </div>
      ) : null}
    </div>
  );
}
