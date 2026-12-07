"use client";

import { useEffect, useId, useRef, useState } from "react";
import { createPortal } from "react-dom";
import { useRouter } from "next/navigation";
import { brandChoices, modelChoices } from "@/lib/market-catalog";
import { t } from "@/lib/i18n";
import { placeQuickMenu, vehicleQuickYears } from "@/lib/vehicle-filters";

export function VehicleQuickFilters({
  locale,
  action,
  slug,
  brand = "",
  model = "",
  year = "",
  preserved,
}: {
  locale: "ar" | "en";
  action: string;
  slug: string;
  brand?: string;
  model?: string;
  year?: string;
  preserved: Record<string, string>;
}) {
  const router = useRouter();
  const arabic = locale === "ar";
  const brands = brandChoices(slug, brand);
  const models = modelChoices(slug, brand, model);
  const years = vehicleQuickYears();
  const go = (next: { brand?: string; model?: string; year?: string }) => {
    const params = new URLSearchParams();
    for (const [key, value] of Object.entries(preserved)) {
      if (value) params.set(key, value);
    }
    const selectedBrand = next.brand ?? brand;
    let selectedModel = next.model ?? model;
    if (next.brand != null && next.brand !== brand) {
      const allowed = new Set(modelChoices(slug, next.brand).map((choice) => choice.value));
      if (selectedModel && !allowed.has(selectedModel)) selectedModel = "";
    }
    const selectedYear = next.year ?? year;
    if (selectedBrand) params.set("brand", selectedBrand);
    if (selectedModel) params.set("model", selectedModel);
    if (selectedYear) params.set("year", selectedYear);
    const query = params.toString();
    router.push(query ? `${action}?${query}` : action);
  };
  const active = Boolean(brand || model || year);
  return (
    <div key="vehicle-quick-filters" className="flex gap-1.5 overflow-x-auto pb-1">
      <QuickSelect
        name="brand"
        label={arabic ? "الماركة" : "Brand"}
        value={brand}
        options={brands.map((choice) => ({ value: choice.value, label: arabic ? choice.ar : choice.en }))}
        onChange={(value) => go({ brand: value, model })}
        clearLabel={arabic ? "مسح" : "Clear"}
      />
      <QuickSelect
        name="model"
        label={arabic ? "الطراز" : "Model"}
        value={model}
        options={models.map((choice) => ({ value: choice.value, label: arabic ? choice.ar : choice.en }))}
        onChange={(value) => go({ model: value })}
        clearLabel={arabic ? "مسح" : "Clear"}
      />
      <QuickSelect
        name="year"
        label={arabic ? "الموديل" : "Model Year"}
        value={year}
        options={years.map((item) => ({ value: String(item), label: String(item) }))}
        onChange={(value) => go({ year: value })}
        clearLabel={arabic ? "مسح" : "Clear"}
      />
      {active ? (
        <button
          type="button"
          className="shrink-0 rounded-full border border-line px-3 py-1.5 text-sm font-bold"
          onClick={() => go({ brand: "", model: "", year: "" })}
        >
          {arabic ? "مسح التصفية" : "Clear filters"}
        </button>
      ) : null}
    </div>
  );
}

export function VehicleListingSort({
  locale,
  action,
  sort = "",
  preserved,
}: {
  locale: "ar" | "en";
  action: string;
  sort?: string;
  preserved: Record<string, string>;
}) {
  const copy = t(locale);
  return (
    <form action={action} className="w-full">
      {Object.entries(preserved).map(([key, value]) =>
        value ? <input key={key} type="hidden" name={key} value={value} /> : null,
      )}
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{locale === "ar" ? "فرز حسب" : "Sort by"}</span>
        <select
          name="sort"
          aria-label={locale === "ar" ? "فرز حسب" : "Sort by"}
          defaultValue={sort || "newest"}
          className="field w-full"
          onChange={(event) => event.currentTarget.form?.requestSubmit()}
        >
          <option value="newest">{copy.sortNewest}</option>
          <option value="oldest">{copy.sortOldest}</option>
          <option value="price_asc">{copy.sortPriceAsc}</option>
          <option value="price_desc">{copy.sortPriceDesc}</option>
          <option value="year_desc">{copy.sortYearNewest}</option>
          <option value="year_asc">{copy.sortYearOldest}</option>
          <option value="mileage_asc">{copy.sortMileageLow}</option>
          <option value="mileage_desc">{copy.sortMileageHigh}</option>
        </select>
      </label>
    </form>
  );
}

export function QuickSelect({
  name,
  label,
  value,
  options,
  onChange,
  clearLabel = "Clear",
}: {
  name: string;
  label: string;
  value: string;
  options: { value: string; label: string }[];
  onChange: (value: string) => void;
  clearLabel?: string;
}) {
  const [open, setOpen] = useState(false);
  const [box, setBox] = useState<ReturnType<typeof placeQuickMenu> | null>(null);
  const buttonRef = useRef<HTMLButtonElement>(null);
  const menuRef = useRef<HTMLDivElement>(null);
  const menuId = useId();
  const current = options.find((option) => option.value === value);
  const place = () => {
    const node = buttonRef.current;
    if (!node) return;
    const rect = node.getBoundingClientRect();
    const labels = [label, ...options.map((option) => option.label)];
    const longest = labels.reduce((wide, item) => Math.max(wide, item.length), 0);
    const arabic = document.documentElement.lang === "ar";
    setBox(placeQuickMenu({
      trigger: { left: rect.left, right: rect.right, top: rect.top, bottom: rect.bottom },
      viewport: { width: window.innerWidth, height: window.innerHeight },
      rtl: document.documentElement.dir === "rtl",
      width: longest * (arabic ? 10 : 8) + 24,
    }));
  };
  useEffect(() => {
    if (!open) return;
    place();
    const closeOnMove = (event: Event) => {
      if (event.target instanceof Node && menuRef.current?.contains(event.target)) return;
      setOpen(false);
    };
    window.addEventListener("resize", closeOnMove);
    window.addEventListener("scroll", closeOnMove, true);
    return () => {
      window.removeEventListener("resize", closeOnMove);
      window.removeEventListener("scroll", closeOnMove, true);
    };
  }, [open]);
  return (
    <div className={`flex shrink-0 items-center rounded-full border ${current ? "border-transparent bg-[#22C55E] text-white" : "border-line bg-surface text-muted"}`}>
      <button
        ref={buttonRef}
        type="button"
        name={name}
        aria-label={label}
        aria-expanded={open}
        aria-controls={menuId}
        className="flex w-max max-w-[70vw] items-center gap-0.5 rounded-full px-2 py-1 text-sm font-semibold"
        onClick={() => setOpen((next) => !next)}
      >
        <span className="min-w-0 truncate text-start">{current?.label ?? label}</span>
        <span className="shrink-0" aria-hidden="true">▾</span>
      </button>
      {current ? (
        <button
          type="button"
          aria-label={clearLabel}
          className="me-1 px-0.5 text-base leading-none"
          onClick={() => onChange("")}
        >
          ×
        </button>
      ) : null}
      {open && box && typeof document !== "undefined"
        ? createPortal(
            <div className="fixed inset-0 z-50" onClick={() => setOpen(false)}>
              <div
                id={menuId}
                ref={menuRef}
                role="listbox"
                aria-label={label}
                className="fixed overflow-y-auto rounded-2xl border border-line bg-surface py-1 text-sm text-current shadow-lg"
                style={{ left: box.left, top: box.top, width: box.width, maxHeight: box.maxHeight }}
                onClick={(event) => event.stopPropagation()}
              >
                {options.map((option) => (
                  <MenuOption
                    key={option.value}
                    label={option.label}
                    selected={option.value === value}
                    onSelect={() => {
                      setOpen(false);
                      onChange(option.value === value ? "" : option.value);
                    }}
                  />
                ))}
              </div>
            </div>,
            document.body,
          )
        : null}
    </div>
  );
}

function MenuOption({
  label,
  selected = false,
  onSelect,
}: {
  label: string;
  selected?: boolean;
  onSelect: () => void;
}) {
  return (
    <button
      type="button"
      role="option"
      aria-selected={selected}
      className="block w-full truncate px-2.5 py-1.5 text-start hover:bg-black/5"
      onClick={onSelect}
    >
      {label}
    </button>
  );
}
