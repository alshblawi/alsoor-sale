"use client";

import { useEffect, useState } from "react";
import { createBrowserSupabase } from "@/lib/supabase/browser";

type Creative = {
  id: string;
  src: string;
  url: string | null;
  frequency: "session" | "daily";
};

const sessionKey = "alsoor.fullscreen.session";
const dailyKey = "alsoor.fullscreen.daily";

function today() {
  return new Date().toISOString().slice(0, 10);
}

function readDaily(): Record<string, string> {
  try {
    const raw = localStorage.getItem(dailyKey);
    const parsed = raw ? JSON.parse(raw) : {};
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch {
    return {};
  }
}

function httpsOrNull(value: unknown) {
  return typeof value === "string" && value.startsWith("https://") ? value : null;
}

/// One campaign after the page is already on screen. A missing or slow
/// campaign leaves the page untouched.
export function FullscreenAd({ closeLabel }: { closeLabel: string }) {
  const [ad, setAd] = useState<Creative | null>(null);
  const [shown, setShown] = useState(false);
  const [leaving, setLeaving] = useState(false);

  useEffect(() => {
    let cancelled = false;
    const base = process.env.NEXT_PUBLIC_SUPABASE_URL?.replace(/\/$/, "");
    if (!base) return;
    (async () => {
      try {
        if (sessionStorage.getItem(sessionKey) === "1") return;
        const seen = readDaily();
        const day = today();
        const exclude = Object.entries(seen)
          .filter(([, when]) => when === day)
          .map(([id]) => id);
        const supabase = createBrowserSupabase();
        const { data, error } = await supabase.rpc("next_fullscreen_ad", {
          p_exclude: exclude,
        });
        if (error || cancelled) return;
        const row = Array.isArray(data) ? data[0] : data;
        const path = row?.image_path;
        if (!row?.id || typeof path !== "string" || path.includes("..")) return;
        const src = `${base}/storage/v1/object/public/fullscreen-ads/${encodeURIComponent(path)}`;
        const image = new Image();
        image.onload = () => {
          if (cancelled) return;
          const creative: Creative = {
            id: String(row.id),
            src,
            url: httpsOrNull(row.destination_url),
            frequency: row.frequency === "daily" ? "daily" : "session",
          };
          sessionStorage.setItem(sessionKey, "1");
          if (creative.frequency === "daily") {
            const next = { ...readDaily(), [creative.id]: day };
            localStorage.setItem(dailyKey, JSON.stringify(next));
          }
          setAd(creative);
          void supabase.rpc("record_fullscreen_ad_event", {
            p_ad_id: creative.id,
            p_event: "impression",
          });
        };
        image.onerror = () => {};
        image.src = src;
      } catch {
        /* The homepage stays available. */
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    if (!ad) return;
    const frame = requestAnimationFrame(() => setShown(true));
    return () => cancelAnimationFrame(frame);
  }, [ad]);

  if (!ad) return null;

  function dismiss() {
    setLeaving(true);
    window.setTimeout(() => setAd(null), 220);
  }

  return (
    <div
      className={`fixed inset-0 z-[80] transition-opacity duration-300 ease-out ${shown && !leaving ? "opacity-100" : "opacity-0"}`}
      role="dialog"
      aria-modal="true"
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={ad.src} alt="" aria-hidden="true" className="absolute inset-0 h-full w-full scale-110 object-cover blur-3xl" />
      <button
        type="button"
        className="absolute inset-0 z-[1]"
        onClick={() => {
          if (!ad.url) return;
          void createBrowserSupabase().rpc("record_fullscreen_ad_event", {
            p_ad_id: ad.id,
            p_event: "click",
          });
          window.open(ad.url, "_blank", "noopener,noreferrer");
        }}
      >
        {/* The picture keeps its own proportions on every screen. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={ad.src} alt="" className="h-full w-full object-contain" />
      </button>
      <button
        type="button"
        aria-label={closeLabel}
        className="absolute z-10 flex h-8 w-8 items-center justify-center rounded-full bg-white text-lg leading-none text-[#141418] shadow-[0_2px_8px_rgba(0,0,0,0.28)]"
        style={{ right: 12, top: "max(8px, env(safe-area-inset-top))" }}
        onClick={dismiss}
      >
        ×
      </button>
    </div>
  );
}
