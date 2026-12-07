/** Overlay mark for listing photos. Never rewrites uploaded bytes. */
export function ListingWatermark({ compact = false }: { compact?: boolean }) {
  const logo = compact ? 14 : 18;
  const text = compact ? "text-[9.5px]" : "text-[11.5px]";
  const gap = compact ? "gap-1" : "gap-1.5";
  const inset = compact ? "bottom-1.5 right-1.5" : "bottom-2.5 right-2.5";
  return (
    <span
      aria-hidden="true"
      data-testid="listing-image-watermark"
      className={`pointer-events-none absolute ${inset} z-[1] flex items-center ${gap} drop-shadow-[0_1px_6px_rgba(0,0,0,0.55)]`}
      dir="ltr"
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src="/alsoor-sale-icon.png"
        alt=""
        width={logo}
        height={logo}
        className="rounded-[3px]"
        decoding="async"
      />
      <span className={`${text} font-semibold tracking-[0.04em] text-white/95`}>ALSOOR SALE</span>
    </span>
  );
}
