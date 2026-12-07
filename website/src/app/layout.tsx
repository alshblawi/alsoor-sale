import type { Metadata } from "next";
import { Manrope, Tajawal } from "next/font/google";
import { headers } from "next/headers";
import { BackNav } from "@/components/back-nav";
import { FullscreenAd } from "@/components/fullscreen-ad";
import { HashRedirect } from "@/components/hash-redirect";
import { JsonLd } from "@/components/json-ld";
import { MobileDock } from "@/components/mobile-dock";
import { SiteFooter } from "@/components/site-chrome";
import { SiteHeader } from "@/components/site-header";
import { ThemeBoot, themeBootSource } from "@/components/theme-boot";
import Script from "next/script";
import { t } from "@/lib/i18n";
import { currentPath } from "@/lib/nav";
import { requestPreferences } from "@/lib/preferences";
import { HOME_DESCRIPTION, HOME_TITLE, SITE_NAME, SITE_URL } from "@/lib/site";
import "./globals.css";

const manrope = Manrope({
  subsets: ["latin"],
  variable: "--font-manrope",
  display: "swap",
});

const tajawal = Tajawal({
  subsets: ["arabic", "latin"],
  weight: ["400", "500", "700", "800"],
  variable: "--font-tajawal",
  display: "swap",
});

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: { default: HOME_TITLE, template: "%s | ALSOOR SALE" },
  description: HOME_DESCRIPTION,
  applicationName: SITE_NAME,
  appleWebApp: {
    title: "ALSOOR SALE",
  },
  icons: {
    icon: [
      { url: "/favicon.ico" },
      { url: "/favicon-16x16.png", sizes: "16x16", type: "image/png" },
      { url: "/favicon-32x32.png", sizes: "32x32", type: "image/png" },
      { url: "/icon-192.png", sizes: "192x192", type: "image/png" },
      { url: "/icon-512.png", sizes: "512x512", type: "image/png" },
    ],
    apple: [{ url: "/apple-touch-icon.png", sizes: "180x180", type: "image/png" }],
  },
  manifest: "/site.webmanifest",
  verification: process.env.GOOGLE_SITE_VERIFICATION
    ? { google: process.env.GOOGLE_SITE_VERIFICATION }
    : undefined,
};

export default async function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  const { locale, theme } = await requestPreferences();
  const headerStore = await headers();
  const nextPath = headerStore.get("x-alsoor-path") || "/";
  const path = currentPath(nextPath);
  const adminPage = process.env.ALSOOR_ADMIN_ONLY === "true" || path === "/admin" || path.startsWith("/admin/");
  const signedIn = Boolean(headerStore.get("x-alsoor-user"));
  const copy = t(locale);
  return (
    <html
      lang={locale}
      dir={locale === "ar" ? "rtl" : "ltr"}
      className={`${theme === "dark" ? "dark" : ""} ${manrope.variable} ${tajawal.variable}`}
    >
      <body className="min-h-screen antialiased">
        <Script id="alsoor-theme-boot" strategy="beforeInteractive">
          {themeBootSource}
        </Script>
        <ThemeBoot />
        <a href="#content" className="sr-only focus:not-sr-only focus:absolute focus:start-4 focus:top-4 focus:z-50 focus:rounded-lg focus:bg-surface focus:px-3 focus:py-2">{copy.skip}</a>
        {adminPage ? <main id="content">{children}</main> : <>
        <JsonLd
          data={[
            {
              "@context": "https://schema.org",
              "@type": "Organization",
              name: SITE_NAME,
              url: SITE_URL,
              logo: `${SITE_URL}/alsoor-sale-icon.png`,
            },
            {
              "@context": "https://schema.org",
              "@type": "WebSite",
              name: SITE_NAME,
              url: SITE_URL,
              inLanguage: ["ar", "en"],
              potentialAction: {
                "@type": "SearchAction",
                target: `${SITE_URL}/search?q={search_term_string}`,
                "query-input": "required name=search_term_string",
              },
            },
          ]}
        />
        <HashRedirect />
        <SiteHeader locale={locale} theme={theme} signedIn={signedIn} />
        <main id="content" className={`mx-auto w-full min-w-0 max-w-7xl px-4 pb-6 pt-3 sm:px-6 lg:pb-10 lg:pt-4 ${currentPath(nextPath) === "/" ? "" : "min-h-[70vh]"}`}>
          <BackNav label={copy.back} />
          {children}
        </main>
        <SiteFooter locale={locale} signedIn={signedIn} />
        <MobileDock locale={locale} signedIn={signedIn} />
        <FullscreenAd closeLabel={copy.fullscreenAdClose} />
        </>}
      </body>
    </html>
  );
}
