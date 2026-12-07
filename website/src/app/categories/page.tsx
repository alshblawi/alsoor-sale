import type { Metadata } from "next";
import { CategoryGrid } from "@/components/category-grid";
import { AdBanner } from "@/components/site-chrome";
import { loadHomeBanners } from "@/lib/banners";
import { t } from "@/lib/i18n";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "أقسام السور",
  description: "أقسام إعلانات السور ALSOOR: سيارات، عقارات، إلكترونيات، خدمات، وظائف، والمزيد.",
  path: "/categories",
});

export default async function CategoriesPage() {
  const { locale, country } = await requestPreferences();
  const copy = t(locale);
  const banners = await loadHomeBanners(country, locale);
  return (
    <section className="flex flex-col gap-2">
      <h1 className="sr-only">{copy.categories}</h1>
      <AdBanner locale={locale} banners={banners} />
      <CategoryGrid locale={locale} catalog />
    </section>
  );
}
