import { brandChoices, catalogFieldKeys, modelChoices } from "./market-catalog.ts";

export function realEstateTransaction(slug: string) {
  if (slug === "real-estate-sale" || slug.startsWith("real-estate-sale-")) return "sale";
  if (slug === "real-estate-rent" || slug.startsWith("real-estate-rent-")) return "rent";
  if (slug === "real-estate-exchange" || slug.startsWith("real-estate-exchange-")) return "exchange";
  return null;
}

export function impliedRealEstatePropertyType(slug: string) {
  const types: Record<string, string> = {
    "real-estate-sale-house": "house",
    "real-estate-rent-house": "house",
    "real-estate-sale-apartment": "apartment",
    "real-estate-rent-apartment": "apartment",
    "real-estate-sale-land": "land",
    "real-estate-sale-commercial": "commercial",
    "real-estate-rent-commercial": "commercial",
    "real-estate-sale-chalet": "chalet",
    "real-estate-rent-chalet": "chalet",
    "real-estate-sale-farm": "farm",
    "real-estate-rent-farm": "farm",
    "real-estate-sale-building": "building",
    "real-estate-rent-building": "building",
    "real-estate-rent-floor": "floor",
    "real-estate-exchange-plots": "plot",
    "real-estate-apartments": "apartment",
    "real-estate-villas": "house",
    "real-estate-land": "land",
    "real-estate-offices": "commercial",
    "real-estate-chalets": "chalet",
  };
  return types[slug] ?? null;
}

function areaOnly(slug: string) {
  return slug === "real-estate-sale-land" || slug === "real-estate-land" || slug === "real-estate-exchange-plots";
}

const realEstateKeys = ["listing_purpose", "property_type", "bedrooms", "bathrooms", "area_sqm", "furnished"];

function allowedKeys(slug: string) {
  if (slug === "real-estate" || slug.startsWith("real-estate-")) return realEstateKeys;
  const spec = catalogFieldKeys(slug);
  const keys = [spec.brand, spec.model].filter((key): key is string => Boolean(key));
  if (slug.startsWith("electronics-") && (slug.includes("phone") || slug.includes("iphone") || slug.includes("laptop") || slug.includes("tablet") || slug === "electronics-pcs" || slug.includes("playstation") || slug.includes("xbox") || slug.includes("nintendo"))) {
    keys.push("storage");
  }
  if (slug.startsWith("fashion-")) keys.push("size");
  if (slug === "jobs-vacancies" || slug === "jobs-seekers") {
    keys.push("job_classification", "employment_type", "work_mode");
  }
  return keys;
}

const preferred = [
  "listing_purpose",
  "property_type",
  "bedrooms",
  "bathrooms",
  "area_sqm",
  "furnished",
  "manufacturer",
  "brand",
  "make",
  "model",
  "edition",
  "platform",
  "storage",
  "size",
  "job_classification",
  "employment_type",
  "work_mode",
];

/** Attribute chips for an advertisement page. Vehicle sales use their own row. */
export function listingQuickFilterKeys(slug: string) {
  const vehicle = new Set([
    "vehicles",
    "vehicles-cars",
    "vehicles-new-cars",
    "vehicles-used-cars",
    "vehicles-classic-cars",
    "vehicles-scrap-cars",
    "vehicles-wanted-cars",
    "vehicles-motorcycles",
    "vehicles-trucks",
    "vehicles-boats",
    "vehicles-jet-skis",
    "vehicles-heavy-equipment",
    "vehicles-food-trucks",
  ]);
  if (vehicle.has(slug)) return [];
  const allowed = new Set(allowedKeys(slug));
  const purposeFixed = realEstateTransaction(slug) != null;
  const typeFixed = impliedRealEstatePropertyType(slug) != null;
  const land = areaOnly(slug);
  const picked: string[] = [];
  for (const key of preferred) {
    if (!allowed.has(key)) continue;
    if (key === "listing_purpose" && purposeFixed) continue;
    if (key === "property_type" && typeFixed) continue;
    if (land && (key === "bedrooms" || key === "bathrooms" || key === "furnished")) continue;
    picked.push(key);
    if (picked.length === 4) break;
  }
  return picked;
}

export function listingQuickFiltersShowCondition(slug: string) {
  if (slug.startsWith("vehicles")) return false;
  if (slug.startsWith("real-estate") || slug.startsWith("jobs") || slug.startsWith("services")) return false;
  return listingQuickFilterKeys(slug).length > 0;
}

export function listingQuickFiltersShowPrice(slug: string) {
  if (slug.startsWith("jobs") || slug.startsWith("services")) return false;
  if (slug.startsWith("vehicles-") || slug === "vehicles") return false;
  return listingQuickFilterKeys(slug).length > 0 || listingQuickFiltersShowCondition(slug);
}

export type QuickChoice = { value: string; en: string; ar: string };

const storage: QuickChoice[] = [
  ["8gb", "8 GB", "8 جيجا"],
  ["16gb", "16 GB", "16 جيجا"],
  ["32gb", "32 GB", "32 جيجا"],
  ["64gb", "64 GB", "64 جيجا"],
  ["128gb", "128 GB", "128 جيجا"],
  ["256gb", "256 GB", "256 جيجا"],
  ["512gb", "512 GB", "512 جيجا"],
  ["1tb", "1 TB", "1 تيرا"],
].map(([value, en, ar]) => ({ value, en, ar }));

const sizes: QuickChoice[] = ["35", "36", "37", "38", "39", "40", "41", "42", "43", "44", "45", "46"].map((value) => ({
  value,
  en: value,
  ar: value,
}));

const purposes: QuickChoice[] = [
  { value: "sale", en: "For sale", ar: "للبيع" },
  { value: "rent", en: "For rent", ar: "للإيجار" },
  { value: "exchange", en: "For exchange", ar: "للبدل" },
];

const propertyTypes: QuickChoice[] = [
  { value: "house", en: "House", ar: "بيت" },
  { value: "apartment", en: "Apartment", ar: "شقة" },
  { value: "land", en: "Land", ar: "أرض" },
  { value: "commercial", en: "Commercial", ar: "تجاري" },
  { value: "chalet", en: "Chalet", ar: "شاليه" },
  { value: "farm", en: "Farm", ar: "مزرعة" },
  { value: "building", en: "Building", ar: "عمارة" },
  { value: "floor", en: "Floor", ar: "دور" },
  { value: "plot", en: "Residential plot", ar: "قسائم" },
];

const jobs: Record<string, QuickChoice[]> = {
  job_classification: [
    { value: "technology", en: "Technology", ar: "تقنية" },
    { value: "sales", en: "Sales", ar: "مبيعات" },
    { value: "administration", en: "Administration", ar: "إدارة" },
    { value: "drivers", en: "Drivers", ar: "سائقون" },
    { value: "other", en: "Other", ar: "أخرى" },
  ],
  employment_type: [
    { value: "full-time", en: "Full-time", ar: "دوام كامل" },
    { value: "part-time", en: "Part-time", ar: "دوام جزئي" },
  ],
  work_mode: [
    { value: "on-site", en: "On-site", ar: "حضوري" },
    { value: "remote", en: "Remote", ar: "عن بعد" },
    { value: "hybrid", en: "Hybrid", ar: "مختلط" },
  ],
};

export function listingQuickChoices(slug: string, key: string, brand?: string): QuickChoice[] {
  if (key === "listing_purpose") return purposes;
  if (key === "property_type") return propertyTypes;
  if (key === "furnished") {
    return [
      { value: "true", en: "Furnished", ar: "مفروش" },
      { value: "false", en: "Unfurnished", ar: "غير مفروش" },
    ];
  }
  if (key === "bedrooms" || key === "bathrooms") {
    return [1, 2, 3, 4, 5, 6].map((value) => ({ value: String(value), en: `${value}+`, ar: `${value}+` }));
  }
  if (key === "area_sqm") {
    return [100, 200, 300, 400, 500, 750, 1000].map((value) => ({ value: String(value), en: `${value}+`, ar: `${value}+` }));
  }
  if (key === "storage") return storage;
  if (key === "size") return sizes;
  if (jobs[key]) return jobs[key];
  if (key === "model" || key === "edition") {
    return modelChoices(slug, brand).map((choice) => ({ value: choice.value, en: choice.en, ar: choice.ar }));
  }
  return brandChoices(slug).map((choice) => ({ value: choice.value, en: choice.en, ar: choice.ar }));
}

export function listingQuickPriceMinimums(slug: string) {
  if (slug === "real-estate" || slug.startsWith("real-estate-")) return [20000, 50000, 100000, 200000, 300000, 500000];
  return [5, 20, 50, 100, 250, 500];
}

const minimumKeys = new Set(["bedrooms", "bathrooms", "area_sqm"]);

/** Exact attribute matches and numeric minimums for the database query. */
export function listingQuickQuery(slug: string, input: Record<string, string | undefined>) {
  const attributes: Record<string, string | number | boolean> = {};
  const minimums: Record<string, number> = {};
  const spec = catalogFieldKeys(slug);
  if (spec.brand && input.brand?.trim()) attributes[spec.brand] = input.brand.trim();
  if (spec.model && input.model?.trim()) attributes[spec.model] = input.model.trim();
  if ((slug === "jobs-vacancies" || slug === "jobs-seekers") && input.salary?.trim()) {
    const salary = Number(input.salary);
    if (Number.isFinite(salary)) minimums.salary_max = salary;
  }
  for (const key of listingQuickFilterKeys(slug)) {
    if (key === spec.brand || key === spec.model) continue;
    const raw = input[key]?.trim();
    if (!raw) continue;
    if (minimumKeys.has(key)) {
      const amount = Number(raw);
      if (Number.isFinite(amount)) minimums[key] = amount;
    } else if (key === "furnished") {
      if (raw === "true" || raw === "false") attributes.furnished = raw === "true";
    } else {
      attributes[key] = raw;
    }
  }
  return { attributes, minimums };
}
