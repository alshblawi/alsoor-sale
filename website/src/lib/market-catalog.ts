import catalogJson from "./market-catalog.json" with { type: "json" };

export type CatalogChoice = { value: string; en: string; ar: string };

type CatalogFile = {
  brands: Record<string, CatalogChoice[]>;
  models: Record<string, Record<string, CatalogChoice[]>>;
  editions: Record<string, CatalogChoice[]>;
  platforms: CatalogChoice[];
  keys: Record<string, { brand?: string; model?: string }>;
  subcategories: { slug: string; parent: string; en: string; ar: string }[];
};

const catalog = catalogJson as CatalogFile;

export const catalogOther: CatalogChoice = { value: "other", en: "Other", ar: "أخرى" };

/** Same family rules as the Flutter listing catalog. */
export function choiceFamily(slug: string) {
  if (slug.includes("motorcycle")) return "motorcycles";
  if (slug.includes("jet-ski") || slug.includes("boat")) return "marine";
  if (slug.includes("heavy-equipment")) return "equipment";
  if (slug.includes("food-truck")) return "food-trucks";
  if (slug.includes("truck")) return "trucks";
  if (slug.includes("vehicles-parts") || slug.includes("vehicles-accessories") || slug.includes("vehicles-equipment")) {
    return "vehicle-parts";
  }
  if (slug.startsWith("vehicles")) return "vehicles";
  if (slug.includes("tablet")) return "tablets";
  if (slug === "electronics-pcs") return "computers";
  if (slug === "electronics-pc-headsets") return "audio";
  if (slug === "electronics-pc-keyboards") return "keyboards";
  if (slug === "electronics-pc-mice") return "mice";
  if (slug.includes("component") || slug.includes("electronics-pc-")) return "components";
  if (slug.includes("monitor")) return "monitors";
  if (slug === "electronics-desktops") return "gaming";
  if (slug.includes("laptop") || slug.includes("desktop") || slug.includes("computer")) return "computers";
  if (slug.includes("watch")) return "wearables";
  if (slug.includes("headphone") || slug.includes("receiver")) return "audio";
  if (slug.includes("printer")) return "printers";
  if (slug.includes("router") || slug.includes("network")) return "networking";
  if (slug.includes("navigation")) return "navigation";
  if (slug.includes("appliance")) return "appliances";
  if (slug.includes("camera")) return "cameras";
  if (slug.includes("playstation") || slug.includes("xbox") || slug.includes("nintendo") || slug.includes("gaming")) {
    return "gaming";
  }
  if (slug.includes("television") || slug.includes("tvs")) return "tvs";
  if (slug === "electronics-phone-accessories") return "phone-accessories";
  if (slug.includes("phone") || slug.includes("iphone") || slug === "electronics-samsung" || slug === "electronics-huawei" || slug === "electronics-xiaomi") {
    return "phones";
  }
  if (slug.startsWith("furniture")) return "furniture";
  if (slug.startsWith("fashion")) return "fashion";
  if (slug.startsWith("sports")) return "sports";
  if (slug.startsWith("camping")) return "camping";
  if (slug.startsWith("gifts")) return "gifts";
  if (slug.startsWith("animals")) return "animals";
  if (slug.startsWith("contracting") || slug.startsWith("services")) return "services";
  if (slug.startsWith("education")) return "education";
  if (slug.startsWith("jobs")) return "jobs";
  if (slug.startsWith("real-estate")) return "property";
  if (slug.startsWith("electronics")) return "electronics";
  if (slug.startsWith("miscellaneous")) return "general";
  return "general";
}

export function catalogFieldKeys(slug: string) {
  return catalog.keys[slug] ?? {};
}

export const accessoryChildOrder = [
  "electronics-pc-storage",
  "electronics-pc-ram",
  "electronics-pc-processors",
  "electronics-pc-graphics",
  "electronics-pc-motherboards",
  "electronics-pc-cooling",
  "electronics-pc-power",
  "electronics-pc-cases",
  "electronics-pc-headsets",
  "electronics-pc-microphones",
  "electronics-pc-keyboards",
  "electronics-pc-mice",
  "electronics-monitors",
  "electronics-pc-cables",
  "electronics-pc-adapters",
  "electronics-pc-webcams",
  "electronics-pc-flash",
  "electronics-pc-other",
];

const preservedAccessorySlugs = [
  "electronics-computer-components",
  "electronics-pc-input",
  "electronics-pc-network",
  "electronics-pc-monitors",
];

export const hiddenCategorySlugs = new Set([
  "electronics-headphones",
  "electronics-phones-other",
  "vehicles-paint-protection",
  "contracting-landscaping",
  "real-estate-apartments",
  "real-estate-villas",
  "real-estate-land",
  "real-estate-offices",
  "real-estate-chalets",
  "games",
  ...preservedAccessorySlugs,
]);

const realEstateSaleChildren = [
  "real-estate-sale-house",
  "real-estate-sale-apartment",
  "real-estate-sale-land",
  "real-estate-sale-commercial",
  "real-estate-sale-chalet",
  "real-estate-sale-farm",
  "real-estate-sale-building",
  "real-estate-sale-wanted",
  "real-estate-sale-other",
];

const realEstateRentChildren = [
  "real-estate-rent-house",
  "real-estate-rent-apartment",
  "real-estate-rent-chalet",
  "real-estate-rent-farm",
  "real-estate-rent-floor",
  "real-estate-rent-wanted",
  "real-estate-rent-building",
  "real-estate-rent-commercial",
  "real-estate-rent-other",
];

const realEstateExchangeChildren = [
  "real-estate-exchange-plots",
  "real-estate-exchange-wanted",
  "real-estate-exchange-other",
];

const nestedUnder: Record<string, string> = {
  ...Object.fromEntries(accessoryChildOrder.map((slug) => [slug, "electronics-computer-accessories"])),
  ...Object.fromEntries(preservedAccessorySlugs.map((slug) => [slug, "electronics-computer-accessories"])),
  ...Object.fromEntries(realEstateSaleChildren.map((slug) => [slug, "real-estate-sale"])),
  ...Object.fromEntries(realEstateRentChildren.map((slug) => [slug, "real-estate-rent"])),
  ...Object.fromEntries(realEstateExchangeChildren.map((slug) => [slug, "real-estate-exchange"])),
};

export const computersAndTabletsOrder = [
  "electronics-pcs",
  "electronics-tablets",
  "electronics-laptops",
  "electronics-desktops",
  "electronics-computer-accessories",
  "electronics-computers",
];

export function catalogCategory(slug: string) {
  return (
    catalog.subcategories.find((category) => category.slug === slug) ??
    fashionLandingCards().find((category) => category.slug === slug) ??
    (slug === "games"
      ? { slug: "games", parent: "electronics", en: "Games", ar: "الألعاب" }
      : null)
  );
}

export function categoryParentSlug(slug: string) {
  const fashionIndex = fashionPageSections.findIndex((section) => section.slugs.includes(slug));
  if (fashionIndex >= 0) return fashionGroupSlugs[fashionIndex] ?? null;
  if (gamesPageSection.slugs.includes(slug)) return "games";
  const nested = nestedCategoryParent(slug);
  if (nested) return nested;
  const row = catalog.subcategories.find((category) => category.slug === slug);
  return row?.parent ?? null;
}

export function nestedCategoryParent(slug: string) {
  if (slug === "fashion-men" || slug === "fashion-women" || slug === "fashion-children") {
    return "fashion-family";
  }
  if (slug === "games") return "electronics";
  if (slug === "real-estate-sale" || slug === "real-estate-rent" || slug === "real-estate-exchange") {
    return "real-estate";
  }
  return nestedUnder[slug] ?? null;
}

export function isNestedCategory(slug: string) {
  return Object.prototype.hasOwnProperty.call(nestedUnder, slug);
}

type NamedCategory = { slug: string; en: string; ar: string };

export type CategoryPageGroup = {
  en: string;
  ar: string;
  items: NamedCategory[];
};

const fashionPageSections: { en: string; ar: string; slugs: string[] }[] = [
  {
    en: "Men",
    ar: "الرجال",
    slugs: [
      "fashion-dishdasha",
      "fashion-ghutra",
      "fashion-agal",
      "fashion-gahfiya",
      "fashion-bisht",
      "fashion-shirts",
      "fashion-tshirts",
      "fashion-pants",
      "fashion-jackets",
      "fashion-socks",
      "fashion-hoodies",
      "fashion-pullovers",
      "fashion-sweatshirts",
      "fashion-mens-shoes",
      "fashion-mens-accessories",
      "fashion-personal-care",
    ],
  },
  {
    en: "Women",
    ar: "النساء",
    slugs: [
      "fashion-womens-clothing",
      "fashion-womens-shoes",
      "fashion-womens-bags",
      "fashion-cosmetics",
      "fashion-womens-accessories",
    ],
  },
  {
    en: "Kids",
    ar: "الأطفال",
    slugs: ["fashion-childrens-clothing", "fashion-childrens-shoes", "fashion-baby-supplies"],
  },
];

const fashionGroupSlugs = ["fashion-men", "fashion-women", "fashion-children"] as const;

export function fashionLandingCards(): Array<NamedCategory & { parent: string }> {
  return fashionPageSections.map((section, index) => ({
    slug: fashionGroupSlugs[index] ?? "",
    parent: "fashion-family",
    en: section.en,
    ar: section.ar,
  }));
}

const gamesPageSection = {
  en: "Games",
  ar: "الألعاب",
  slugs: [
    "electronics-playstation",
    "electronics-nintendo-switch",
    "electronics-xbox",
    "electronics-video-games",
    "electronics-gaming-accounts",
    "electronics-gaming-cards",
    "electronics-gaming",
  ],
};

/** Leaf slugs for a navigation group. Null for ordinary categories. */
export function groupedListingSlugs(slug: string) {
  const index = fashionGroupSlugs.indexOf(slug as (typeof fashionGroupSlugs)[number]);
  if (index >= 0) return fashionPageSections[index]?.slugs ?? null;
  if (slug === "games") return gamesPageSection.slugs;
  return null;
}

const electronicsPageSections: { en: string; ar: string; slugs: string[] }[] = [
  {
    en: "Mobile phones",
    ar: "الهواتف",
    slugs: [
      "electronics-iphone",
      "electronics-samsung",
      "electronics-huawei",
      "electronics-xiaomi",
      "electronics-phone-accessories",
      "electronics-phones",
    ],
  },
  {
    en: "Computers & Tablets",
    ar: "الكمبيوترات والأجهزة اللوحية",
    slugs: computersAndTabletsOrder,
  },
  {
    en: "Cameras",
    ar: "الكاميرات",
    slugs: [
      "electronics-security-cameras",
      "electronics-digital-cameras",
      "electronics-professional-cameras",
      "electronics-cameras",
    ],
  },
  gamesPageSection,
  {
    en: "Other electronics",
    ar: "إلكترونيات أخرى",
    slugs: [
      "electronics-appliances",
      "electronics-phone-numbers",
      "electronics-routers",
      "electronics-networking",
      "electronics-navigation",
      "electronics-printers",
      "electronics-smartwatches",
      "electronics-tvs",
      "electronics-televisions",
      "electronics-receivers",
      "electronics-wanted",
      "electronics-services",
      "electronics-repair",
      "electronics-other",
    ],
  },
];

function isExactOther(item: NamedCategory) {
  return item.en.trim().toLowerCase() === "other" || item.ar.trim() === "أخرى";
}

function withOtherLast(items: NamedCategory[]) {
  const seen = new Set<string>();
  const rest: NamedCategory[] = [];
  const others: NamedCategory[] = [];
  for (const item of items) {
    if (!item.slug || seen.has(item.slug)) continue;
    seen.add(item.slug);
    if (isExactOther(item)) others.push(item);
    else rest.push(item);
  }
  return [...rest, ...others];
}

/// One group per real parent section. An exact Other tile is last in its
/// own group. Distinct slugs are never merged because their labels match.
export function categoryPageGroups(parent: string, db: NamedCategory[] = []): CategoryPageGroup[] {
  if (parent === "fashion-family") {
    return [{ en: "", ar: "", items: fashionLandingCards() }];
  }
  const grouped = groupedListingSlugs(parent);
  if (grouped) {
    const bySlug = new Map<string, NamedCategory>(
      catalog.subcategories.map((category) => [category.slug, category]),
    );
    for (const item of db) bySlug.set(item.slug, item);
    const items = grouped.flatMap((slug) => {
      const row = bySlug.get(slug);
      return row && !hiddenCategorySlugs.has(slug) ? [row] : [];
    });
    return [{ en: "", ar: "", items: withOtherLast(items) }];
  }
  if (parent === "electronics-computer-accessories") {
    return [{ en: "", ar: "", items: withOtherLast(subcategoriesOf(parent)) }];
  }
  const bySlug = new Map<string, NamedCategory>();
  for (const item of [...subcategoriesOf(parent), ...db]) {
    if (!item.slug || hiddenCategorySlugs.has(item.slug) || isNestedCategory(item.slug)) continue;
    if (!bySlug.has(item.slug)) bySlug.set(item.slug, item);
  }
  const sections =
    parent === "electronics"
      ? electronicsPageSections
      : parent === "fashion-family"
        ? fashionPageSections
        : null;
  if (!sections) {
    return [{ en: "", ar: "", items: withOtherLast([...bySlug.values()]) }];
  }
  const used = new Set<string>();
  const groups: CategoryPageGroup[] = [];
  for (const section of sections) {
    const items: NamedCategory[] = [];
    for (const slug of section.slugs) {
      const row = bySlug.get(slug);
      if (!row || used.has(slug)) continue;
      used.add(slug);
      items.push(row);
    }
    const ordered = withOtherLast(items);
    if (ordered.length) groups.push({ en: section.en, ar: section.ar, items: ordered });
  }
  const leftover = [...bySlug.values()].filter((item) => !used.has(item.slug));
  if (leftover.length) groups.push({ en: "", ar: "", items: withOtherLast(leftover) });
  return groups;
}

export function subcategoriesOf(parent: string) {
  if (parent === "fashion-family") return fashionLandingCards();
  const grouped = groupedListingSlugs(parent);
  if (grouped) {
    return grouped.flatMap((slug) => {
      const row = catalog.subcategories.find((category) => category.slug === slug);
      return row && !hiddenCategorySlugs.has(slug) ? [row] : [];
    });
  }
  if (parent === "electronics-computer-accessories") {
    return accessoryChildOrder.flatMap((slug) => {
      const row = catalog.subcategories.find((category) => category.slug === slug);
      return row ? [row] : [];
    });
  }
  const rows = catalog.subcategories.filter(
    (category) =>
      !hiddenCategorySlugs.has(category.slug) &&
      (nestedUnder[category.slug] ?? category.parent) === parent,
  );
  if (parent !== "electronics") return rows;
  const computer = new Set(computersAndTabletsOrder);
  const block = computersAndTabletsOrder.flatMap((slug) => {
    const row = rows.find((category) => category.slug === slug);
    return row ? [row] : [];
  });
  const others = rows.filter((category) => !computer.has(category.slug));
  const anchor = rows.findIndex((category) => category.slug === "electronics-tablets");
  if (anchor < 0) return [...others, ...block];
  const before = rows.slice(0, anchor).filter((category) => !computer.has(category.slug)).length;
  return [...others.slice(0, before), ...block, ...others.slice(before)];
}

export function choiceLabel(choice: CatalogChoice, locale: "ar" | "en") {
  return locale === "ar" ? choice.ar : choice.en;
}

function listed(rows: CatalogChoice[] | undefined, current?: string) {
  const seen = new Set<string>();
  const choices: CatalogChoice[] = [];
  for (const row of rows ?? []) {
    if (!row.value || row.value === catalogOther.value || seen.has(row.value)) continue;
    seen.add(row.value);
    choices.push(row);
  }
  if (current && current !== catalogOther.value && !seen.has(current)) {
    choices.push({ value: current, en: current, ar: current });
  }
  choices.push(catalogOther);
  return choices;
}

export function brandChoices(slug: string, current?: string) {
  const spec = catalogFieldKeys(slug);
  if (!spec.brand) return [];
  if (spec.brand === "platform") return listed(catalog.platforms, current);
  return listed(catalog.brands[choiceFamily(slug)], current);
}

export function modelChoices(slug: string, brand?: string, current?: string) {
  const spec = catalogFieldKeys(slug);
  if (!spec.model) return [];
  if (spec.model === "edition") {
    const selected = brand?.trim();
    if (!selected) {
      const all = Object.values(catalog.editions).flat();
      return listed(all, current);
    }
    return listed(catalog.editions[selected], current);
  }
  const family = catalog.models[choiceFamily(slug)] ?? {};
  const selected = brand?.trim();
  if (!selected) return listed(Object.values(family).flat(), current);
  return listed(family[selected], current);
}

/** Attribute values to match. Empty selections stay out of the filter. */
export function attributeFilter(slug: string, brand?: string, model?: string) {
  const spec = catalogFieldKeys(slug);
  const attributes: Record<string, string> = {};
  if (spec.brand && brand?.trim()) attributes[spec.brand] = brand.trim();
  if (spec.model && model?.trim()) attributes[spec.model] = model.trim();
  return attributes;
}
