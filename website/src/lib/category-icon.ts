export const otherCategoryIcon = "/categories/other-grid.png";

/** Exact Other / أخرى names. Longer names keep their own icons. */
export function isOtherCategoryName(name?: string | null) {
  const value = name?.trim();
  if (!value) return false;
  return value === "أخرى" || value.toLowerCase() === "other";
}

const realEstateUniqueOther = new Set([
  "real-estate-sale-other",
  "real-estate-rent-other",
  "real-estate-exchange-other",
]);

/** The shared icon wins over a slug file for every Other subcategory. */
export function categoryIconSrc(category: {
  slug: string;
  en?: string | null;
  ar?: string | null;
}) {
  if (realEstateUniqueOther.has(category.slug)) {
    return `/categories/${category.slug}.png`;
  }
  if (isOtherCategoryName(category.en) || isOtherCategoryName(category.ar)) {
    return otherCategoryIcon;
  }
  return `/categories/${category.slug}.png`;
}
