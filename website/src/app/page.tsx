import Link from "next/link";
import { unstable_cache } from "next/cache";
import { cookies, headers } from "next/headers";
import { HomeStoryRow } from "@/components/home-stories";
import { AdBanner } from "@/components/site-chrome";
import { CategoryGrid } from "@/components/category-grid";
import { HomeListingSections } from "@/components/home-listings";
import { RememberRecommendations } from "@/components/remember-recommendations";
import { errorText, t, type Locale } from "@/lib/i18n";
import { loadHomeBanners } from "@/lib/banners";
import { loadHomeListings, type HomeFeedCursors, type HomeFeedFlags } from "@/lib/home-feed";
import type { ListingCard } from "@/lib/listings";
import { homeMetadata } from "@/lib/metadata";
import { homeSloganVisible } from "@/lib/home-slogan";
import { requestPreferences } from "@/lib/preferences";
import { HEADER_WORDMARK } from "@/lib/site";
import { createPublicClient } from "@/lib/supabase/server";

export const metadata = homeMetadata;

const homeBanners = unstable_cache(
  async (country: string, locale: Locale) => loadHomeBanners(country, locale),
  ["home-banners"],
  { revalidate: 30 },
);

export default async function HomePage({
  searchParams,
}: {
  searchParams: Promise<{ notice?: string }>;
}) {
  const { notice } = await searchParams;
  const { locale, country } = await requestPreferences();
  const copy = t(locale);
  const showSlogan = await homeSloganVisible();
  const headerStore = await headers();
  const cookieStore = await cookies();
  const sessionId = headerStore.get("x-alsoor-visit") ?? cookieStore.get("alsoor-visit")?.value ?? "";
  let listings: ListingCard[] = [];
  let pinned: ListingCard[] = [];
  let electronics: ListingCard[] = [];
  let vehicles: ListingCard[] = [];
  let services: ListingCard[] = [];
  let cursors: HomeFeedCursors = {
    recommended: null,
    pinned: null,
    electronics: null,
    vehicles: null,
    services: null,
  };
  let hasMore: HomeFeedFlags = {
    recommended: false,
    pinned: false,
    electronics: false,
    vehicles: false,
    services: false,
  };
  let sectionErrors: HomeFeedFlags = {
    recommended: false,
    pinned: false,
    electronics: false,
    vehicles: false,
    services: false,
  };
  let banners: Awaited<ReturnType<typeof loadHomeBanners>> = [];
  let stories: { id: string }[] = [];
  let error: string | null = null;
  let issuedAt = Date.now();
  let persist = false;
  try {
    const [home, bannerRows] = await Promise.all([
      loadHomeListings(
        country,
        sessionId,
        cookieStore.get("alsoor-rec")?.value,
        cookieStore.get("alsoor-seen")?.value,
      ),
      homeBanners(country, locale),
    ]);
    banners = bannerRows;
    listings = home.listings;
    pinned = home.pinned;
    electronics = home.electronics;
    vehicles = home.vehicles;
    services = home.services;
    cursors = home.cursors;
    hasMore = home.hasMore;
    sectionErrors = {
      recommended: Boolean(home.errors.recommended),
      pinned: Boolean(home.errors.pinned),
      electronics: Boolean(home.errors.electronics),
      vehicles: Boolean(home.errors.vehicles),
      services: Boolean(home.errors.services),
    };
    issuedAt = home.issuedAt;
    persist = home.persist;
    error = home.error;
  } catch (caught) {
    error = caught instanceof Error ? caught.message : null;
    sectionErrors = {
      recommended: true,
      pinned: true,
      electronics: true,
      vehicles: true,
      services: true,
    };
  }
  try {
    const storyRows = await createPublicClient()
      .from("official_stories")
      .select("id")
      .order("created_at", { ascending: false })
      .limit(12);
    stories = (storyRows.data ?? [])
      .map((row) => ({ id: String(row.id) }))
      .filter((row) => row.id.length > 0);
  } catch {
    stories = [];
  }
  return (
    <div className="home-sky space-y-5">
      {notice === "verified" ? <p className="rounded-xl bg-[var(--media)] px-4 py-3 text-sm font-semibold text-[var(--ok)]">{copy.otpVerified}</p> : null}
      <section className="home-fortress overflow-hidden rounded-[28px] px-4 pb-5 pt-6 sm:px-8 sm:pb-8 sm:pt-8">
        <div className="relative text-[clamp(1.5rem,7.5vw,3rem)] leading-none">
          <p dir="ltr" className="absolute left-1/2 top-0 w-screen -translate-x-1/2 whitespace-nowrap text-center text-[clamp(1.5rem,7.5vw,3rem)] font-black leading-none tracking-tight text-foreground">{HEADER_WORDMARK}</p>
          <span dir="ltr" className="invisible block text-center font-black leading-none" aria-hidden="true">{HEADER_WORDMARK}</span>
        </div>
        <HomeStoryRow stories={stories} />
        {showSlogan ? (
          <h1 className="mx-auto mt-4 max-w-3xl text-center text-3xl font-extrabold tracking-tight text-foreground sm:text-5xl" dir={locale === "ar" ? "rtl" : "ltr"} lang={locale}>{copy.heroTitle}</h1>
        ) : null}
        <form action="/search" className="mx-auto mt-4 flex min-w-0 max-w-3xl" role="search">
          <label className="sr-only" htmlFor="home-q">{copy.homeSearch}</label>
          <input id="home-q" name="q" placeholder={copy.homeSearch} className="field h-14 w-full rounded-full border-[#e6e6e6] bg-white px-5 text-[#000000] shadow-[0_10px_24px_rgba(0,0,0,0.06)]" />
        </form>
      </section>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, error)} <Link className="font-bold underline" href="/">{copy.retry}</Link></p> : null}
      <div>
        <AdBanner locale={locale} banners={banners} />
        <div className={banners.length > 0 ? "mt-8" : undefined}>
          <HomeListingSections
            locale={locale}
            recommended={listings}
            pinned={pinned}
            electronics={electronics}
            vehicles={vehicles}
            services={services}
            cursors={cursors}
            hasMore={hasMore}
            sectionErrors={sectionErrors}
          />
        </div>
      </div>
      <section className="space-y-2.5">
        <h2 className="text-lg font-extrabold tracking-tight">{copy.categories}</h2>
        <CategoryGrid locale={locale} />
      </section>
      <RememberRecommendations
        sessionId={sessionId}
        ids={listings.map((listing) => listing.id)}
        issuedAt={issuedAt}
        persist={persist}
      />
    </div>
  );
}
