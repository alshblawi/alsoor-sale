import assert from "node:assert/strict";
import test from "node:test";
import { registrationCopy, registrationWhatsAppHref } from "./business-registration.ts";

test("registration pages keep the three Arabic titles", () => {
  assert.equal(registrationCopy("dealership", "ar").title, "إضافة مكتب سيارات");
  assert.equal(registrationCopy("agency", "ar").title, "إضافة وكالة سيارات");
  assert.equal(registrationCopy("rental", "ar").title, "إضافة مكتب تأجير سيارات");
  assert.equal(registrationCopy("dealership", "ar").steps.length, 5);
});

test("WhatsApp uses the official number and the visible profile number", () => {
  const href = registrationWhatsAppHref("رقم المستخدم", "4");
  assert.match(href, /^https:\/\/wa\.me\/96569663320\?text=/);
  assert.match(decodeURIComponent(href), /4/);
  assert.equal(
    registrationWhatsAppHref("رقم المستخدم", "199bb033-a892-4dd0-914c-241669d9723c"),
    "https://wa.me/96569663320",
  );
  assert.equal(registrationWhatsAppHref("رقم المستخدم", null), "https://wa.me/96569663320");
});
