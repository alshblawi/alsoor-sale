import catalogJson from "./market-catalog.json" with { type: "json" };

const imageOnlyVehicleSlugs = new Set([
  "vehicles-electrical-repairs",
  "vehicles-mechanical-repairs",
  "vehicles-tinting",
  "vehicles-paint-protection",
  "vehicles-remote-programming",
  "vehicles-towing",
  "vehicles-insurance",
  "vehicles-shipping",
  "vehicles-driving-schools",
  "vehicles-boat-services",
  "vehicles-services-other",
  "real-estate-offices",
]);

type CatalogFile = {
  subcategories: { slug: string; parent?: string; en: string; ar: string }[];
};

const catalog = catalogJson as CatalogFile;

/// Services, contracting, rental offices, and the listed vehicle services.
export function isImageOnlyListingSlug(slug: string) {
  if (slug === "services" || slug.startsWith("services-")) return true;
  if (slug === "contracting" || slug.startsWith("contracting-")) return true;
  if (imageOnlyVehicleSlugs.has(slug)) return true;
  for (const root of imageOnlyVehicleSlugs) {
    if (slug.startsWith(`${root}-`)) return true;
  }
  return false;
}

/// Category name stored as the required title. The seller never types it.
export function imageOnlyListingTitle(slug: string, locale: "ar" | "en") {
  return subcategoryListingTitle(slug, locale);
}

/// A typed title is kept. An empty title becomes the selected subcategory name.
export function storedListingTitle(typed: string, slug: string, locale: "ar" | "en") {
  const entered = typed.trim();
  if (entered) return entered;
  return subcategoryListingTitle(slug, locale);
}

/// Subcategory or parent category name that satisfies the title column.
///
/// A catalog name shorter than 3 characters is joined with its real parent
/// category name. No sample or placeholder copy is added.
export function subcategoryListingTitle(slug: string, locale: "ar" | "en") {
  const row = catalog.subcategories.find((item) => item.slug === slug);
  const preferred = (row ? (locale === "ar" ? row.ar : row.en) : parentName(slug, locale)).trim();
  const direct = fitTitle(preferred);
  if (direct) return direct;
  const parent = parentName(
    slug === "electronics-playstation" ? "games" : (row?.parent ?? slug.split("-")[0] ?? slug),
    locale,
  );
  const combined = fitTitle(`${preferred} ${parent}`.trim());
  if (combined) return combined;
  const alternate = row ? (locale === "ar" ? row.en : row.ar).trim() : "";
  return fitTitle(alternate) ?? fitTitle(slug.replaceAll("-", " ")) ?? preferred;
}

function fitTitle(value: string) {
  const text = value.trim();
  if (text.length >= 3 && text.length <= 120) return text;
  if (text.length > 120) return text.slice(0, 120);
  return "";
}

const parentNames: Record<string, { en: string; ar: string }> = {
  vehicles: { en: "Vehicles", ar: "سيارات ومركبات" },
  "real-estate": { en: "Real Estate", ar: "عقارات" },
  electronics: { en: "Electronics", ar: "إلكترونيات" },
  contracting: { en: "Contracting", ar: "مقاولات" },
  services: { en: "Services", ar: "خدمات" },
  camping: { en: "Camping", ar: "تخييم" },
  sports: { en: "Sports", ar: "رياضة" },
  animals: { en: "Animals", ar: "حيوانات" },
  "agriculture": { en: "Agriculture, Nurseries & Gardens", ar: "الزراعة والمشاتل والحدائق" },
  "fashion-women": { en: "Women", ar: "النساء" },
  "fashion-children": { en: "Kids", ar: "الأطفال" },
  "fashion-family": { en: "Fashion", ar: "الأزياء" },
  "fashion-men": { en: "Men", ar: "الرجال" },
  "fashion-toys": { en: "Children's Toys", ar: "ألعاب الأطفال" },
  games: { en: "Games", ar: "الألعاب" },
  gifts: { en: "Gifts", ar: "هدايا" },
  furniture: { en: "Furniture", ar: "أثاث" },
  jobs: { en: "Jobs", ar: "وظائف" },
  education: { en: "Education", ar: "تعليم" },
  "digital-stores": { en: "Digital Stores", ar: "متاجر رقمية" },
  miscellaneous: { en: "Miscellaneous", ar: "متنوعات" },
};

function parentName(slug: string, locale: "ar" | "en") {
  const category = parentNames[slug];
  if (!category) return "";
  return category[locale];
}
