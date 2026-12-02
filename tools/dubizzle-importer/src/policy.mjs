const DISALLOWED = [
  "/ajax/",
  "/adminpanel/",
  "/myaccount/",
  "/adprint/",
  "/ad/leaflet/",
  "/ad/contact/",
  "/payment/",
  "/adding/",
  "/i2/ad/abuse/",
  "/m/ad/abuse/",
  "/profile/",
  "/en/profile/",
  "/account",
  "/en/account",
  "/api/",
  "/post/",
  "/edit/",
  "/chat/",
  "/payments/",
  "/captchachallenge",
  "/en/captchachallenge",
];

const AUTHORIZATION_PHRASES = [
  "authorized for republication on alsoor",
  "authorised for republication on alsoor",
  "republish on alsoor",
  "مصرح بإعادة النشر على السور",
  "مصرح باعادة النشر على السور",
];

export function isAllowedListingUrl(value) {
  let url;
  try {
    url = new URL(value);
  } catch {
    return false;
  }
  if (url.protocol !== "https:" || url.hostname !== "www.dubizzle.com.kw") return false;
  const path = decodeURIComponent(url.pathname).toLowerCase();
  if (DISALLOWED.some((prefix) => path.includes(prefix))) return false;
  const query = url.search.toLowerCase();
  if (/[?&](filter|sorting|search|minphotocount|product)=/.test(query)) return false;
  if (path.includes("/q-") || path.includes("/raw-filters")) return false;
  return true;
}

export function isSecurityBlock(status, headers, body) {
  const authenticate = String(headers?.get?.("www-authenticate") ?? headers?.["www-authenticate"] ?? "");
  const title = String(body ?? "").slice(0, 4000).toLowerCase();
  return (
    status === 401 ||
    status === 403 ||
    /hb-interstitialcaptcha|hb-login/i.test(authenticate) ||
    title.includes("security check") ||
    title.includes("captcha")
  );
}

export function visiblePhone(text) {
  const source = String(text ?? "");
  if (/show (the )?number|login to (see|view)|sign in to (see|view)|hidden number|رقم مخفي/i.test(source)) {
    return null;
  }
  const tel = source.match(/tel:\s*(\+?965[\d\s-]{8,16})/i);
  const raw = tel?.[1] ?? source.match(/(?:\+965|00965|965)[\s-]*([569]\d{7})/)?.[0];
  if (!raw) return null;
  const digits = raw.replace(/\D/g, "").replace(/^00965/, "965").replace(/^965/, "");
  if (!/^[569]\d{7}$/.test(digits)) return null;
  return `+965${digits}`;
}

export function explicitlyAuthorized(text, sourceId, authorization) {
  const haystack = String(text ?? "").toLowerCase();
  if (AUTHORIZATION_PHRASES.some((phrase) => haystack.includes(phrase))) {
    return { ok: true, by: "listing-text" };
  }
  const entry = (authorization?.entries ?? []).find((item) => item.sourceId === sourceId);
  if (!entry) return { ok: false, by: null };
  return { ok: true, by: "authorization-file", phone: entry.phone ?? null };
}

export function eligibleListing(listing, authorization) {
  if (!listing?.sourceId || !listing.sourceUrl) return { ok: false, reason: "missing-source" };
  if (!isAllowedListingUrl(listing.sourceUrl)) return { ok: false, reason: "disallowed-url" };
  const phone = visiblePhone(listing.publicText);
  if (!phone) return { ok: false, reason: "no-public-phone" };
  const permission = explicitlyAuthorized(listing.publicText, listing.sourceId, authorization);
  if (!permission.ok) return { ok: false, reason: "not-authorized-for-alsoor" };
  if (permission.phone && permission.phone !== phone) return { ok: false, reason: "phone-mismatch" };
  if (!listing.categorySlug) return { ok: false, reason: "unmapped-category" };
  return { ok: true, phone, by: permission.by };
}
