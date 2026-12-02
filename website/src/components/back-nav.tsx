"use client";

import { usePathname, useRouter } from "next/navigation";
import { backFallback, currentPath } from "@/lib/nav";

export function BackNav({ label }: { label: string }) {
  const pathname = usePathname();
  const router = useRouter();
  if (currentPath(pathname) === "/") return null;

  function goBack() {
    const search = window.location.search;
    const fallback = backFallback(pathname, search);
    const here = `${currentPath(pathname)}${search}`;
    let referrerPath = "";
    try {
      if (document.referrer && new URL(document.referrer).origin === window.location.origin) {
        referrerPath = new URL(document.referrer).pathname;
      }
    } catch {
      referrerPath = "";
    }
    if (referrerPath && referrerPath !== window.location.pathname && window.history.length > 1) {
      router.back();
      return;
    }
    router.push(fallback === here ? "/" : fallback);
  }

  return (
    <div className="flex w-full justify-start pb-3 pt-1">
      <button type="button" onClick={goBack} aria-label={label} className="inline-flex h-10 items-center gap-1.5 rounded-full border border-line bg-surface px-3 text-sm font-semibold">
        <span className="back-icon" aria-hidden="true">
          <svg viewBox="0 0 24 24" className="h-5 w-5" fill="none" stroke="currentColor" strokeWidth="1.8">
            <path d="M15 6 9 12l6 6" />
          </svg>
        </span>
        {label}
      </button>
    </div>
  );
}
