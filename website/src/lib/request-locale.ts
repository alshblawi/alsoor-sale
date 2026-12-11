export type SiteLocale = "ar" | "en";

/**
 * Resolve website locale for a request.
 *
 * Fresh visits default to Arabic. Accept-Language is intentionally ignored.
 * Only an explicit `?lang=`, `/en` path, or saved `alsoor-locale` cookie
 * selects English. A saved cookie stays authoritative on later visits.
 */
export function resolveRequestLocale(input: {
  langParam?: string | null;
  pathname?: string;
  cookieLocale?: string | null;
}): SiteLocale {
  const lang = input.langParam ?? null;
  const pathname = input.pathname ?? "/";
  const englishPath = pathname === "/en" || pathname.startsWith("/en/");
  if (lang === "en" || englishPath) return "en";
  if (lang === "ar") return "ar";
  if (input.cookieLocale === "en") return "en";
  return "ar";
}
