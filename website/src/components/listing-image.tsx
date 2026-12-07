"use client";

import Image from "next/image";
import { useState } from "react";
import { ListingWatermark } from "./listing-watermark";

function canOptimize(src: string) {
  try {
    return new URL(src).hostname.endsWith(".supabase.co");
  } catch {
    return false;
  }
}

function ImageFallback({
  label,
  error,
  compact,
}: {
  label: string;
  error: boolean;
  compact: boolean;
}) {
  return (
    <span className={`absolute inset-0 flex flex-col items-center justify-center gap-2 px-3 text-center ${error ? "text-[var(--danger)]" : "text-muted"}`}>
      <svg viewBox="0 0 24 24" className="h-7 w-7" fill="none" stroke="currentColor" strokeWidth="1.6" aria-hidden="true">
        {error ? (
          <>
            <path d="M4 7h16v10H4z" strokeLinejoin="round" />
            <path d="M4 16l4.5-4.5 3 3L16 10l4 4" />
            <path d="M5 5l14 14" />
          </>
        ) : (
          <>
            <path d="M4 7h3l1.5-2h7L17 7h3v11H4z" strokeLinejoin="round" />
            <circle cx="12" cy="12.5" r="3" />
          </>
        )}
      </svg>
      {compact ? <span className="sr-only">{label}</span> : <span className="text-xs font-medium">{label}</span>}
    </span>
  );
}

export function ListingImage({
  src,
  alt,
  sizes,
  priority = false,
  compact = false,
  fit = "cover",
  emptyLabel,
  errorLabel,
  watermark = false,
}: {
  src: string | null;
  alt: string;
  sizes: string;
  priority?: boolean;
  compact?: boolean;
  fit?: "cover" | "contain";
  emptyLabel: string;
  errorLabel: string;
  /** Overlay only on listing photos — never on avatars or banners. */
  watermark?: boolean;
}) {
  const [mode, setMode] = useState<"optimized" | "direct" | "error">(
    src && canOptimize(src) ? "optimized" : "direct",
  );
  const fitClass = fit === "contain" ? "object-contain" : "object-cover";
  if (!src) return <ImageFallback label={emptyLabel} error={false} compact={compact} />;
  if (mode === "error") return <ImageFallback label={errorLabel} error compact={compact} />;
  const mark = watermark ? <ListingWatermark compact={compact} /> : null;
  if (mode === "direct" || src.startsWith("/")) {
    return (
      <>
        {/* Local previews and public storage URLs stay unoptimized when Next cannot fetch them. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          src={src}
          alt={alt}
          className={`absolute inset-0 h-full w-full ${fitClass}`}
          decoding="async"
          loading={priority ? "eager" : "lazy"}
          onError={() => setMode("error")}
        />
        {mark}
      </>
    );
  }
  return (
    <>
      <Image
        src={src}
        alt={alt}
        fill
        sizes={sizes}
        priority={priority}
        className={fitClass}
        onError={() => setMode("direct")}
      />
      {mark}
    </>
  );
}
