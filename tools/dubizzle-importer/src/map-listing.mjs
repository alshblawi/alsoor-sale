const PATH_TO_SLUG = [
  [/new-cars|cars-new/, "vehicles-new-cars"],
  [/used-cars|cars-for-sale|cars\b/, "vehicles-used-cars"],
  [/classic-cars/, "vehicles-classic-cars"],
  [/motorcycles|motorbikes/, "vehicles-motorcycles"],
  [/boats/, "vehicles-boats"],
  [/trucks|heavy-vehicles|heavy-equipment/, "vehicles-trucks"],
  [/apartments-for-rent|apartments/, "real-estate-apartments"],
  [/villas/, "real-estate-villas"],
  [/land|plots/, "real-estate-land"],
  [/offices/, "real-estate-offices"],
  [/chalets/, "real-estate-chalets"],
  [/mobile-phones|iphone|samsung-galaxy/, "electronics-phones-other"],
  [/laptops/, "electronics-laptops"],
  [/tablets/, "electronics-tablets"],
  [/tvs|televisions/, "electronics-televisions"],
  [/appliances/, "electronics-appliances"],
  [/furniture/, "furniture-other"],
  [/jobs|vacancies/, "jobs-vacancies"],
  [/services/, "services-other"],
  [/pets|animals/, "animals-other"],
  [/sports/, "sports-other"],
  [/fashion|clothing/, "fashion-clothing"],
];

const BRAND_SLUG = [
  [/iphone|apple/, "electronics-iphone"],
  [/samsung/, "electronics-samsung"],
  [/huawei/, "electronics-huawei"],
  [/xiaomi|redmi/, "electronics-xiaomi"],
];

export function categorySlugFor(url, title = "") {
  const path = decodeURIComponent(String(url ?? "")).toLowerCase();
  const label = `${path} ${String(title).toLowerCase()}`;
  if (path.includes("mobile-phones") || path.includes("/phones")) {
    for (const [pattern, slug] of BRAND_SLUG) {
      if (pattern.test(label)) return slug;
    }
  }
  for (const [pattern, slug] of PATH_TO_SLUG) {
    if (pattern.test(path)) return slug;
  }
  return null;
}

export function conditionFor(text) {
  const value = String(text ?? "").toLowerCase();
  if (/brand new|\bnew\b|جديد/.test(value)) return "new";
  if (/like new|كالجديد/.test(value)) return "like_new";
  if (/refurbished|مجدد/.test(value)) return "refurbished";
  if (/for parts|قطع غيار/.test(value)) return "for_parts";
  if (/used|مستعمل/.test(value)) return "used";
  return "not_applicable";
}

export function priceKwd(text) {
  const match = String(text ?? "").replace(/,/g, "").match(/(?:kd|kwd|د\.?\s*ك)\s*([0-9]+(?:\.[0-9]{1,3})?)/i)
    ?? String(text ?? "").replace(/,/g, "").match(/([0-9]+(?:\.[0-9]{1,3})?)\s*(?:kd|kwd|د\.?\s*ك)/i);
  if (!match) return null;
  const price = Number(match[1]);
  if (!Number.isFinite(price) || price < 0 || price > 999999999.999) return null;
  return Math.round(price * 1000) / 1000;
}

export function draftListing(listing, phone) {
  const title = String(listing.title ?? "").trim().slice(0, 120);
  const description = String(listing.description ?? "").trim().slice(0, 5000);
  return {
    status: "draft",
    publish: false,
    title,
    description,
    price_kwd: listing.priceKwd,
    is_negotiable: false,
    condition: listing.condition ?? "not_applicable",
    attributes: {},
    specifications_pending_review: listing.specifications ?? {},
    contact_phone: phone,
    contact_phone_published: false,
    category_slug: listing.categorySlug,
    country_code: "KW",
    city_name: listing.cityName ?? null,
    latitude: null,
    longitude: null,
    source: {
      site: "dubizzle.com.kw",
      id: listing.sourceId,
      url: listing.sourceUrl,
    },
  };
}
