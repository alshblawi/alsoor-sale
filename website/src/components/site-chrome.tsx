import Link from "next/link";
import { registrationPages } from "@/lib/business-registration";
import { CATEGORIES } from "@/lib/categories";
import { t, type Locale } from "@/lib/i18n";
import { AdCarousel } from "./ad-carousel";
import type { HomeBanner } from "@/lib/banner-types";
export function CategoryNav({ locale, active }: { locale: Locale; active?: string }) {
  return (
    <nav aria-label={t(locale).categories} className="-mx-1 flex gap-2 overflow-x-auto px-1 pb-1">
      {CATEGORIES.map((category) => {
        const selected = category.slug === active;
        return (
          <Link
            key={category.slug}
            href={`/categories/${category.slug}`}
            aria-current={selected ? "page" : undefined}
            className={`inline-flex shrink-0 items-center rounded-full border px-3.5 py-2 text-sm font-semibold ${selected ? "border-transparent bg-[#22C55E] text-white" : "border-line bg-surface text-muted hover:text-foreground"}`}
          >
            {locale === "ar" ? category.ar : category.en}
          </Link>
        );
      })}
    </nav>
  );
}

export function AdBanner({ locale, banners }: { locale: Locale; banners: HomeBanner[] }) {
  if (banners.length === 0) return null;
  return (
    <aside>
      <AdCarousel banners={banners} locale={locale} />
    </aside>
  );
}

export function SiteFooter({ locale }: { locale: Locale; signedIn?: boolean }) {
  const copy = t(locale);
  const year = new Date().getFullYear();
  const copyright = locale === "ar"
    ? `© ${year} السور | ALSOOR. جميع الحقوق محفوظة.`
    : `© ${year} ALSOOR. All rights reserved.`;
  return (
    <footer className="site-footer mt-10 border-t border-line bg-surface">
      <div className="site-footer-grid mx-auto grid max-w-7xl gap-6 px-4 py-8 sm:grid-cols-2 sm:px-6 lg:grid-cols-4">
        <div className="site-footer-brand space-y-1">
          <p className="text-base font-extrabold tracking-tight">ALSOOR</p>
          <p className="text-sm font-semibold">{copy.brandShort}</p>
          <p className="text-sm leading-6 text-muted">{copy.heroTitle}</p>
        </div>
        <nav className="space-y-2 text-sm font-semibold" aria-label={copy.about}>
          <p className="site-footer-label text-xs font-bold tracking-wide text-muted">{copy.about}</p>
          <Link href="/about" className="block hover:text-brand">{copy.about}</Link>
          <Link href="/qr" className="block hover:text-brand">{copy.websiteQr}</Link>
          <Link href="/support?desk=administration" className="block hover:text-brand">{copy.contactUs}</Link>
          {registrationPages.map((page) => (
            <Link key={page.href} href={page.href} className="block hover:text-brand">{locale === "ar" ? page.ar : page.en}</Link>
          ))}
          <Link href="/support" className="block hover:text-brand">{copy.customerSupport}</Link>
        </nav>
        <nav className="space-y-2 text-sm font-semibold" aria-label={copy.privacy}>
          <p className="site-footer-label text-xs font-bold tracking-wide text-muted">{copy.privacy}</p>
          <Link href="/privacy" className="block hover:text-brand">{copy.privacy}</Link>
          <Link href="/terms" className="block hover:text-brand">{copy.terms}</Link>
        </nav>
        <div className="site-footer-social space-y-2">
          <a
            href="https://www.instagram.com/alsoorsale/"
            className="inline-flex items-center gap-2 text-sm font-semibold hover:text-brand"
            target="_blank"
            rel="noreferrer"
          >
            <InstagramIcon />
            {copy.instagram}
          </a>
          <a
            href="https://www.tiktok.com/@alsoorsale"
            className="inline-flex items-center gap-2 text-sm font-semibold hover:text-brand"
            target="_blank"
            rel="noreferrer"
          >
            <TikTokIcon />
            {copy.tiktok}
          </a>
        </div>
      </div>
      <div className="border-t border-line">
        <p className="site-footer-copy mx-auto w-full max-w-7xl px-4 py-3 text-center text-xs text-muted sm:px-6" dir={locale === "ar" ? "rtl" : "ltr"}>{copyright}</p>
      </div>
    </footer>
  );
}

function TikTokIcon() {
  return (
    <svg viewBox="0 0 24 24" className="h-[18px] w-[18px]" aria-hidden="true">
      <path
        fill="currentColor"
        d="M14.5 3c.4 2.4 1.8 4.1 4.2 4.4v2.5c-1.5 0-2.9-.5-4.2-1.3v6.7c0 3.4-2.7 6.2-6.2 6.2S2.1 18.7 2.1 15.3c0-3.3 2.6-6 5.9-6.2v2.7c-1.6.2-2.9 1.6-2.9 3.3 0 1.8 1.5 3.3 3.3 3.3s3.3-1.5 3.3-3.3V3h2.8Z"
      />
    </svg>
  );
}

function InstagramIcon() {
  return (
    <svg viewBox="0 0 24 24" className="h-[18px] w-[18px]" aria-hidden="true">
      <defs>
        <linearGradient id="ig" x1="0" y1="1" x2="1" y2="0">
          <stop offset="0" stopColor="#FEDA75" />
          <stop offset="0.3" stopColor="#FA7E1E" />
          <stop offset="0.55" stopColor="#D62976" />
          <stop offset="0.8" stopColor="#962FBF" />
          <stop offset="1" stopColor="#4F5BD5" />
        </linearGradient>
      </defs>
      <rect x="3" y="3" width="18" height="18" rx="5" fill="none" stroke="url(#ig)" strokeWidth="1.8" />
      <circle cx="12" cy="12" r="4" fill="none" stroke="url(#ig)" strokeWidth="1.8" />
      <circle cx="17.2" cy="6.8" r="1" fill="url(#ig)" />
    </svg>
  );
}

export function EmptyNote({ children }: { children: React.ReactNode }) {
  return <p className="rounded-2xl border border-dashed border-line bg-surface px-5 py-8 text-center text-muted">{children}</p>;
}
