import { toEnglishDigits } from "./digits.ts";
import { SITE_URL } from "./site.ts";

export const APP_STORE_URL = "https://apps.apple.com/app/id6832023269";
export const SHARE_ORIGIN = "https://alsoor.shop";

export function absolutePreviewImage(image: string | null | undefined) {
  const raw = image?.trim() ?? "";
  if (raw.startsWith("https://") || raw.startsWith("http://")) return raw;
  if (raw.startsWith("/")) return `${SITE_URL}${raw}`;
  return "";
}

export function listingShareUrl(id: string) {
  return `${SHARE_ORIGIN}/s/${encodeURIComponent(id)}`;
}

export function listingAppUrl(id: string) {
  return `alsoor://s/${encodeURIComponent(id)}`;
}

/** Opens the installed app, then the App Store only if that open does not leave the page. */
export function iphoneOpenFallbackScript(id: string) {
  const appUrl = listingAppUrl(id);
  const storeUrl = APP_STORE_URL;
  return `(function(){var appUrl=${JSON.stringify(appUrl)};var storeUrl=${JSON.stringify(storeUrl)};var opened=false;function mark(){opened=true;}document.addEventListener("visibilitychange",function(){if(document.hidden)mark();});window.addEventListener("pagehide",mark);window.addEventListener("blur",mark);window.location.href=appUrl;window.setTimeout(function(){if(!opened&&!document.hidden)window.location.replace(storeUrl);},1600);})();`;
}

/** Removes system-written filler while leaving the seller's own wording intact. */
export function sellerShareText(value: string) {
  return value
    .replaceAll("بحسب الإعلان", "")
    .replace(/[ \t]+([.,،])/g, "$1")
    .replace(/[ \t]{2,}/g, " ")
    .replace(/[ \t]+\n/g, "\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

export function listingShareMessage(input: {
  title: string;
  description: string;
  price: string | null;
  id: string;
}) {
  const lines = [
    input.title.trim(),
    sellerShareText(input.description),
    input.price ? toEnglishDigits(input.price.trim()) : "",
    listingShareUrl(input.id),
    APP_STORE_URL,
  ].filter((line) => line.length > 0);
  return lines.join("\n");
}

export function imageBounds(bytes: Uint8Array) {
  if (bytes.length >= 24 && bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47) {
    return { width: readU32(bytes, 16), height: readU32(bytes, 20) };
  }
  if (bytes.length > 4 && bytes[0] === 0xff && bytes[1] === 0xd8) {
    let offset = 2;
    while (offset + 9 < bytes.length) {
      if (bytes[offset] !== 0xff) {
        offset += 1;
        continue;
      }
      const marker = bytes[offset + 1];
      if (marker === 0xc0 || marker === 0xc1 || marker === 0xc2) {
        return { height: readU16(bytes, offset + 5), width: readU16(bytes, offset + 7) };
      }
      if (marker === 0xd8 || marker === 0xd9 || marker === 0x01 || (marker >= 0xd0 && marker <= 0xd7)) {
        offset += 2;
        continue;
      }
      const size = readU16(bytes, offset + 2);
      if (size < 2) return null;
      offset += 2 + size;
    }
  }
  return null;
}

const previewCache = new Map<string, PreviewImage>();

export type PreviewImage = {
  url: string;
  width: number;
  height: number;
  type: string;
};

/** Reads the original image headers so WhatsApp receives a sized HTTPS image. */
export async function openGraphImage(image: string | null | undefined): Promise<PreviewImage | null> {
  const url = absolutePreviewImage(image);
  if (!url.startsWith("https://")) return null;
  const cached = previewCache.get(url);
  if (cached) return cached;
  try {
    const response = await fetch(url, {
      headers: { Range: "bytes=0-262143" },
      redirect: "follow",
      signal: AbortSignal.timeout(5000),
    });
    if (response.status !== 200 && response.status !== 206) return null;
    const type = (response.headers.get("content-type") ?? "").split(";")[0].trim().toLowerCase();
    if (!type.startsWith("image/")) return null;
    let bytes = new Uint8Array(await response.arrayBuffer());
    let bounds = imageBounds(bytes);
    const total = Number((response.headers.get("content-range") ?? "").split("/")[1]);
    if (!bounds && Number.isFinite(total) && total > bytes.length && total <= 2_000_000) {
      const full = await fetch(url, { redirect: "follow", signal: AbortSignal.timeout(8000) });
      if (full.ok) {
        bytes = new Uint8Array(await full.arrayBuffer());
        bounds = imageBounds(bytes);
      }
    }
    if (!bounds || bounds.width < 1 || bounds.height < 1) return null;
    const facts = { url, width: bounds.width, height: bounds.height, type };
    previewCache.set(url, facts);
    return facts;
  } catch {
    return null;
  }
}

function readU16(bytes: Uint8Array, offset: number) {
  return (bytes[offset] << 8) | bytes[offset + 1];
}

function readU32(bytes: Uint8Array, offset: number) {
  return (readU16(bytes, offset) << 16) | readU16(bytes, offset + 2);
}

export function whatsAppHref(phone: string, message: string) {
  const digits = phone.replace(/\D/g, "");
  return `https://wa.me/${digits}?text=${encodeURIComponent(message)}`;
}

/** Social clients that need Open Graph HTML instead of an App Store redirect. */
export function isPreviewCrawler(userAgent: string) {
  return /whatsapp|facebookexternalhit|facebot|twitterbot|telegrambot|slackbot|linkedinbot|discordbot|pinterest|googlebot|bingbot|applebot|embedly|redditbot|iframely|opengraph|meta-externalagent|skypeuripreview|ia_archiver/i.test(userAgent);
}

export function isIphoneBrowser(userAgent: string) {
  return /iPhone|iPod/i.test(userAgent) && !isPreviewCrawler(userAgent);
}
