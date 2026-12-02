"use client";

import { useState } from "react";
import { ListingImage } from "./listing-image";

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
  const slides = urls.length > 0 ? urls : [""];
  const current = urls[active] ?? null;
  return (
    <div>
      <div className="relative overflow-hidden rounded-[22px] bg-[var(--media)]">
        <div
          className="flex snap-x snap-mandatory overflow-x-auto"
          onScroll={(event) => {
            const node = event.currentTarget;
            const width = node.clientWidth || 1;
            const index = Math.round(Math.abs(node.scrollLeft) / width);
            if (index !== active && index >= 0 && index < slides.length) setActive(index);
          }}
        >
          {slides.map((url, index) => (
            <button
              key={`${url}-${index}`}
              type="button"
              className="relative aspect-[4/3] w-full shrink-0 snap-center"
              onClick={() => {
                setActive(index);
                if (url) setOpen(true);
              }}
            >
              <ListingImage src={url || null} alt={index === active ? title : ""} sizes="(min-width: 1024px) 60vw, 100vw" priority={index === 0} fit="contain" emptyLabel={emptyLabel} errorLabel={errorLabel} />
            </button>
          ))}
        </div>
        {soldLabel ? (
          <span className="pointer-events-none absolute start-3 top-3 rounded-full bg-[#9f2d2d] px-2.5 py-1 text-[11px] font-extrabold tracking-wide text-white shadow-sm">
            {soldLabel}
          </span>
        ) : null}
      </div>
      {urls.length > 1 ? (
        <div className="mt-3 flex items-center justify-center gap-1.5" aria-hidden="true">
          {urls.map((url, index) => (
            <span
              key={`${url}-dot`}
              className={`h-1.5 rounded-full transition-all ${index === active ? "w-4 bg-foreground" : "w-1.5 bg-[#8e8e93]"}`}
            />
          ))}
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
          <span className="pointer-events-none relative mx-auto block h-full max-h-[90vh] w-full p-4 pt-16">
            <ListingImage src={current} alt={title} sizes="100vw" fit="contain" emptyLabel={emptyLabel} errorLabel={errorLabel} />
          </span>
        </div>
      ) : null}
    </div>
  );
}
