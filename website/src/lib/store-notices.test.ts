import assert from "node:assert/strict";
import test from "node:test";
import { storeSaveNotice } from "./store-notices.ts";

test("creation and editing notices stay distinct", () => {
  assert.equal(storeSaveNotice("ar", true), "تم إنشاء المتجر");
  assert.equal(storeSaveNotice("en", true), "Store created successfully");
  assert.equal(storeSaveNotice("ar", false), "تم تحديث المتجر");
  assert.equal(storeSaveNotice("en", false), "Store updated successfully");
});
