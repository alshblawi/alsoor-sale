import { cookies, headers } from "next/headers";
import type { Locale } from "./i18n";

export type ThemeName = "light" | "dark" | "system";

export async function requestPreferences() {
  const headerStore = await headers();
  const cookieStore = await cookies();
  const localeHeader = headerStore.get("x-alsoor-locale");
  const themeHeader = headerStore.get("x-alsoor-theme");
  // Default Arabic. Only an explicit en header/cookie selects English.
  const locale: Locale =
    localeHeader === "en" || cookieStore.get("alsoor-locale")?.value === "en"
      ? "en"
      : "ar";
  const themeValue = themeHeader || cookieStore.get("alsoor-theme")?.value;
  const theme: ThemeName = themeValue === "dark" || themeValue === "system" ? themeValue : "light";
  const country = "KW";
  return { locale, theme, country };
}
