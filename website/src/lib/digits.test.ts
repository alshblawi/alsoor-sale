import assert from "node:assert/strict";
import test from "node:test";
import { caretAfterDigits, digitsOnly, formatGroupedInteger, toEnglishDigits } from "./digits.ts";

test("eastern digits become english digits", () => {
  assert.equal(toEnglishDigits("١٢٣٤٥٦"), "123456");
  assert.equal(toEnglishDigits("۱۲۳"), "123");
  assert.equal(digitsOnly("١٠٠٬٠٠٠"), "100000");
});

test("mileage is grouped without changing the stored digits", () => {
  assert.equal(formatGroupedInteger("100000"), "100,000");
  assert.equal(digitsOnly("100,000"), "100000");
  assert.equal(formatGroupedInteger("٠٠١٠٠٠"), "1,000");
});

test("the caret stays on the same digit after a comma is inserted", () => {
  assert.equal(caretAfterDigits("100,000", 4), 5);
  assert.equal(caretAfterDigits("100,000", 0), 0);
});
