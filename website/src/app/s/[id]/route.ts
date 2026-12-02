import { formatPrice } from "@/lib/format";
import { t } from "@/lib/i18n";
import {
  APP_STORE_URL,
  iphoneOpenFallbackScript,
  isIphoneBrowser,
  isPreviewCrawler,
  listingAppUrl,
  listingShareUrl,
  openGraphImage,
  sellerShareText,
} from "@/lib/listing-share";
import { listingById } from "@/lib/listings";
import { requestPreferences } from "@/lib/preferences";
import { toEnglishDigits } from "@/lib/digits";

const listingId = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export async function GET(request: Request, context: { params: Promise<{ id: string }> }) {
  const { id } = await context.params;
  if (!listingId.test(id)) return text("Not found", 404);
  const listing = await listingById(id);
  if (!listing) return text("Not found", 404);

  const userAgent = request.headers.get("user-agent") ?? "";
  const crawler = isPreviewCrawler(userAgent);
  const iphone = isIphoneBrowser(userAgent);
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const title = listing.title.trim();
  const description = sellerShareText(listing.description);
  const price = listing.price == null ? "" : toEnglishDigits(`${formatPrice(listing.price)} ${copy.kwd}`);
  const preview = description || title;
  const image = await openGraphImage(listing.imageUrl ?? listing.imageUrls[0]);
  const shareUrl = listingShareUrl(id);
  const storeLabel = locale === "ar" ? "افتح في App Store" : "Open in the App Store";
  const openLabel = locale === "ar" ? "افتح في السور" : "Open in ALSOOR";
  const appUrl = listingAppUrl(id);
  const redirect = iphone
    ? `<script>${iphoneOpenFallbackScript(id)}</script>`
    : "";
  const imageTags = image
    ? `<meta property="og:image" content="${escapeHtml(image.url)}">
<meta property="og:image:secure_url" content="${escapeHtml(image.url)}">
<meta property="og:image:type" content="${escapeHtml(image.type)}">
<meta property="og:image:width" content="${image.width}">
<meta property="og:image:height" content="${image.height}">
<meta property="og:image:alt" content="${escapeHtml(title)}">
<meta name="twitter:image" content="${escapeHtml(image.url)}">`
    : "";
  const body = crawler
    ? `<article><h1>${escapeHtml(title)}</h1>${description ? `<p>${escapeHtml(description)}</p>` : ""}${price ? `<p>${escapeHtml(price)}</p>` : ""}${image ? `<img src="${escapeHtml(image.url)}" alt="${escapeHtml(title)}" width="${image.width}" height="${image.height}">` : ""}</article>`
    : `<main><p>ALSOOR SALE</p><a href="${appUrl}">${escapeHtml(openLabel)}</a><a href="${APP_STORE_URL}">${escapeHtml(storeLabel)}</a></main>`;

  const html = `<!doctype html>
<html lang="${locale}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title>
<link rel="canonical" href="${shareUrl}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="ALSOOR SALE">
<meta property="og:url" content="${shareUrl}">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(preview)}">
${imageTags}
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(preview)}">
<meta name="description" content="${escapeHtml(preview)}">
${redirect}
</head>
<body>
${body}
</body>
</html>`;

  return new Response(html, {
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Cache-Control": "private, no-store",
      "Vary": "User-Agent",
    },
  });
}

function text(body: string, status: number) {
  return new Response(body, { status, headers: { "Content-Type": "text/plain; charset=utf-8" } });
}

function escapeHtml(value: string) {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}
