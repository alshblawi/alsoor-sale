import assert from "node:assert/strict";
import test from "node:test";
import {
  blocksAnotherCarBusiness,
  carBusinessDatabaseError,
  carBusinessEditPatch,
  carBusinessErrorText,
  carBusinessIsPublic,
  carBusinessMatchesQuery,
  carBusinessPublicName,
  createdCarBusinessMessage,
  dialBusinessPhone,
  isDuplicateCarBusinessError,
  localBusinessPhone,
  normalizeBusinessPhone,
  whatsAppBusinessPhone,
} from "./car-business-ownership.ts";

test("one user can own any mix of car businesses", () => {
  assert.equal(blocksAnotherCarBusiness(null, null), false);
  assert.equal(blocksAnotherCarBusiness("business-1", "business-1"), false);
  assert.equal(blocksAnotherCarBusiness("business-1", null), false);
  assert.equal(blocksAnotherCarBusiness("dealership", "agency"), false);
});

test("creation messages follow the saved business type", () => {
  assert.equal(createdCarBusinessMessage("dealership", "ar"), "تم إنشاء مكتب السيارات بنجاح");
  assert.equal(createdCarBusinessMessage("rental", "ar"), "تم إنشاء مكتب تأجير السيارات بنجاح");
  assert.equal(createdCarBusinessMessage("agency", "ar"), "تم إنشاء وكالة السيارات بنجاح");
  assert.match(createdCarBusinessMessage("dealership", "en"), /dealership/i);
});

test("unfinished active businesses stay publicly listed in their own directory", () => {
  const pending = { status: "active", kind: "dealership", approval: "not_required" };
  assert.equal(carBusinessIsPublic(pending), true);
  assert.equal(carBusinessIsPublic({ status: "suspended", kind: "dealership", approval: "not_required" }), false);
  assert.equal(carBusinessIsPublic({ status: "active", kind: "agency", approval: "pending" }), false);
  assert.equal(carBusinessIsPublic({ status: "active", kind: "agency", approval: "approved" }), true);
  assert.equal(carBusinessIsPublic({ status: "active", kind: "rental", approval: "not_required" }), true);
  assert.equal(carBusinessPublicName("dealership", "setup-pending", "ar"), "مكتب سيارات");
  assert.equal(carBusinessPublicName("agency", "setup-pending", "en"), "Official car agency");
  assert.equal(carBusinessPublicName("rental", "North Garage", "ar"), "North Garage");
  assert.equal(carBusinessMatchesQuery("dealership", "setup-pending", ""), true);
  assert.equal(carBusinessMatchesQuery("dealership", "setup-pending", "مكتب سيارات"), true);
  assert.equal(carBusinessMatchesQuery("dealership", "setup-pending", "وكالة"), false);
  assert.equal(carBusinessMatchesQuery("dealership", "ALSOOR", "alsoor"), true);
});

test("business phones drop a genuine calling code and keep the dial number", () => {
  assert.equal(normalizeBusinessPhone("+965 5000 0000"), "+96550000000");
  assert.equal(normalizeBusinessPhone("+96512345678"), "+96512345678");
  assert.equal(normalizeBusinessPhone("96512345678"), "+96512345678");
  assert.equal(normalizeBusinessPhone("0096512345678"), "+96512345678");
  assert.equal(normalizeBusinessPhone("12345678"), "+96512345678");
  assert.equal(normalizeBusinessPhone("١٢٣٤٥٦٧٨"), "+96512345678");
  assert.equal(normalizeBusinessPhone("   "), null);
  assert.equal(normalizeBusinessPhone(normalizeBusinessPhone("+96512345678")), "+96512345678");
  assert.equal(localBusinessPhone("+965 12345678"), "12345678");
  assert.equal(localBusinessPhone("12345678"), "12345678");
  assert.equal(localBusinessPhone("96512345678"), "12345678");
  assert.equal(localBusinessPhone("0096512345678"), "12345678");
  assert.equal(dialBusinessPhone("12345678"), "+96512345678");
  assert.equal(whatsAppBusinessPhone("+96512345678"), "96512345678");
  assert.equal(normalizeBusinessPhone("+966512345678"), "+966512345678");
  assert.equal(localBusinessPhone("+966512345678"), "512345678");
  assert.equal(dialBusinessPhone("00966512345678"), "+966512345678");
  assert.equal(normalizeBusinessPhone("512345678", "+966512345678"), "+966512345678");
  assert.equal(normalizeBusinessPhone("+441234567890"), "+441234567890");
  assert.equal(localBusinessPhone("+441234567890"), "+441234567890");
  assert.throws(() => normalizeBusinessPhone("123"), /phone_invalid/);
  assert.throws(() => normalizeBusinessPhone("+9651234"), /phone_invalid/);
});

test("editing one business field leaves the others stored", () => {
  const loaded = {
    name: "ALSOOR Motors",
    description: "Showroom",
    phone: "12345678",
    location: "Kuwait City",
  };
  assert.deepEqual(carBusinessEditPatch(loaded, { ...loaded, name: "North Motors" }), { name: "North Motors" });
  assert.deepEqual(carBusinessEditPatch(loaded, { ...loaded, phone: "87654321" }), { phone: "87654321" });
  assert.deepEqual(carBusinessEditPatch(loaded, { ...loaded, description: "Updated" }), { description: "Updated" });
  assert.deepEqual(carBusinessEditPatch(loaded, { ...loaded, phone: "" }), { clearPhone: true });
  assert.deepEqual(carBusinessEditPatch(loaded, loaded), {});
  assert.deepEqual(carBusinessEditPatch(
    { name: "ALSOOR Motors", description: "", phone: "", location: "" },
    { name: "ALSOOR Motors", description: "", phone: "", location: "" },
  ), {});
  assert.equal(carBusinessEditPatch(loaded, { ...loaded, removeLogo: true }).removeLogo, true);
  assert.equal(carBusinessEditPatch(loaded, { ...loaded, replaceLogo: true, removeLogo: true }).replaceLogo, true);
  assert.throws(() => carBusinessEditPatch(loaded, { ...loaded, name: "" }), /name_invalid/);
  for (const kind of ["dealership", "agency", "rental"]) {
    assert.equal(carBusinessIsPublic({ status: "active", kind, approval: kind === "agency" ? "approved" : "not_required" }), true);
  }
});

test("a second business is not reported as a duplicate owner", () => {
  assert.equal(isDuplicateCarBusinessError("duplicate key value violates car_businesses_owner_id_key"), true);
  assert.equal(isDuplicateCarBusinessError("car_business_exists"), true);
  assert.equal(carBusinessDatabaseError("owner_has_business"), "save_rejected");
  assert.doesNotMatch(carBusinessErrorText("owner_has_business", "ar"), /مسجلة بالفعل/);
  assert.doesNotMatch(carBusinessErrorText("23505", "en"), /already has a registered/);
  assert.equal(carBusinessDatabaseError("new row violates row-level security policy"), "save_rejected");
  assert.equal(carBusinessDatabaseError("permission denied for column updated_at"), "save_rejected");
  assert.equal(carBusinessDatabaseError("save_failed"), "save_rejected");
  assert.match(carBusinessErrorText("save_rejected", "ar"), /غير مسموح/);
  const loaded = {
    name: "ALSOOR Motors",
    description: "Showroom",
    phone: "12345678",
    location: "Kuwait City",
  };
  assert.throws(
    () => carBusinessEditPatch(loaded, { ...loaded, location: "x".repeat(161) }),
    /location_invalid/,
  );
});
