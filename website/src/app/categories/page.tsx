import type { Metadata } from "next";
import { CategoryGrid } from "@/components/category-grid";
import { t } from "@/lib/i18n";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "أقسام السور",
  description: "أقسام إعلانات السور ALSOOR: سيارات، عقارات، إلكترونيات، خدمات، وظائف، والمزيد.",
  path: "/categories",
});

export default async function CategoriesPage() {
  const { locale } = await requestPreferences();
  const copy = t(locale);
  return (
    <section className="space-y-6">
      <header className="space-y-2">
        <h1 className="text-3xl font-extrabold">{copy.categories}</h1>
        <p className="max-w-2xl text-muted">
          {locale === "ar"
            ? "خمسة عشر قسمًا. المتاجر الرقمية تفتح واجهات المتاجر، وبقية الأقسام تعرض الإعلانات المنشورة."
            : "Fifteen categories. Digital Stores opens storefronts. The other categories open published ads."}
        </p>
      </header>
      <CategoryGrid locale={locale} catalog />
    </section>
  );
}
