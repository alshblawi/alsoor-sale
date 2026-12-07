import Link from "next/link";
import { CATEGORIES } from "@/lib/categories";
import type { Locale } from "@/lib/i18n";
import { CategoryIconFrame } from "./category-photo";

export function CategoryGrid({
  locale,
  items,
  compact = false,
  catalog = false,
  featured = false,
}: {
  locale: Locale;
  items?: { slug: string; en: string; ar: string; href?: string }[];
  compact?: boolean;
  catalog?: boolean;
  featured?: boolean;
}) {
  const list = items ?? CATEGORIES;
  const subcategory = items != null && !featured && !catalog;
  const layout = compact
    ? "-mx-1 flex gap-2.5 overflow-x-auto px-1 pb-1"
    : featured
      ? "grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-4 lg:gap-5"
      : subcategory
        ? "grid grid-cols-2 gap-2 min-[360px]:grid-cols-3 sm:gap-4 lg:grid-cols-4 lg:gap-5"
        : catalog
          ? "grid grid-cols-2 gap-x-2 gap-y-1.5 min-[360px]:grid-cols-3 sm:gap-x-4 sm:gap-y-2 lg:grid-cols-4 lg:gap-x-5"
          : "grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-4 lg:gap-5";
  return (
    <ul className={layout}>
      {list.map((category) => {
        const label = locale === "ar" ? category.ar : category.en;
        const href = "href" in category && category.href ? category.href : `/categories/${category.slug}`;
        return (
          <li key={category.slug} className={compact ? "w-[92px] shrink-0 sm:w-[104px]" : "min-w-0"}>
            <Link href={href} className="group flex h-full flex-col gap-1.5">
              <CategoryIconFrame slug={category.slug} en={category.en} ar={category.ar} alt="" className="aspect-square rounded-[20px]" />
              <span className={`line-clamp-2 text-center font-semibold leading-4 ${featured ? "text-[13px]" : catalog || subcategory ? "text-[11px] sm:text-[13px]" : "text-[13px]"}`}>{label}</span>
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
