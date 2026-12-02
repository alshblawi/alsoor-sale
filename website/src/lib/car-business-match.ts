const carBusinessListingSlugs = new Set([
  "vehicles-new-cars",
  "vehicles-used-cars",
  "vehicles-classic-cars",
  "vehicles-scrap-cars",
]);

export function linksToCarBusiness(slug: string) {
  return carBusinessListingSlugs.has(slug);
}

export function listingMatchesBusiness(slug: string, kind: string) {
  if (kind === "rental") return slug === "vehicles-rentals";
  if (kind === "dealership" || kind === "agency") return carBusinessListingSlugs.has(slug);
  return false;
}

export function carBusinessCategorySlugs(kind: string) {
  if (kind === "rental") return ["vehicles-rentals"];
  if (kind === "dealership" || kind === "agency") return [...carBusinessListingSlugs];
  return [];
}
