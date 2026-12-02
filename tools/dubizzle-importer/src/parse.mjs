import { categorySlugFor, conditionFor, priceKwd } from "./map-listing.mjs";

function field(html, pattern) {
  const match = html.match(pattern);
  return match ? decode(match[1]).trim() : "";
}

function decode(value) {
  return value
    .replace(/&amp;/g, "&")
    .replace(/&quot;/g, '"')
    .replace(/&#39;|&apos;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&#(\d+);/g, (_, code) => String.fromCharCode(Number(code)));
}

function jsonLd(html) {
  const blocks = [...html.matchAll(/<script[^>]*type=["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi)];
  const found = [];
  for (const block of blocks) {
    try {
      const parsed = JSON.parse(block[1]);
      found.push(...(Array.isArray(parsed) ? parsed : [parsed]));
    } catch {
      // A broken block is ignored. The rest of the public page can still be read.
    }
  }
  return found;
}

function sourceIdFrom(url) {
  const path = new URL(url).pathname;
  const id = path.match(/(?:ID|id)(\d+)/) ?? path.match(/-(\d+)(?:\.html)?$/);
  return id ? id[1] : null;
}

export function parseListing(url, html) {
  const linked = jsonLd(html).find((item) => /product|offer|realestate|vehicle/i.test(String(item["@type"] ?? "")));
  const title = linked?.name || field(html, /<meta[^>]+property=["']og:title["'][^>]+content=["']([^"']+)["']/i)
    || field(html, /<h1[^>]*>([\s\S]*?)<\/h1>/i);
  const description = linked?.description || field(html, /<meta[^>]+name=["']description["'][^>]+content=["']([^"']+)["']/i);
  const priceText = linked?.offers?.price
    ? `${linked.offers.price} ${linked.offers.priceCurrency ?? "KWD"}`
    : field(html, /class=["'][^"']*price[^"']*["'][^>]*>([\s\S]*?)<\//i);
  const images = [
    ...(Array.isArray(linked?.image) ? linked.image : linked?.image ? [linked.image] : []),
    ...[...html.matchAll(/<meta[^>]+property=["']og:image["'][^>]+content=["']([^"']+)["']/gi)].map((match) => decode(match[1])),
  ].filter((image) => /^https:\/\//.test(String(image)));
  const specs = {};
  for (const row of html.matchAll(/<tr[^>]*>\s*<t[hd][^>]*>([\s\S]*?)<\/t[hd]>\s*<td[^>]*>([\s\S]*?)<\/td>/gi)) {
    const key = decode(row[1].replace(/<[^>]+>/g, "")).trim();
    const value = decode(row[2].replace(/<[^>]+>/g, "")).trim();
    if (key && value) specs[key] = value.slice(0, 200);
  }
  const publicText = `${title}\n${description}\n${html.replace(/<script[\s\S]*?<\/script>/gi, " ").replace(/<[^>]+>/g, " ")}`;
  return {
    sourceId: sourceIdFrom(url),
    sourceUrl: url,
    title: title.replace(/<[^>]+>/g, "").slice(0, 120),
    description: description.replace(/<[^>]+>/g, "").slice(0, 5000),
    priceKwd: priceKwd(priceText) ?? priceKwd(publicText),
    condition: conditionFor(`${title} ${description} ${Object.values(specs).join(" ")}`),
    specifications: specs,
    images: [...new Set(images)],
    categorySlug: categorySlugFor(url, title),
    cityName: specs.City || specs.Location || specs["المدينة"] || null,
    publicText,
  };
}

export function listingLinks(html, pageUrl) {
  const links = new Set();
  for (const match of html.matchAll(/href=["']([^"']+)["']/gi)) {
    try {
      const url = new URL(decode(match[1]), pageUrl);
      if (url.hostname !== "www.dubizzle.com.kw") continue;
      if (/\/ad\/|ID\d+|-\d+\.html/.test(url.pathname)) links.add(url.origin + url.pathname);
    } catch {
      // Skip malformed hrefs.
    }
  }
  const next = html.match(/<link[^>]+rel=["']next["'][^>]+href=["']([^"']+)["']/i)?.[1]
    ?? html.match(/href=["']([^"']+)["'][^>]*(?:rel=["']next["']|class=["'][^"']*next[^"']*["'])/i)?.[1];
  return { listings: [...links], next: next ? new URL(decode(next), pageUrl).href : null };
}
