"use client";

import { useState, type ReactNode } from "react";

type BannerView = "active" | "ended";

export function BannerTabs({ initialView, label, tabs }: {
  initialView: BannerView;
  label: string;
  tabs: { id: BannerView; label: string; count: number; panel: ReactNode }[];
}) {
  const [view, setView] = useState(initialView);

  function select(id: BannerView) {
    setView(id);
    const url = new URL(window.location.href);
    url.searchParams.set("bannerView", id);
    window.history.replaceState(null, "", url);
  }

  return (
    <>
      <div role="group" aria-label={label} className="grid grid-cols-2 gap-1 rounded-xl border border-line bg-surface p-1">
        {tabs.map(({ id, label: title, count }) => (
          <button key={id} type="button" aria-controls={"banners-" + id} aria-pressed={view === id}
            onClick={() => select(id)}
            className={"rounded-lg px-3 py-2 text-center font-bold " + (view === id ? "bg-foreground text-background" : "text-muted")}>
            {title} <span className="tabular-nums">({count})</span>
          </button>
        ))}
      </div>
      <div className="grid">
        {tabs.map(({ id, panel }) => (
          <div key={id} id={"banners-" + id} aria-hidden={view !== id} inert={view !== id}
            className={"col-start-1 row-start-1 min-w-0 " + (view === id ? "" : "invisible")}>
            {panel}
          </div>
        ))}
      </div>
    </>
  );
}
