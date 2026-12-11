import type { Metadata } from "next";
import { Manrope, Tajawal } from "next/font/google";
import { headers } from "next/headers";
import { BackNav } from "@/components/back-nav";
import { FullscreenAd } from "@/components/fullscreen-ad";
import { HashRedirect } from "@/components/hash-redirect";
import { JsonLd } from "@/components/json-ld";
import { MobileDock } from "@/components/mobile-dock";
import { PremiumSplash } from "@/components/premium-splash";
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
  preload: false,
});

const tajawal = Tajawal({
  subsets: ["arabic", "latin"],
  weight: ["400", "500", "700", "800"],
  variable: "--font-tajawal",
  display: "swap",
  preload: true,
});

const splashOrbitIcons = [
  "/splash/orbit/villa.png",
  "/splash/orbit/car_key.png",
  "/splash/orbit/excavator.png",
  "/splash/orbit/iphone_rear.png",
  "/splash/orbit/land_cruiser.png",
] as const;

/** Critical splash CSS inlined so first paint is white + splash, not a blank flash. */
const splashCriticalCss = `
html,body{background:#fff;margin:0}
.premium-splash{position:fixed;inset:0;z-index:80;display:grid;place-items:center;background:#fff;pointer-events:none}
.premium-splash-stage{display:flex;flex-direction:column;align-items:center;gap:1.75rem;width:min(92vw,28rem)}
.premium-splash-orbit{--orbit-size:min(72vw,19rem);position:relative;width:var(--orbit-size);height:var(--orbit-size)}
.premium-splash-icon{position:absolute;width:calc(var(--orbit-size)*0.5236);height:calc(var(--orbit-size)*0.5236);left:50%;top:50%;margin:-26.18% 0 0 -26.18%;object-fit:contain;transform:rotate(calc(var(--i)*72deg)) translateY(calc(var(--orbit-size)*-0.42)) rotate(calc(var(--i)*-72deg))}
.premium-splash-name{margin:0;font-family:var(--font-tajawal),Tajawal,sans-serif;font-weight:800;font-size:clamp(2rem,8vw,2.75rem);color:#0B1B3A;text-align:center}
.premium-splash-slogan{margin:1.15rem 0 0;font-family:var(--font-tajawal),Tajawal,sans-serif;font-weight:500;font-size:clamp(0.85rem,3.2vw,1rem);color:#0B1B3A;text-align:center}
`;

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
      <head>
        <style dangerouslySetInnerHTML={{ __html: splashCriticalCss }} />
        {!adminPage
          ? splashOrbitIcons.map((href) => (
              <link key={href} rel="preload" as="image" href={href} type="image/png" />
            ))
          : null}
      </head>
      <body className="min-h-screen antialiased">
        <Script id="alsoor-theme-boot" strategy="beforeInteractive">
          {themeBootSource}
        </Script>
        <ThemeBoot />
        {!adminPage ? (
          <>
            {/* SSR shell so first HTML paint is already the splash (no blank body). */}
            <div
              id="alsoor-splash-ssr"
              className="premium-splash"
              data-locale={locale}
              aria-hidden="true"
              suppressHydrationWarning
            >
              <div className="premium-splash-stage">
                <div className="premium-splash-orbit is-static">
                  {splashOrbitIcons.map((src, index) => (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img
                      key={src}
                      src={src}
                      alt=""
                      className="premium-splash-icon"
                      style={{ ["--i" as string]: String(index) }}
                      width={120}
                      height={120}
                      decoding="sync"
                      fetchPriority={index === 0 ? "high" : "auto"}
                    />
                  ))}
                </div>
                <div className="premium-splash-copy" data-locale={locale}>
                  <p className="premium-splash-name">
                    {locale === "ar" ? "السور سيل" : "ALSOOR SALE"}
                  </p>
                  <p className="premium-splash-slogan">
                    {locale === "ar"
                      ? "سوق أكبر ، خيارات أكثر ، تجربة أفضل"
                      : "A bigger market, more choices, a better experience"}
                  </p>
                </div>
              </div>
            </div>
            <PremiumSplash locale={locale} />
          </>
        ) : null}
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
