import { categoryIconSrc } from "@/lib/category-icon";
import type { Locale } from "@/lib/i18n";

export function SubcategoryChips({
  locale,
  items,
  active,
  base,
}: {
  locale: Locale;
  items: { slug: string; en: string; ar: string; href?: string }[];
  active?: string;
  base: string;
}) {
  if (items.length === 0) return null;
  const label = (item: { en: string; ar: string }) => (locale === "ar" ? item.ar : item.en);
  const chip = (selected: boolean) =>
    `inline-flex h-10 shrink-0 items-center gap-1.5 rounded-2xl border px-3 text-sm font-bold ${
      selected
        ? "border-[#22C55E] bg-[#22C55E] text-white"
        : "border-[#e6e6e6] bg-white text-black dark:border-[#3a3a3f] dark:bg-[#18181b] dark:text-white"
    }`;
  return (
    <nav aria-label={locale === "ar" ? "الأقسام" : "Subcategories"} className="-mx-1 flex gap-2 overflow-x-auto px-1 pb-1">
      <a href={base} className={chip(!active)}>{locale === "ar" ? "الكل" : "All"}</a>
      {items.map((item) => (
        <a key={item.slug} href={item.href ?? `${base}?sub=${item.slug}`} className={chip(active === item.slug)}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={categoryIconSrc(item)} alt="" className="h-[22px] w-[22px] rounded-md object-contain" />
          {label(item)}
        </a>
      ))}
    </nav>
  );
}
