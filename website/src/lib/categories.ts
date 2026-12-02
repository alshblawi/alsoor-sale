import catalogJson from "./market-catalog.json" with { type: "json" };

export type Category = {
  slug: string;
  emoji: string;
  en: string;
  ar: string;
};

export const CATEGORIES: Category[] = [
  { slug: "vehicles", emoji: "🚗", en: "Vehicles", ar: "سيارات ومركبات" },
  { slug: "real-estate", emoji: "🏠", en: "Real Estate", ar: "عقارات" },
  { slug: "electronics", emoji: "💻", en: "Electronics", ar: "إلكترونيات" },
  { slug: "contracting", emoji: "👷🏻‍♂️", en: "Contracting", ar: "مقاولات" },
  { slug: "digital-stores", emoji: "🛍️", en: "Digital Stores", ar: "متاجر رقمية" },
  { slug: "camping", emoji: "🏕️", en: "Camping", ar: "تخييم" },
  { slug: "sports", emoji: "🏀", en: "Sports", ar: "رياضة" },
  { slug: "fashion-family", emoji: "👕", en: "Fashion", ar: "الأزياء" },
  { slug: "gifts", emoji: "🎁", en: "Gifts", ar: "هدايا" },
  { slug: "furniture", emoji: "🛋️", en: "Furniture", ar: "أثاث" },
  { slug: "jobs", emoji: "💼", en: "Jobs", ar: "وظائف" },
  { slug: "services", emoji: "🛎️", en: "Services", ar: "خدمات" },
  { slug: "animals", emoji: "🐾", en: "Animals", ar: "حيوانات" },
  { slug: "agriculture", emoji: "🌿", en: "Agriculture, Nurseries & Gardens", ar: "الزراعة والمشاتل والحدائق" },
  { slug: "education", emoji: "📚", en: "Education", ar: "تعليم" },
  { slug: "fashion-toys", emoji: "🧸", en: "Children's Toys", ar: "ألعاب الأطفال" },
  { slug: "miscellaneous", emoji: "🏷️", en: "Miscellaneous", ar: "متنوعات" },
];

export function categoryBySlug(slug: string) {
  return CATEGORIES.find((category) => category.slug === slug) ?? null;
}

const catalogParents = new Map(
  (catalogJson.subcategories as { slug: string; parent: string }[]).map((item) => [item.slug, item.parent]),
);

export function categoryLabel(slug: string, locale: "ar" | "en") {
  const exact = categoryBySlug(slug);
  const parent = categoryBySlug(catalogParents.get(slug) ?? "");
  const category =
    exact ??
    parent ??
    CATEGORIES.filter((item) => slug.startsWith(`${item.slug}-`)).sort(
      (a, b) => b.slug.length - a.slug.length,
    )[0];
  if (!category) return slug;
  return locale === "ar" ? category.ar : category.en;
}
