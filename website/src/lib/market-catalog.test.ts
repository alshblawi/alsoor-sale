import assert from "node:assert/strict";
import test from "node:test";
import { CATEGORIES } from "./categories.ts";
import { attributeFilter, brandChoices, categoryPageGroups, choiceFamily, modelChoices, subcategoriesOf } from "./market-catalog.ts";

test("phone models follow the selected brand", () => {
  assert.equal(choiceFamily("electronics-iphone"), "phones");
  const brands = brandChoices("electronics-iphone").map((choice) => choice.value);
  assert.ok(brands.includes("apple"));
  assert.ok(brands.includes("huawei"));
  assert.equal(brands.at(-1), "other");
  const apple = modelChoices("electronics-iphone", "apple").map((choice) => choice.value);
  assert.ok(apple.includes("iphone-17-pro-max"));
  assert.ok(apple.includes("iphone-6s"));
  assert.equal(apple.includes("pura-70-pro"), false);
  const huawei = modelChoices("electronics-iphone", "huawei").map((choice) => choice.value);
  assert.ok(huawei.includes("pura-70-pro"));
  assert.equal(huawei.includes("iphone-17-pro-max"), false);
});

test("vehicle and console choices stay on their own keys", () => {
  const toyota = modelChoices("vehicles", "toyota").map((choice) => choice.value);
  assert.ok(toyota.includes("alphard"));
  assert.ok(toyota.includes("camry"));
  assert.deepEqual(attributeFilter("vehicles", "toyota", "alphard"), { make: "toyota", model: "alphard" });
  assert.deepEqual(attributeFilter("electronics-playstation", "playstation", "playstation-3"), {
    platform: "playstation",
    edition: "playstation-3",
  });
  assert.deepEqual(attributeFilter("electronics-iphone", "", ""), {});
  assert.ok(subcategoriesOf("electronics").some((category) => category.slug === "electronics-iphone"));
  const electronics = subcategoriesOf("electronics").map((category) => category.slug);
  const computers = electronics.filter((slug) =>
    [
      "electronics-pcs",
      "electronics-tablets",
      "electronics-laptops",
      "electronics-desktops",
      "electronics-computer-accessories",
      "electronics-computers",
    ].includes(slug),
  );
  assert.deepEqual(computers, [
    "electronics-pcs",
    "electronics-tablets",
    "electronics-laptops",
    "electronics-desktops",
    "electronics-computer-accessories",
    "electronics-computers",
  ]);
  assert.equal(electronics.includes("electronics-monitors"), false);
  assert.deepEqual(
    subcategoriesOf("electronics-computer-accessories").map((category) => category.slug),
    [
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
    ],
  );
  assert.equal(choiceFamily("electronics-pc-headsets"), "audio");
  assert.equal(choiceFamily("electronics-pc-keyboards"), "keyboards");
  assert.equal(choiceFamily("electronics-pc-mice"), "mice");
  assert.equal(choiceFamily("electronics-phone-accessories"), "phone-accessories");
  assert.equal(electronics.includes("electronics-phones-other"), false);
});

test("each electronics section shows one Other tile last", () => {
  const groups = categoryPageGroups("electronics");
  assert.deepEqual(groups.map((group) => group.en), [
    "Mobile phones",
    "Computers & Tablets",
    "Cameras",
    "Games",
    "Other electronics",
  ]);
  const slugs = groups.flatMap((group) => group.items.map((item) => item.slug));
  assert.equal(new Set(slugs).size, slugs.length);
  for (const group of groups) {
    const others = group.items.filter((item) => item.en === "Other" || item.ar === "أخرى");
    assert.equal(others.length <= 1, true, group.en);
    if (others.length === 1) assert.equal(group.items.at(-1)?.slug, others[0]?.slug);
  }
  assert.equal(groups[0]?.items.at(-1)?.slug, "electronics-phones");
  assert.equal(groups[1]?.items.at(-1)?.slug, "electronics-computers");
  assert.equal(groups[2]?.items.at(-1)?.slug, "electronics-cameras");
  assert.equal(groups[3]?.items.at(-1)?.slug, "electronics-gaming");
  assert.equal(groups[4]?.items.at(-1)?.en, "Other Electronics");
  const fashion = categoryPageGroups("fashion-family").flatMap((group) => group.items.map((item) => item.slug));
  assert.deepEqual(fashion, ["fashion-men", "fashion-women", "fashion-children"]);
  assert.equal(categoryPageGroups("fashion-children").flatMap((group) => group.items.map((item) => item.slug)).includes("fashion-toys"), false);
  const games = categoryPageGroups("games").flatMap((group) => group.items.map((item) => item.slug));
  assert.equal(games.at(-1), "electronics-gaming");
  assert.equal(games.includes("electronics-playstation"), true);
  assert.deepEqual(subcategoriesOf("real-estate").map((category) => category.slug), [
    "real-estate-sale",
    "real-estate-rent",
    "real-estate-exchange",
  ]);
  assert.deepEqual(subcategoriesOf("real-estate-sale").map((category) => category.ar), [
    "بيت",
    "شقة",
    "أرض",
    "تجاري",
    "شاليه",
    "مزرعة",
    "عمارة",
    "مطلوب للبيع",
    "أخرى",
  ]);
  assert.deepEqual(subcategoriesOf("real-estate-rent").map((category) => category.ar), [
    "بيت",
    "شقة",
    "شاليه",
    "مزرعة",
    "دور",
    "مطلوب للإيجار",
    "عمارة",
    "تجاري",
    "أخرى",
  ]);
  assert.deepEqual(subcategoriesOf("real-estate-exchange").map((category) => category.ar), [
    "قسائم",
    "مطلوب",
    "أخرى",
  ]);
  assert.equal(JSON.stringify(subcategoriesOf("real-estate")).includes("قسايم"), false);
  const agriculture = subcategoriesOf("agriculture").map((category) => category.slug);
  assert.equal(agriculture.includes("contracting-landscaping"), false);
  assert.equal(agriculture.includes("contracting-garden-design"), true);
  assert.deepEqual(CATEGORIES.map((category) => category.slug), [
    "vehicles",
    "real-estate",
    "electronics",
    "contracting",
    "digital-stores",
    "camping",
    "sports",
    "fashion-family",
    "gifts",
    "furniture",
    "jobs",
    "services",
    "animals",
    "agriculture",
    "education",
    "fashion-toys",
    "miscellaneous",
  ]);
});
