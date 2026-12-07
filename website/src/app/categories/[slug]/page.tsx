import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { JsonLd } from "@/components/json-ld";
import { CategoryGrid } from "@/components/category-grid";
import { CategoryIconFrame } from "@/components/category-photo";
import { ListingStack } from "@/components/listing-card";
import { CarBusinessSection } from "@/components/car-business-section";
import { CategoryNav } from "@/components/site-chrome";
import { StoreDirectory } from "@/components/digital-store";
import { CategoryQuickFilters } from "@/components/category-quick-filters";
import { VehicleListingSort, VehicleQuickFilters } from "@/components/vehicle-quick-filters";
import { categoryBySlug, categoryLabel } from "@/lib/categories";
import { errorText, t } from "@/lib/i18n";
import { listPublicStores } from "@/lib/digital-stores";
import { carBusinessDirectoryPath, listCarBusinesses } from "@/lib/car-businesses";
import { carBusinessPublicName } from "@/lib/car-business-ownership";
import { categoryListings, categoryRecord, childCategories } from "@/lib/listings";
import { attributeFilter, catalogCategory, categoryPageGroups, categoryParentSlug } from "@/lib/market-catalog";
import { listingQuickQuery } from "@/lib/listing-quick-filters";
import { vehicleQuickFilterSlugs, vehicleYear } from "@/lib/vehicle-filters";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";
import { SITE_URL } from "@/lib/site";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const known = categoryBySlug(slug);
  const category = known ?? catalogCategory(slug) ?? (await categoryRecord(slug));
  if (!category) return {};
  return publicMetadata({
    title: `${category.ar} | ${category.en}`,
    description: `إعلانات ${category.ar} على السور ALSOOR.`,
    path: `/categories/${slug}`,
  });
}

function categoryCardHref(slug: string) {
  if (slug === "vehicles-dealerships") return carBusinessDirectoryPath("dealership");
  if (slug === "vehicles-agencies") return carBusinessDirectoryPath("agency");
  if (slug === "vehicles-rentals") return carBusinessDirectoryPath("rental");
  return `/categories/${slug}`;
}

function amount(value?: string) {
  if (!value?.trim()) return null;
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

export default async function CategoryPage({
  params,
  searchParams,
}: {
  params: Promise<{ slug: string }>;
  searchParams: Promise<{ q?: string; sort?: string; min?: string; max?: string; brand?: string; model?: string; year?: string; sub?: string; ads?: string; condition?: string; bedrooms?: string; bathrooms?: string; area_sqm?: string; furnished?: string; storage?: string; size?: string; listing_purpose?: string; property_type?: string; job_classification?: string; employment_type?: string; work_mode?: string; salary?: string }>;
}) {
  const { slug } = await params;
  const filters = await searchParams;
  if (slug === "digital-stores") {
    const { locale } = await requestPreferences();
    const listed = await listPublicStores(filters.q ?? "");
    return <StoreDirectory locale={locale} stores={listed.stores} query={filters.q ?? ""} error={listed.error ? errorText(locale, listed.error) : null} />;
  }
  const category = categoryBySlug(slug) ?? catalogCategory(slug) ?? (await categoryRecord(slug));
  if (!category) notFound();
  const { locale, country } = await requestPreferences();
  const groups = categoryPageGroups(slug, await childCategories(slug));
  const cardGroups = groups
    .map((group) => ({
      ...group,
      items: group.items.map((item) => ({ ...item, href: categoryCardHref(item.slug) })),
    }))
    .filter((group) => group.items.length > 0);
  const query = filters.q?.trim() ?? "";
  const searching = query.length > 0;
  const showCards = cardGroups.length > 0 && filters.ads !== "1" && slug !== "vehicles-rentals" && !searching;
  const listingSlug = filters.sub && !showCards ? filters.sub : slug;
  const parentSlug = categoryParentSlug(slug);
  const parent = parentSlug ? catalogCategory(parentSlug) : null;
  const quick = listingQuickQuery(listingSlug, filters);
  const attributes = { ...attributeFilter(listingSlug, filters.brand, filters.model), ...quick.attributes };
  const year = vehicleYear(filters.year);
  const { listings, error } = await categoryListings(country, listingSlug, {
    sort: filters.sort,
    minPrice: amount(filters.min),
    maxPrice: amount(filters.max),
    query,
    attributes,
    minimums: quick.minimums,
    condition: filters.condition,
    year,
  });
  const rentalOffices = slug === "vehicles-rentals" ? await listCarBusinesses("rental", query) : null;
  const name = categoryBySlug(slug)
    ? categoryLabel(slug, locale)
    : locale === "ar"
      ? category.ar
      : category.en;
  const other = locale === "ar" ? category.en : category.ar;
  return (
    <section className="space-y-5">
      <JsonLd
        data={{
          "@context": "https://schema.org",
          "@type": "BreadcrumbList",
          itemListElement: [
            { "@type": "ListItem", position: 1, name: "ALSOOR", item: SITE_URL },
            { "@type": "ListItem", position: 2, name: "Categories", item: `${SITE_URL}/categories` },
            ...(parent
              ? [{ "@type": "ListItem", position: 3, name: locale === "ar" ? parent.ar : parent.en, item: `${SITE_URL}/categories/${parent.slug}` }]
              : []),
            { "@type": "ListItem", position: parent ? 4 : 3, name, item: `${SITE_URL}/categories/${slug}` },
          ],
        }}
      />
      <CategoryNav locale={locale} active={slug} />
      <header className="flex items-center gap-3">
        <CategoryIconFrame slug={slug} en={category.en} ar={category.ar} alt="" className="h-14 w-14 shrink-0 rounded-[14px]" />
        <div>
          {parent ? (
            <p className="text-sm text-muted">
              <Link href={`/categories/${parent.slug}`} className="hover:underline">
                {locale === "ar" ? parent.ar : parent.en}
              </Link>
            </p>
          ) : null}
          <h1 className="text-2xl font-extrabold">{name}</h1>
          <p className="text-sm text-muted">{other}</p>
        </div>
      </header>
      <form action={`/categories/${slug}`} className="mx-auto flex min-w-0 max-w-3xl" role="search">
        <label className="sr-only" htmlFor="category-q">{t(locale).homeSearch}</label>
        <input
          id="category-q"
          name="q"
          defaultValue={query}
          placeholder={t(locale).homeSearch}
          className="field h-14 w-full rounded-full border-[#e6e6e6] bg-white px-5 text-[#000000] shadow-[0_10px_24px_rgba(0,0,0,0.06)] dark:border-[#3a3a3f] dark:bg-[#18181b] dark:text-white"
        />
        {filters.sort ? <input type="hidden" name="sort" value={filters.sort} /> : null}
        {filters.brand ? <input type="hidden" name="brand" value={filters.brand} /> : null}
        {filters.model ? <input type="hidden" name="model" value={filters.model} /> : null}
        {filters.year ? <input type="hidden" name="year" value={filters.year} /> : null}
        {filters.min ? <input type="hidden" name="min" value={filters.min} /> : null}
        {filters.max ? <input type="hidden" name="max" value={filters.max} /> : null}
        {filters.ads ? <input type="hidden" name="ads" value={filters.ads} /> : null}
        {filters.sub ? <input type="hidden" name="sub" value={filters.sub} /> : null}
      </form>
      {showCards ? (
        <div className="space-y-6">
          {cardGroups.map((group) => (
            <section key={`${group.en}-${group.ar}`} className="space-y-3">
              {group.en || group.ar ? (
                <h2 className="text-lg font-extrabold">{locale === "ar" ? group.ar : group.en}</h2>
              ) : null}
              <CategoryGrid locale={locale} featured items={group.items} />
            </section>
          ))}
          <p>
            <Link href={`/categories/${slug}?ads=1`} className="text-sm font-bold underline">
              {locale === "ar" ? "كل الإعلانات" : "All advertisements"}
            </Link>
          </p>
        </div>
      ) : null}
      {showCards ? null : vehicleQuickFilterSlugs.has(listingSlug) ? (
        <>
          <VehicleQuickFilters
            locale={locale}
            action={`/categories/${listingSlug}`}
            slug={listingSlug}
            brand={filters.brand}
            model={filters.model}
            year={year == null ? "" : String(year)}
            preserved={{
              ...(query ? { q: query } : {}),
              ...(filters.sort ? { sort: filters.sort } : {}),
              ...(filters.min ? { min: filters.min } : {}),
              ...(filters.max ? { max: filters.max } : {}),
            }}
          />
          <VehicleListingSort
            locale={locale}
            action={`/categories/${listingSlug}`}
            sort={filters.sort}
            preserved={{
              ...(query ? { q: query } : {}),
              ...(filters.brand ? { brand: filters.brand } : {}),
              ...(filters.model ? { model: filters.model } : {}),
              ...(year == null ? {} : { year: String(year) }),
              ...(filters.min ? { min: filters.min } : {}),
              ...(filters.max ? { max: filters.max } : {}),
            }}
          />
        </>
      ) : (
        <>
          <CategoryQuickFilters
            locale={locale}
            action={`/categories/${listingSlug}`}
            slug={listingSlug}
            values={{
              brand: filters.brand ?? "",
              model: filters.model ?? "",
              condition: filters.condition ?? "",
              min: filters.min ?? "",
              bedrooms: filters.bedrooms ?? "",
              bathrooms: filters.bathrooms ?? "",
              area_sqm: filters.area_sqm ?? "",
              furnished: filters.furnished ?? "",
              storage: filters.storage ?? "",
              size: filters.size ?? "",
              listing_purpose: filters.listing_purpose ?? "",
              property_type: filters.property_type ?? "",
              job_classification: filters.job_classification ?? "",
              employment_type: filters.employment_type ?? "",
              work_mode: filters.work_mode ?? "",
              salary: filters.salary ?? "",
            }}
            preserved={{
              ...(query ? { q: query } : {}),
              ...(filters.sort ? { sort: filters.sort } : {}),
              ...(filters.max ? { max: filters.max } : {}),
            }}
          />
          <VehicleListingSort
            locale={locale}
            action={`/categories/${listingSlug}`}
            sort={filters.sort}
            preserved={{
              ...(query ? { q: query } : {}),
              ...(filters.brand ? { brand: filters.brand } : {}),
              ...(filters.model ? { model: filters.model } : {}),
              ...(filters.min ? { min: filters.min } : {}),
              ...(filters.max ? { max: filters.max } : {}),
              ...(filters.condition ? { condition: filters.condition } : {}),
              ...(filters.bedrooms ? { bedrooms: filters.bedrooms } : {}),
              ...(filters.bathrooms ? { bathrooms: filters.bathrooms } : {}),
              ...(filters.area_sqm ? { area_sqm: filters.area_sqm } : {}),
              ...(filters.furnished ? { furnished: filters.furnished } : {}),
              ...(filters.storage ? { storage: filters.storage } : {}),
              ...(filters.size ? { size: filters.size } : {}),
              ...(filters.listing_purpose ? { listing_purpose: filters.listing_purpose } : {}),
              ...(filters.property_type ? { property_type: filters.property_type } : {}),
              ...(filters.job_classification ? { job_classification: filters.job_classification } : {}),
              ...(filters.employment_type ? { employment_type: filters.employment_type } : {}),
              ...(filters.work_mode ? { work_mode: filters.work_mode } : {}),
              ...(filters.salary ? { salary: filters.salary } : {}),
            }}
          />
        </>
      )}
      {slug === "vehicles" ? <CarBusinessSection locale={locale} /> : null}
      {rentalOffices ? (
        <div className="space-y-3">
          <h2 className="text-lg font-extrabold">{locale === "ar" ? "مكاتب تأجير السيارات" : "Car Rental Offices"}</h2>
          {rentalOffices.error ? (
            <p role="alert" className="text-sm text-[var(--danger)]">{rentalOffices.error}</p>
          ) : rentalOffices.businesses.length === 0 ? (
            <p className="text-sm text-muted">{locale === "ar" ? "لا توجد مكاتب بعد." : "No offices yet."}</p>
          ) : (
            <ul className="grid grid-cols-2 gap-3 sm:grid-cols-4">
              {rentalOffices.businesses.map((office) => (
                <li key={office.id}>
                  <Link href={`${carBusinessDirectoryPath("rental")}/${office.slug}`} className="flex h-full flex-col items-center gap-2 text-center">
                    <span className="flex h-20 w-20 items-center justify-center overflow-hidden rounded-2xl">
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img src={office.logoUrl ?? "/categories/vehicles-rentals.png"} alt="" className="h-full w-full object-contain" />
                    </span>
                    <span className="line-clamp-2 text-sm font-bold">{carBusinessPublicName(office.kind, office.name, locale)}</span>
                  </Link>
                </li>
              ))}
            </ul>
          )}
        </div>
      ) : null}
      {showCards ? null : error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, error)} <a className="font-bold underline" href={`/categories/${slug}`}>{t(locale).retry}</a></p> : <ListingStack listings={listings} locale={locale} priorityCount={2} />}
    </section>
  );
}

