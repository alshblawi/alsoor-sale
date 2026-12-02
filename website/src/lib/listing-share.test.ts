import assert from "node:assert/strict";
import test from "node:test";
import { APP_STORE_URL, imageBounds, iphoneOpenFallbackScript, isIphoneBrowser, isPreviewCrawler, listingAppUrl, listingShareMessage, listingShareUrl, whatsAppHref } from "./listing-share.ts";

test("a share message keeps the seller's wording and puts the listing link first", () => {
  const message = listingShareMessage({
    title: "Ford Mustang",
    description: "Premium ٢٠١٥\nشرط الفحص بحسب الإعلان.",
    price: "٦٢٠٠ KWD",
    id: "ad-1",
  });
  const lines = message.split("\n");
  assert.deepEqual(lines, [
    "Ford Mustang",
    "Premium ٢٠١٥",
    "شرط الفحص.",
    "6200 KWD",
    listingShareUrl("ad-1"),
    APP_STORE_URL,
  ]);
  assert.equal(message.indexOf(listingShareUrl("ad-1")) < message.indexOf(APP_STORE_URL), true);
});

test("image dimensions come from the original file header", () => {
  const png = Uint8Array.from([
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
    0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x04, 0xb0,
    0x00, 0x00, 0x03, 0x20,
    0x08, 0x02, 0x00, 0x00, 0x00,
  ]);
  assert.deepEqual(imageBounds(png), { width: 1200, height: 800 });
});

test("a missing price stays out of the message", () => {
  const message = listingShareMessage({
    title: "Camera",
    description: "",
    price: null,
    id: "ad-2",
  });
  assert.equal(message.split("\n").length, 3);
});

test("WhatsApp receives the message without sending it", () => {
  const href = whatsAppHref("+965 5000 1122", "Hello");
  assert.equal(href.startsWith("https://wa.me/96550001122?text="), true);
  assert.equal(decodeURIComponent(href.split("text=")[1] ?? ""), "Hello");
});

test("an iPhone opens the app before the App Store", () => {
  const script = iphoneOpenFallbackScript("668be791-2547-4c2d-a88c-d43b4698786f");
  assert.equal(script.includes(listingAppUrl("668be791-2547-4c2d-a88c-d43b4698786f")), true);
  assert.equal(script.indexOf(listingAppUrl("668be791-2547-4c2d-a88c-d43b4698786f")) < script.indexOf(APP_STORE_URL), true);
  assert.equal(script.includes("location.replace(storeUrl)"), true);
});

test("preview crawlers are not treated as an iPhone redirect", () => {
  assert.equal(isPreviewCrawler("WhatsApp/2.23.20.0"), true);
  assert.equal(isPreviewCrawler("facebookexternalhit/1.1"), true);
  assert.equal(isIphoneBrowser("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)"), true);
  assert.equal(isIphoneBrowser("WhatsApp/2.23.20.0 iPhone"), false);
});
