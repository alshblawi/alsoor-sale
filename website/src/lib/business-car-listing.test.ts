import assert from "node:assert/strict";
import test from "node:test";
import {
  businessCarCategorySlug,
  businessCarDraftIssue,
  businessCarFailureCode,
  businessCarInsert,
  businessCarTitle,
  businessCarUpdate,
  keptBusinessCarPhotoIds,
} from "./business-car-listing.ts";

test("photos, price, and description are each optional", () => {
  for (const price of ["", "1500", "0"]) {
    for (const description of ["", "سيارة نظيفة"]) {
      for (const photos of [0, 1]) {
        assert.equal(businessCarDraftIssue({
          price,
          description,
          existingPhotoCount: 0,
          addedPhotoCount: photos,
        }), null);
      }
    }
  }
});

test("a business car uses a neutral title and no invented specification", () => {
  const dealership = businessCarInsert({
    ownerId: "owner-1",
    businessId: "business-1",
    kind: "dealership",
    categoryId: "category-used",
    description: "",
    price: "",
    contactPhone: "",
  });
  assert.equal(dealership.title, "سيارة للبيع");
  assert.equal("owner_id" in dealership, false);
  assert.equal(dealership.car_business_id, "business-1");
  assert.equal(dealership.price_kwd, null);
  assert.deepEqual(dealership.attributes, {});
  assert.equal("contact_phone" in dealership, false);
  assert.equal("condition" in dealership, false);
  assert.equal(businessCarCategorySlug("dealership"), "vehicles-used-cars");

  const agency = businessCarInsert({
    ownerId: "owner-1",
    businessId: "business-2",
    kind: "agency",
    categoryId: "category-new",
    description: "الوصف",
    price: "٢٥٠٠",
    contactPhone: "+96512345678",
  });
  assert.equal(agency.title, "سيارة للبيع");
  assert.equal(agency.price_kwd, 2500);
  assert.equal(agency.contact_phone, "+96512345678");
  assert.equal(businessCarCategorySlug("agency"), "vehicles-new-cars");
  assert.equal(businessCarTitle("rental"), "سيارة للإيجار");
  assert.equal(businessCarCategorySlug("rental"), "vehicles-rentals");
});

test("editing writes price and description and keeps the other photo", () => {
  const update = businessCarUpdate({ description: "  بعد التعديل  ", price: "" });
  assert.deepEqual(Object.keys(update), ["description", "price_kwd"]);
  assert.equal(update.description, "بعد التعديل");
  assert.equal(update.price_kwd, null);
  assert.deepEqual(keptBusinessCarPhotoIds(["photo-1", "photo-2"], ["photo-2"]), ["photo-1"]);
});

test("an invalid price or too many photos is rejected", () => {
  assert.equal(businessCarDraftIssue({
    price: "-1",
    description: "",
    existingPhotoCount: 0,
    addedPhotoCount: 0,
  }), "price_invalid");
  assert.equal(businessCarDraftIssue({
    price: "",
    description: "",
    existingPhotoCount: 5,
    addedPhotoCount: 1,
  }), "too_many_photos");
});

test("owner is assigned by the database and a denied column stays visible", () => {
  assert.equal(businessCarFailureCode("permission denied for column owner_id"), "diagnostic:permission denied for column owner_id");
  assert.throws(() => businessCarInsert({
    ownerId: "",
    businessId: "business-1",
    kind: "dealership",
    categoryId: "category-used",
    description: "",
    price: "",
    contactPhone: "",
  }), /sign_in_required/);
  const row = businessCarInsert({
    ownerId: "owner-1",
    businessId: "business-1",
    kind: "rental",
    categoryId: "category-rent",
    description: "",
    price: "",
    contactPhone: "+12025550123",
  });
  assert.equal("contact_phone" in row, false);
  assert.equal(row.title, "سيارة للإيجار");
});
