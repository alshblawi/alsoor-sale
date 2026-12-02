"use client";

import { useState } from "react";
import { t, type Locale } from "@/lib/i18n";

export const pinPlans = [
  { days: 7, was: "KD 3.000", price: "KD 0.500", percent: 83 },
  { days: 14, was: "KD 6.000", price: "KD 1.000", percent: 83 },
  { days: 30, was: "KD 10.000", price: "KD 2.000", percent: 80 },
] as const;

export function PinOffer({
  locale,
  onSkip,
  onClose,
}: {
  locale: Locale;
  onSkip: () => void;
  onClose: () => void;
}) {
  const copy = t(locale);
  const [selected, setSelected] = useState<number | null>(null);
  const arabic = locale === "ar";
  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/50 p-3 sm:items-center" role="presentation">
      <section
        role="dialog"
        aria-modal="true"
        aria-labelledby="pin-offer-title"
        dir={arabic ? "rtl" : "ltr"}
        className="panel max-h-[92vh] w-full max-w-lg overflow-auto p-5"
      >
        <div className="mb-3 flex items-center justify-between">
          <button type="button" className="btn btn-line h-10 px-3" onClick={onClose}>
            {arabic ? "رجوع" : "Back"}
          </button>
        </div>
        <div className="mx-auto mb-3 flex h-16 w-16 items-center justify-center rounded-full bg-[#2F80ED] text-white">
          <span aria-hidden="true">📌</span>
        </div>
        <h2 id="pin-offer-title" className="text-center text-2xl font-extrabold">{copy.pinOfferTitle}</h2>
        <p className="mt-2 text-center text-sm text-muted">{copy.pinOfferBody}</p>
        <div className="mt-5 space-y-4">
          {pinPlans.map((plan) => {
            const active = selected === plan.days;
            const days = `${plan.days} ${copy.pinOfferDays}`;
            const badge = arabic ? `${copy.pinOfferOff} ${plan.percent}%` : `${plan.percent}% ${copy.pinOfferOff}`;
            return (
              <button
                key={plan.days}
                type="button"
                data-testid={`pin-plan-${plan.days}`}
                onClick={() => setSelected(plan.days)}
                className={`flex w-full items-center gap-4 rounded-2xl border bg-surface px-4 py-3.5 text-start ${active ? "border-[#22C55E] border-2" : "border-line"}`}
              >
                <span className={active ? "text-[#22C55E]" : "text-muted"}>{active ? "●" : "○"}</span>
                <span className="min-w-0 flex-1">
                  <span className="block font-extrabold">{days}</span>
                  <span className="mt-2 flex flex-col items-start gap-0.5">
                    <span className="relative inline-flex text-[13px] font-semibold leading-none text-[#8E8E93]">
                      <span dir="ltr" data-testid={`pin-was-${plan.days}`}>{plan.was}</span>
                      <svg aria-hidden="true" className="pointer-events-none absolute inset-0 h-full w-full" viewBox="0 0 100 100" preserveAspectRatio="none">
                        <line x1="0" y1="68" x2="100" y2="32" stroke="#E53935" strokeWidth="1.5" strokeLinecap="round" vectorEffect="non-scaling-stroke" />
                      </svg>
                    </span>
                    <span dir="ltr" data-testid={`pin-price-${plan.days}`} className="text-[22px] font-extrabold leading-none text-[#2F80ED]">{plan.price}</span>
                  </span>
                </span>
                <span className="inline-flex min-h-7 min-w-[4.75rem] shrink-0 items-center justify-center rounded-full bg-[#E53935] px-2.5 py-1 text-center text-xs font-extrabold leading-none text-white">{badge}</span>
              </button>
            );
          })}
        </div>
        <button
          type="button"
          data-testid="pin-offer-pay"
          disabled
          className="btn btn-primary mt-5 w-full disabled:opacity-40"
        >
          {copy.pinOfferPay}
        </button>
        <button type="button" data-testid="pin-offer-skip" className="mt-2 w-full py-3 text-sm font-semibold" onClick={onSkip}>
          {copy.pinOfferSkip}
        </button>
      </section>
    </div>
  );
}

/// Later purchase from My Listings. The website never charges and never pins.
export function PinListingButton({ locale }: { locale: Locale }) {
  const copy = t(locale);
  const [open, setOpen] = useState(false);
  return (
    <>
      <button type="button" className="btn btn-line h-10 px-3 text-sm" onClick={() => setOpen(true)}>
        {copy.pinOfferLater}
      </button>
      {open ? (
        <PinOffer
          locale={locale}
          onClose={() => setOpen(false)}
          onSkip={() => setOpen(false)}
        />
      ) : null}
    </>
  );
}
