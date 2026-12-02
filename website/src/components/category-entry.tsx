"use client";

import { useState } from "react";
import { CategoryGrid } from "@/components/category-grid";
import type { Locale } from "@/lib/i18n";

export function CategoryEntry({ locale }: { locale: Locale }) {
  const [open, setOpen] = useState(false);
  const label = locale === "ar" ? "الأقسام" : "Categories";
  return (
    <section className="panel mx-auto max-w-5xl p-4">
      <button
        type="button"
        className="mx-auto flex flex-col items-center gap-2 rounded-2xl px-6 py-3 text-lg font-extrabold"
        aria-expanded={open}
        onClick={() => setOpen((value) => !value)}
      >
        <GridIcon />
        {label}
      </button>
      {open ? (
        <div className="mt-4">
          <CategoryGrid locale={locale} catalog />
        </div>
      ) : null}
    </section>
  );
}

function GridIcon() {
  return (
    <svg viewBox="0 0 24 24" className="h-8 w-8 text-brand" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden="true">
      <rect x="3" y="3" width="7" height="7" rx="1.5" />
      <rect x="14" y="3" width="7" height="7" rx="1.5" />
      <rect x="3" y="14" width="7" height="7" rx="1.5" />
      <rect x="14" y="14" width="7" height="7" rx="1.5" />
    </svg>
  );
}
