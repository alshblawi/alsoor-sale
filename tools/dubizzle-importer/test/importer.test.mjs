import assert from "node:assert/strict";
import test from "node:test";
import { eligibleListing, isAllowedListingUrl, visiblePhone } from "../src/policy.mjs";
import { categorySlugFor, draftListing, priceKwd } from "../src/map-listing.mjs";
import { parseListing } from "../src/parse.mjs";
import { dryRun } from "../src/dry-run.mjs";

const page = (id, phone, extra = "") => `<!doctype html>
<html><head>
<meta property="og:title" content="Used iPhone ${id}">
<meta name="description" content="Clean phone">
<meta property="og:image" content="https://images.example/${id}.jpg">
</head><body>
<h1>Used iPhone ${id}</h1>
<p>50 KWD</p>
<a href="tel:${phone}">${phone}</a>
${extra}
<table><tr><th>City</th><td>Hawalli</td></tr></table>
</body></html>`;

test("public contact pages and hidden numbers stay out", () => {
  assert.equal(isAllowedListingUrl("https://www.dubizzle.com.kw/ad/contact/12"), false);
  assert.equal(isAllowedListingUrl("https://www.dubizzle.com.kw/en/ad/iphone-ID12.html"), true);
  assert.equal(visiblePhone("Login to see the number"), null);
  assert.equal(visiblePhone("99****12"), null);
  assert.equal(visiblePhone("tel:+96551234567"), "+96551234567");
});

test("a public phone is not enough without ALSOOR authorization", () => {
  const listing = parseListing(
    "https://www.dubizzle.com.kw/en/mobile-phones/iphone-ID44.html",
    page(44, "+96551234567"),
  );
  assert.equal(listing.categorySlug, "electronics-iphone");
  assert.equal(priceKwd("50 KWD"), 50);
  assert.equal(eligibleListing(listing, { entries: [] }).reason, "not-authorized-for-alsoor");
  const allowed = parseListing(
    "https://www.dubizzle.com.kw/en/mobile-phones/iphone-ID45.html",
    page(45, "+96551234567", "<p>Authorized for republication on ALSOOR</p>"),
  );
  const decision = eligibleListing(allowed, { entries: [] });
  assert.equal(decision.ok, true);
  const draft = draftListing(allowed, decision.phone);
  assert.equal(draft.publish, false);
  assert.equal(draft.status, "draft");
  assert.deepEqual(draft.attributes, {});
  assert.equal(draft.contact_phone_published, false);
});

test("dry run stops at the security check and writes nothing eligible", async () => {
  const report = await dryRun({
    limit: 10,
    sleep: async () => {},
    fetchImpl: async () => ({
      ok: false,
      status: 401,
      headers: { get: (name) => (name === "www-authenticate" ? "hb-interstitialCaptcha, hb-login" : "") },
      text: async () => "Security check | Dubizzle",
    }),
  });
  assert.equal(report.blocked.reason, "security-check");
  assert.equal(report.eligible.length, 0);
  assert.equal(report.database, "not-contacted");
});

test("dry run keeps ten authorized listings and skips a duplicate", async () => {
  const authorizationText = "<p>مصرح بإعادة النشر على السور</p>";
  const pages = new Map([
    ["https://www.dubizzle.com.kw/en/", `<a href="/en/mobile-phones/iphone-ID1.html">one</a>`],
  ]);
  for (let id = 1; id <= 12; id += 1) {
    const url = `https://www.dubizzle.com.kw/en/mobile-phones/iphone-ID${id}.html`;
    pages.set(url, page(id, "+96551234567", authorizationText) + (id < 12 ? `<a href="/en/mobile-phones/iphone-ID${id + 1}.html">next</a>` : ""));
    if (id === 1) pages.set("https://www.dubizzle.com.kw/en/", `${pages.get("https://www.dubizzle.com.kw/en/")}`);
  }
  pages.set(
    "https://www.dubizzle.com.kw/en/",
    Array.from({ length: 12 }, (_, index) => `<a href="/en/mobile-phones/iphone-ID${index + 1}.html">${index + 1}</a>`).join(""),
  );
  const report = await dryRun({
    limit: 10,
    seen: new Set(["1"]),
    sleep: async () => {},
    maxPages: 30,
    fetchImpl: async (url) => ({
      ok: true,
      status: 200,
      headers: { get: () => "" },
      text: async () => pages.get(url) ?? "",
    }),
  });
  assert.deepEqual(report.duplicates, ["1"]);
  assert.equal(report.eligible.length, 10);
  assert.equal(report.eligible[0].source.id, "2");
  assert.equal(categorySlugFor(report.eligible[0].source.url, "iPhone"), "electronics-iphone");
});
