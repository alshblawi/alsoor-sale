import { isAllowedListingUrl, eligibleListing } from "./policy.mjs";
import { draftListing } from "./map-listing.mjs";
import { listingLinks, parseListing } from "./parse.mjs";
import { createClient } from "./http.mjs";
import { stageImages } from "./images.mjs";

const START = "https://www.dubizzle.com.kw/en/";

export async function dryRun({
  limit = 10,
  authorization = { entries: [] },
  seen = new Set(),
  fetchImpl,
  sleep,
  log = () => {},
  imageDirectory = null,
  maxPages = 5,
} = {}) {
  const request = createClient({ fetchImpl, sleep, log, retries: 3, minIntervalMs: 2000 });
  const report = {
    mode: "dry-run",
    database: "not-contacted",
    publish: false,
    requested: limit,
    eligible: [],
    rejected: [],
    duplicates: [],
    blocked: null,
    pagesFetched: 0,
  };
  const queue = [START];
  const visited = new Set();
  try {
    while (queue.length && report.eligible.length < limit && report.pagesFetched < maxPages) {
      const pageUrl = queue.shift();
      if (!pageUrl || visited.has(pageUrl) || !isAllowedListingUrl(pageUrl)) continue;
      visited.add(pageUrl);
      const html = await request(pageUrl);
      report.pagesFetched += 1;
      const found = listingLinks(html, pageUrl);
      if (found.next && isAllowedListingUrl(found.next)) queue.push(found.next);
      for (const link of found.listings) {
        if (report.eligible.length >= limit) break;
        if (!isAllowedListingUrl(link) || visited.has(link)) continue;
        visited.add(link);
        const listingHtml = await request(link);
        report.pagesFetched += 1;
        const parsed = parseListing(link, listingHtml);
        if (seen.has(parsed.sourceId)) {
          report.duplicates.push(parsed.sourceId);
          continue;
        }
        const decision = eligibleListing(parsed, authorization);
        if (!decision.ok) {
          report.rejected.push({ sourceId: parsed.sourceId, url: link, reason: decision.reason });
          continue;
        }
        const draft = draftListing(parsed, decision.phone);
        draft.permission = decision.by;
        if (imageDirectory) {
          draft.images = await stageImages(parsed, { fetchImpl, directory: imageDirectory, log });
        } else {
          draft.images = parsed.images.map((sourceUrl) => ({ sourceUrl, storagePath: null, staged: false }));
        }
        report.eligible.push(draft);
      }
    }
  } catch (error) {
    if (error.code !== "security-check") throw error;
    report.blocked = {
      reason: "security-check",
      detail: "Dubizzle returned a login or captcha challenge. The importer stopped. Contact and hidden-number endpoints were not requested.",
    };
    log({ level: "stopped", message: report.blocked.detail });
  }
  report.summary = {
    eligible: report.eligible.length,
    rejected: report.rejected.length,
    duplicates: report.duplicates.length,
    complete: report.eligible.length >= limit && !report.blocked,
  };
  return report;
}
