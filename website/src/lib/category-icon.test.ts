import assert from "node:assert/strict";
import test from "node:test";
import { categoryIconSrc, isOtherCategoryName, otherCategoryIcon } from "./category-icon.ts";

test("renamed electronics leaves share the Other icon", () => {
  for (const slug of ["electronics-computers", "electronics-cameras", "electronics-gaming", "future-admin-other"]) {
    assert.equal(categoryIconSrc({ slug, en: "Other", ar: "أخرى" }), otherCategoryIcon);
  }
  assert.equal(
    categoryIconSrc({ slug: "electronics-desktops", en: "Handheld Gaming Consoles", ar: "أجهزة الألعاب المحمولة" }),
    "/categories/electronics-desktops.png",
  );
  assert.equal(
    categoryIconSrc({ slug: "electronics-security-cameras", en: "Security Cameras", ar: "كاميرات مراقبة" }),
    "/categories/electronics-security-cameras.png",
  );
});

test("existing and new Other categories share one icon", () => {
  assert.equal(
    categoryIconSrc({ slug: "electronics-phones", en: "Other", ar: "أخرى" }),
    otherCategoryIcon,
  );
  assert.equal(
    categoryIconSrc({ slug: "future-other", en: "Other", ar: "أخرى" }),
    otherCategoryIcon,
  );
  assert.equal(categoryIconSrc({ slug: "future-ar", ar: "أخرى" }), otherCategoryIcon);
  assert.equal(categoryIconSrc({ slug: "future-en", en: "Other" }), otherCategoryIcon);
});

test("real estate other icons stay unique for each transaction", () => {
  assert.equal(
    categoryIconSrc({ slug: "real-estate-sale-other", en: "Other", ar: "أخرى" }),
    "/categories/real-estate-sale-other.png",
  );
  assert.equal(
    categoryIconSrc({ slug: "real-estate-rent-other", en: "Other", ar: "أخرى" }),
    "/categories/real-estate-rent-other.png",
  );
  assert.notEqual(
    categoryIconSrc({ slug: "real-estate-exchange-other", en: "Other", ar: "أخرى" }),
    categoryIconSrc({ slug: "electronics-phones", en: "Other", ar: "أخرى" }),
  );
});

test("nearby names and other categories keep their own icons", () => {
  assert.equal(isOtherCategoryName("Other Mobile Phones"), false);
  assert.equal(isOtherCategoryName("هواتف أخرى"), false);
  assert.equal(
    categoryIconSrc({
      slug: "electronics-phones-other",
      en: "Other Mobile Phones",
      ar: "هواتف أخرى",
    }),
    "/categories/electronics-phones-other.png",
  );
  assert.equal(
    categoryIconSrc({ slug: "electronics-iphone", en: "iPhone", ar: "آيفون" }),
    "/categories/electronics-iphone.png",
  );
});
