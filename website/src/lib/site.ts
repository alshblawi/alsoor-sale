export const SITE_URL = "https://alsoor.shop";
export const CONFIRM_URL = `${SITE_URL}/auth/confirm`;
export const SITE_NAME = "السور | ALSOOR";
export const HEADER_WORDMARK = "ALSOOR | السور";
export const HOME_TITLE = "السور | ALSOOR";
export const HOME_DESCRIPTION = "مع السور، إعلانك أسهل. تصفّح الأقسام وانشر إعلانك على ALSOOR.";

export const PRIVATE_PATHS = [
  "/admin",
  "/account",
  "/auth",
  "/menu/admin",
];

/** Keeps redirects on an in-app path. Rejects localhost, ports, and app schemes. */
export function safeInternalPath(value: unknown, fallback = "/") {
  if (typeof value !== "string") return fallback;
  const path = value.trim();
  if (!path.startsWith("/") || path.startsWith("//") || path.includes("\\") || path.includes("://")) return fallback;
  const lower = path.toLowerCase();
  if (lower.includes("localhost") || lower.includes("127.0.0.1") || lower.includes("forsale:") || lower.includes("alsoor:")) {
    return fallback;
  }
  return path;
}

/** Successful sign-in opens the requested page, and the bare account page returns home. */
export function postLoginPath(value: unknown) {
  const next = safeInternalPath(value, "/");
  const path = next.split("?")[0] || "/";
  if (path === "/account") return "/";
  return next;
}

/** Public production URL, except the local preview ports used while developing. */
export function browserRedirect(path: string, host: string | null) {
  const safe = safeInternalPath(path, "/");
  const normalized = (host ?? "").split(",")[0]?.trim().toLowerCase() ?? "";
  const localPreview = normalized.endsWith(":3456") || normalized === "localhost:3000";
  if (localPreview) return safe;
  return `${SITE_URL}${safe}`;
}

export function absoluteUrl(path = "/") {
  if (path.startsWith("http")) return path;
  return `${SITE_URL}${path.startsWith("/") ? path : `/${path}`}`;
}

export function languageUrl(path: string, language: "ar" | "en") {
  const clean = path.startsWith("/") ? path : `/${path}`;
  const arabic = clean === "/" ? SITE_URL : `${SITE_URL}${clean}`;
  if (language === "ar") return arabic;
  return clean === "/" ? `${SITE_URL}/en` : `${SITE_URL}/en${clean}`;
}
