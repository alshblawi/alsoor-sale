import assert from "node:assert/strict";
import test from "node:test";
import { errorText } from "./i18n.ts";

test("a cached egress refusal names the free-plan limit", () => {
  const raw =
    "Service for this project is restricted due to the following violations: exceed_cached_egress_quota.";
  assert.match(errorText("en", raw), /free-plan data limit/);
  assert.match(errorText("ar", raw), /الخطة المجانية/);
  assert.equal(errorText("en", "connection_failed"), "The connection failed. Check your network and try again.");
});
