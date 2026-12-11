"use client";

import { useEffect, useState, type CSSProperties } from "react";
import type { Locale } from "@/lib/i18n";

/** Clockwise from top — matches Flutter orbit + approved reference. */
const ICONS = [
  "/splash/orbit/villa.png",
  "/splash/orbit/car_key.png",
  "/splash/orbit/excavator.png",
  "/splash/orbit/iphone_rear.png",
  "/splash/orbit/land_cruiser.png",
] as const;

const NAME = { ar: "السور سيل", en: "ALSOOR SALE" } as const;
const SLOGAN = {
  ar: "سوق أكبر ، خيارات أكثر ، تجربة أفضل",
  en: "A bigger market, more choices, a better experience",
} as const;

/**
 * First-visit premium splash for the website (Flutter AppBoot skips web).
 * CSS orbit animation mirrors the app: Smoke Silver glass tubes + ice-blue trails.
 */
export function PremiumSplash({ locale }: { locale: Locale }) {
  const [visible, setVisible] = useState(true);
  const [reduceMotion, setReduceMotion] = useState(false);

  useEffect(() => {
    // Hide the SSR shell once the animated client splash mounts.
    document.getElementById("alsoor-splash-ssr")?.remove();
    try {
      if (sessionStorage.getItem("alsoor-premium-splash") === "1") {
        setVisible(false);
        return;
      }
    } catch {
      /* ignore */
    }
    const media = window.matchMedia("(prefers-reduced-motion: reduce)");
    setReduceMotion(media.matches);
    const timer = window.setTimeout(() => {
      try {
        sessionStorage.setItem("alsoor-premium-splash", "1");
      } catch {
        /* ignore */
      }
      setVisible(false);
    }, 4000);
    return () => window.clearTimeout(timer);
  }, []);

  if (!visible) return null;

  return (
    <div
      className="premium-splash"
      role="presentation"
      aria-hidden="true"
      data-locale={locale}
      data-reduced={reduceMotion ? "1" : "0"}
    >
      <div className="premium-splash-stage">
        <div className={`premium-splash-orbit${reduceMotion ? " is-static" : ""}`}>
          <div className="premium-splash-ring premium-splash-ring-outer" />
          <div className="premium-splash-ring premium-splash-ring-inner" />
          {ICONS.map((src, index) => (
            <img
              key={src}
              src={src}
              alt=""
              className="premium-splash-icon"
              style={{ "--i": String(index) } as CSSProperties}
              width={120}
              height={120}
              draggable={false}
              decoding="sync"
              fetchPriority={index === 0 ? "high" : "auto"}
            />
          ))}
        </div>
        <div className="premium-splash-copy" data-locale={locale}>
          {locale === "en" ? (
            <p className="premium-splash-english-frame premium-splash-english-primary">
              <span className="premium-splash-rule" />
              <span className="premium-splash-name">{NAME.en}</span>
              <span className="premium-splash-rule" />
            </p>
          ) : (
            <p className="premium-splash-name">{NAME.ar}</p>
          )}
          <span className="premium-splash-swoosh" aria-hidden="true" />
          <p className="premium-splash-slogan">{SLOGAN[locale]}</p>
          {locale === "ar" ? (
            <p className="premium-splash-english-frame">
              <span className="premium-splash-rule" />
              <span>ALSOOR SALE</span>
              <span className="premium-splash-rule" />
            </p>
          ) : null}
        </div>
      </div>
    </div>
  );
}
