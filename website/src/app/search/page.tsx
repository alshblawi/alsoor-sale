import type { Metadata } from "next";
import { saveSearch } from "@/app/actions";
import { ListingGrid } from "@/components/listing-card";
import { SearchFilters } from "@/components/search-filters";
import { errorText, t } from "@/lib/i18n";
import { countryIdForCode, searchListings } from "@/lib/listings";
import { attributeFilter } from "@/lib/market-catalog";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export const metadata: Metadata = publicMetadata({
  title: "بحث الإعلانات",
  description: "ابحث في إعلانات السور ALSOOR.",
  path: "/search",
});

function amount(value?: string) {
  if (!value?.trim()) return null;
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

export default async function SearchPage({
  searchParams,
}: {
  searchParams: Promise<{ q?: string; category?: string; sort?: string; min?: string; max?: string; brand?: string; model?: string; error?: string }>;
}) {
  const { q, category, sort, min, max, brand, model, error } = await searchParams;
  const { locale, country } = await requestPreferences();
  const copy = t(locale);
  const query = q?.trim() ?? "";
  const categorySlug = category?.trim() ?? "";
  const minPrice = amount(min);
  const maxPrice = amount(max);
  const attributes = attributeFilter(categorySlug, brand, model);
  const active = Boolean(query || categorySlug || minPrice !== null || maxPrice !== null || Object.keys(attributes).length);
  const { listings, error: searchError } = active
    ? await searchListings({
        query,
        countryCode: country,
        categorySlug: categorySlug || undefined,
        sort,
        minPrice,
        maxPrice,
        attributes,
      })
    : { listings: [], error: null };
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const retryQuery = new URLSearchParams();
  if (q) retryQuery.set("q", q);
  if (category) retryQuery.set("category", category);
  if (sort) retryQuery.set("sort", sort);
  if (min) retryQuery.set("min", min);
  if (max) retryQuery.set("max", max);
  if (brand) retryQuery.set("brand", brand);
  if (model) retryQuery.set("model", model);
  const retryHref = retryQuery.size ? `/search?${retryQuery}` : "/search";
  const countryId = await countryIdForCode(country);
  let categoryId = "";
  if (categorySlug) {
    const { data } = await supabase.from("categories").select("id").eq("slug", categorySlug).maybeSingle();
    categoryId = (data?.id as string) ?? "";
  }
  return (
    <section className="space-y-6">
      <header className="space-y-2">
        <p className="kicker">ALSOOR</p>
        <h1 className="text-2xl font-extrabold tracking-tight">{copy.search}</h1>
        {query ? <p className="text-muted">{query}</p> : <p className="text-muted">{copy.searchPrompt}</p>}
      </header>
      <SearchFilters locale={locale} action="/search" query={query} category={categorySlug} sort={sort} min={min} max={max} brand={brand} model={model} />
      {error || searchError ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, error || searchError || "")} <a className="font-bold underline" href={retryHref}>{copy.retry}</a></p> : null}
      {active && user ? (
        <form action={saveSearch} className="panel flex flex-col gap-3 p-4 sm:flex-row sm:items-end">
          <input type="hidden" name="query" value={query} />
          <input type="hidden" name="category" value={categoryId} />
          <input type="hidden" name="country_id" value={countryId ?? ""} />
          <input type="hidden" name="min_price" value={min ?? ""} />
          <input type="hidden" name="max_price" value={max ?? ""} />
          <input type="hidden" name="category_slug" value={categorySlug} />
          <input type="hidden" name="brand" value={brand ?? ""} />
          <input type="hidden" name="model" value={model ?? ""} />
          <label className="min-w-0 flex-1 space-y-1.5 text-sm font-semibold">
            <span>{copy.saveSearch}</span>
            <input name="name" defaultValue={query} maxLength={80} className="field" />
          </label>
          <button className="btn btn-line" type="submit">{copy.saveSearch}</button>
        </form>
      ) : null}
      {active && !(error || searchError) ? <ListingGrid listings={listings} locale={locale} priorityCount={2} /> : null}
    </section>
  );
}
