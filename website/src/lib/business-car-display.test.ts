import assert from "node:assert/strict";
import test from "node:test";
import {
  firstBusinessCarPhotoPath,
  formatBusinessCarPrice,
  publicBusinessCarCondition,
  publicBusinessCarText,
} from "./business-car-display.ts";

test("business car prices drop redundant zeros and keep a real fraction", () => {
  assert.equal(formatBusinessCarPrice(8766), "8,766");
  assert.equal(formatBusinessCarPrice(8766.0), "8,766");
  assert.equal(formatBusinessCarPrice(15000), "15,000");
  assert.equal(formatBusinessCarPrice(250000), "250,000");
  assert.equal(formatBusinessCarPrice(500), "500");
  assert.equal(formatBusinessCarPrice(1000000), "1,000,000");
  assert.equal(formatBusinessCarPrice(10.5), "10.5");
  assert.equal(formatBusinessCarPrice(10.05), "10.05");
  assert.equal(formatBusinessCarPrice(10.005), "10.005");
  assert.equal(formatBusinessCarPrice(null), null);
});

test("technical values stay hidden for every business kind", () => {
  for (const value of ["not_applicable", "null", "undefined", "unknown"]) {
    assert.equal(publicBusinessCarCondition(value, true), "");
    assert.equal(publicBusinessCarText(value), "");
  }
  assert.equal(publicBusinessCarCondition("used", false), "Used");
  assert.equal(publicBusinessCarCondition("new", true), "جديد");
});

test("a vehicle photo is chosen and a business logo is ignored", () => {
  assert.equal(firstBusinessCarPhotoPath([
    { media_type: "image", storage_path: "car-businesses/office/logo.jpg", mime_type: "image/jpeg", position: 0 },
    { media_type: "image", storage_path: "listing-1/photo.jpg", mime_type: "image/jpeg", position: 1 },
  ]), "listing-1/photo.jpg");
  assert.equal(firstBusinessCarPhotoPath([
    { media_type: "image", storage_path: "listing-1/only.jpg", mime_type: "image/jpeg", position: 0 },
  ]), "listing-1/only.jpg");
  assert.equal(firstBusinessCarPhotoPath([]), null);
});
