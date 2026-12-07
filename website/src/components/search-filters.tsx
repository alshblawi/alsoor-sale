"use client";

import { useState } from "react";
import { CATEGORIES } from "@/lib/categories";
import { t, type Locale } from "@/lib/i18n";
import { CatalogFields } from "./catalog-fields";

export function SearchFilters({
  locale,
  action,
  query = "",
  category = "",
  sort = "",
  min = "",
  max = "",
  brand = "",
  model = "",
  year = "",
  hideCategory = false,
  hideSort = false,
  hideCatalog = false,
  preserved,
}: {
  locale: Locale;
  action: string;
  query?: string;
  category?: string;
  sort?: string;
  min?: string;
  max?: string;
  brand?: string;
  model?: string;
  year?: string;
  hideCategory?: boolean;
  hideSort?: boolean;
  hideCatalog?: boolean;
  preserved?: Record<string, string>;
}) {
  const copy = t(locale);
  const [selected, setSelected] = useState(category);
  return (
    <form action={action} className="panel grid gap-3 p-4 md:grid-cols-6">
      <label className="space-y-1.5 text-sm font-semibold md:col-span-2">
        <span>{copy.search}</span>
        <input name="q" defaultValue={query} placeholder={copy.search} className="field" />
      </label>
      {year ? <input type="hidden" name="year" value={year} /> : null}
      {Object.entries(preserved ?? {}).map(([key, value]) =>
        value ? <input key={key} type="hidden" name={key} value={value} /> : null,
      )}
      {hideCategory ? <input type="hidden" name="category" value={category} /> : (
        <label className="space-y-1.5 text-sm font-semibold md:col-span-2">
          <span>{copy.categories}</span>
          <select name="category" value={selected} onChange={(event) => setSelected(event.target.value)} className="field">
            <option value="">{copy.allCategories}</option>
            {CATEGORIES.map((item) => (
              <option key={item.slug} value={item.slug}>{locale === "ar" ? item.ar : item.en}</option>
            ))}
          </select>
        </label>
      )}
      {selected && !hideCatalog ? (
        <div className="grid gap-3 md:col-span-6 md:grid-cols-2">
          <CatalogFields key={`${selected}:${brand}:${model}`} slug={selected} locale={locale} defaults={{ make: brand, manufacturer: brand, brand, platform: brand, model, edition: model }} queryNames />
        </div>
      ) : null}
      {hideSort ? <input type="hidden" name="sort" value={sort || (query ? "relevance" : "newest")} /> : (
      <label className="space-y-1.5 text-sm font-semibold">
        <span>{copy.sort}</span>
        <select name="sort" defaultValue={sort || (query ? "relevance" : "newest")} className="field">
          <option value="newest">{copy.sortNewest}</option>
          <option value="oldest">{copy.sortOldest}</option>
          <option value="relevance">{copy.sortRelevance}</option>
          <option value="price_asc">{copy.sortPriceAsc}</option>
          <option value="price_desc">{copy.sortPriceDesc}</option>
          <option value="year_desc">{copy.sortYearNewest}</option>
          <option value="year_asc">{copy.sortYearOldest}</option>
          <option value="mileage_asc">{copy.sortMileageLow}</option>
          <option value="mileage_desc">{copy.sortMileageHigh}</option>
        </select>
      </label>
      )}
      <label className="space-y-1.5 text-sm font-semibold">
        <span>{copy.minPrice}</span>
        <input name="min" inputMode="decimal" defaultValue={min} className="field" dir="ltr" />
      </label>
      <label className="space-y-1.5 text-sm font-semibold">
        <span>{copy.maxPrice}</span>
        <input name="max" inputMode="decimal" defaultValue={max} className="field" dir="ltr" />
      </label>
      <div className="flex items-end">
        <button className="btn btn-primary w-full" type="submit">{copy.filters}</button>
      </div>
    </form>
  );
}
