import assert from "node:assert/strict";
import test from "node:test";
import { CATEGORIES } from "./categories.ts";
import { imageOnlyListingTitle, isImageOnlyListingSlug, storedListingTitle, subcategoryListingTitle } from "./image-only-listings.ts";
import catalogJson from "./market-catalog.json" with { type: "json" };

test("photo-only categories include their children", () => {
  assert.equal(isImageOnlyListingSlug("services-cleaning"), true);
  assert.equal(isImageOnlyListingSlug("contracting"), true);
  assert.equal(isImageOnlyListingSlug("real-estate-offices"), true);
  assert.equal(isImageOnlyListingSlug("vehicles-boat-services"), true);
  assert.equal(isImageOnlyListingSlug("vehicles-driving-schools"), true);
  assert.equal(isImageOnlyListingSlug("electronics-services"), false);
  assert.equal(isImageOnlyListingSlug("vehicles-cars"), false);
  assert.equal(isImageOnlyListingSlug("vehicles-rentals"), false);
});

test("the stored title is the category name", () => {
  assert.equal(imageOnlyListingTitle("vehicles-paint-protection", "en"), "Paint Protection");
  assert.equal(imageOnlyListingTitle("real-estate-offices", "ar"), "مكاتب");
  const title = imageOnlyListingTitle("services-cleaning", "ar");
  assert.ok(title.length >= 3 && title.length <= 120);
});

test("an empty title uses the subcategory name in every category", () => {
  const catalog = catalogJson as { subcategories: { slug: string; parent: string; en: string; ar: string }[] };
  const blocked = ["Demo", "Service", "نموذج", "نموذج توضيحي"];
  for (const category of CATEGORIES) {
    if (category.slug === "digital-stores") continue;
    const children = catalog.subcategories.filter((item) => item.parent === category.slug);
    if (children.length === 0) {
      for (const locale of ["en", "ar"] as const) {
        const title = storedListingTitle("", category.slug, locale);
        assert.ok(title.length >= 3 && title.length <= 120, `${category.slug} ${locale}`);
      }
      continue;
    }
    for (const child of children) {
      for (const locale of ["en", "ar"] as const) {
        const title = storedListingTitle("", child.slug, locale);
        assert.ok(title.length >= 3 && title.length <= 120, `${child.slug} ${locale}`);
        assert.equal(blocked.includes(title), false, `${child.slug} ${locale}`);
      }
    }
    for (const child of catalog.subcategories) {
      for (const locale of ["en", "ar"] as const) {
        const title = subcategoryListingTitle(child.slug, locale);
        assert.ok(title.length >= 3 && title.length <= 120, `${child.slug} ${locale}`);
        assert.equal(blocked.includes(title), false, `${child.slug} ${locale}`);
      }
    }
  }
  assert.equal(storedListingTitle("Land Cruiser", "vehicles-used-cars", "en"), "Land Cruiser");
  assert.equal(subcategoryListingTitle("electronics-playstation", "en"), "PS Games");
  assert.equal(storedListingTitle("", "electronics-pc-ram", "ar").length >= 3, true);
});
