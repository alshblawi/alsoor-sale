import assert from "node:assert/strict";
import test from "node:test";
import { formatPrice, kuwaitListingTime, relativePublicationTime } from "./format.ts";

test("KWD display drops only trailing fils", () => {
  assert.equal(formatPrice(450), "450");
  assert.equal(formatPrice(1200), "1,200");
  assert.equal(formatPrice(450.25), "450.250");
  assert.equal(formatPrice(25.5), "25.500");
  assert.equal(formatPrice(10.05), "10.050");
  assert.equal(formatPrice(10.005), "10.005");
});

test("listing time is a 12-hour Kuwait clock with English digits", () => {
  const morning = new Date("2026-06-01T05:30:00Z");
  const evening = new Date("2026-06-01T09:06:00Z");
  const midnight = new Date("2026-05-31T21:06:00Z");
  assert.equal(kuwaitListingTime(morning, "en"), "08:30 AM");
  assert.equal(kuwaitListingTime(morning, "ar"), "08:30 ص");
  assert.equal(kuwaitListingTime(evening, "en"), "12:06 PM");
  assert.equal(kuwaitListingTime(evening, "ar"), "12:06 م");
  assert.equal(kuwaitListingTime(midnight, "en"), "12:06 AM");
  assert.equal(kuwaitListingTime(midnight, "ar"), "12:06 ص");
});

test("relative publication time keeps Arabic dual and English plurals", () => {
  const published = "2026-12-01T12:00:00.000Z";
  const at = (ms: number) => new Date("2026-12-01T12:00:00.000Z").getTime() + ms;
  assert.equal(relativePublicationTime(published, "en", at(5 * 60_000)), "5 minutes ago");
  assert.equal(relativePublicationTime(published, "en", at(2 * 60 * 60_000)), "2 hours ago");
  assert.equal(relativePublicationTime(published, "ar", at(60_000)), "قبل دقيقة");
  assert.equal(relativePublicationTime(published, "ar", at(2 * 60_000)), "قبل دقيقتين");
  assert.equal(relativePublicationTime(published, "ar", at(2 * 60 * 60_000)), "قبل ساعتين");
  assert.equal(relativePublicationTime(published, "ar", at(2 * 24 * 60 * 60_000)), "قبل يومين");
  assert.equal(relativePublicationTime(published, "ar", at(14 * 24 * 60 * 60_000)), "قبل أسبوعين");
  assert.equal(relativePublicationTime(published, "ar", at(5 * 24 * 60 * 60_000)), "قبل 5 أيام");
  assert.equal(relativePublicationTime(published, "ar", at(11 * 60 * 60_000)), "قبل 11 ساعة");
});
