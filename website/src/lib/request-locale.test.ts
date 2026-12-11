import assert from "node:assert/strict";
import test from "node:test";
import { resolveRequestLocale } from "./request-locale.ts";

test("fresh visit defaults to Arabic even when Accept-Language would be English", () => {
  // Accept-Language is never passed into the resolver — middleware ignores it.
  assert.equal(resolveRequestLocale({}), "ar");
  assert.equal(
    resolveRequestLocale({ pathname: "/", cookieLocale: null, langParam: null }),
    "ar",
  );
});

test("saved English cookie stays authoritative", () => {
  assert.equal(
    resolveRequestLocale({ pathname: "/", cookieLocale: "en" }),
    "en",
  );
});

test("explicit lang /en path select English without wiping other defaults", () => {
  assert.equal(resolveRequestLocale({ langParam: "en" }), "en");
  assert.equal(resolveRequestLocale({ pathname: "/en" }), "en");
  assert.equal(resolveRequestLocale({ pathname: "/en/search" }), "en");
  assert.equal(resolveRequestLocale({ langParam: "ar", cookieLocale: "en" }), "ar");
});
