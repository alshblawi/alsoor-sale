"use client";

import Image from "next/image";
import { useState } from "react";
import { categoryIconSrc, isOtherCategoryName, otherCategoryIcon } from "@/lib/category-icon";

export function CategoryPhoto({
  slug,
  alt,
  en,
  ar,
  flush = false,
}: {
  slug: string;
  alt: string;
  en?: string | null;
  ar?: string | null;
  flush?: boolean;
}) {
  const preferred = categoryIconSrc({ slug, en, ar });
  const [broken, setBroken] = useState<string | null>(null);
  const src = broken === preferred ? "/categories/fallback.jpg" : preferred;
  return (
    <Image
      src={src}
      alt={alt}
      fill
      sizes="(max-width: 640px) 28vw, 160px"
      className={flush ? "object-contain" : "object-contain p-2"}
      onError={() => setBroken(preferred)}
    />
  );
}

export function CategoryIconFrame({
  slug,
  en,
  ar,
  alt,
  className,
}: {
  slug: string;
  en?: string | null;
  ar?: string | null;
  alt: string;
  className: string;
}) {
  const other = isOtherCategoryName(en) || isOtherCategoryName(ar) || categoryIconSrc({ slug, en, ar }) === otherCategoryIcon;
  if (!other) {
    return (
      <span className={`relative block overflow-hidden border border-transparent bg-transparent ${className}`}>
        <CategoryPhoto slug={slug} en={en} ar={ar} alt={alt} />
      </span>
    );
  }
  return (
    <span className={`relative block ${className}`}>
      <span className="absolute left-1/2 top-1/2 h-[78%] w-[78%] -translate-x-1/2 -translate-y-1/2 overflow-hidden rounded-[18px] border border-transparent bg-transparent p-2.5">
        <span className="relative block h-full w-full">
          <CategoryPhoto slug={slug} en={en} ar={ar} alt={alt} flush />
        </span>
      </span>
    </span>
  );
}
