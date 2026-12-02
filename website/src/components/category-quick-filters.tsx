"use client";

import { useRouter } from "next/navigation";
import {
  listingQuickChoices,
  listingQuickFilterKeys,
  listingQuickFiltersShowCondition,
  listingQuickFiltersShowPrice,
  listingQuickPriceMinimums,
} from "@/lib/listing-quick-filters";
import { QuickSelect } from "./vehicle-quick-filters";

const labels: Record<string, { en: string; ar: string }> = {
  listing_purpose: { en: "Purpose", ar: "الغرض" },
  property_type: { en: "Property type", ar: "نوع العقار" },
  bedrooms: { en: "Bedrooms", ar: "غرف النوم" },
  bathrooms: { en: "Bathrooms", ar: "دورات المياه" },
  area_sqm: { en: "Area", ar: "المساحة" },
  furnished: { en: "Furnished", ar: "مفروش" },
  manufacturer: { en: "Brand", ar: "الماركة" },
  brand: { en: "Brand", ar: "الماركة" },
  make: { en: "Brand", ar: "الماركة" },
  platform: { en: "Brand", ar: "الماركة" },
  model: { en: "Model", ar: "الموديل" },
  edition: { en: "Model", ar: "الموديل" },
  storage: { en: "Storage", ar: "سعة التخزين" },
  size: { en: "Size", ar: "المقاس" },
  job_classification: { en: "Job type", ar: "تصنيف الوظيفة" },
  employment_type: { en: "Job type", ar: "نوع الدوام" },
  work_mode: { en: "Work mode", ar: "طريقة العمل" },
};

function queryName(key: string) {
  if (key === "manufacturer" || key === "brand" || key === "make" || key === "platform") return "brand";
  if (key === "model" || key === "edition") return "model";
  return key;
}

export function CategoryQuickFilters({
  locale,
  action,
  slug,
  values,
  preserved,
}: {
  locale: "ar" | "en";
  action: string;
  slug: string;
  values: Record<string, string>;
  preserved: Record<string, string>;
}) {
  const router = useRouter();
  const arabic = locale === "ar";
  const keys = listingQuickFilterKeys(slug);
  const showCondition = listingQuickFiltersShowCondition(slug);
  const showPrice = listingQuickFiltersShowPrice(slug);
  const showSalary = slug === "jobs-vacancies" || slug === "jobs-seekers";
  if (keys.length === 0 && !showCondition && !showPrice && !showSalary) return null;
  const go = (name: string, next: string) => {
    const params = new URLSearchParams();
    for (const [key, value] of Object.entries({ ...preserved, ...values })) {
      if (value) params.set(key, value);
    }
    if (next) params.set(name, next);
    else params.delete(name);
    if (name === "brand") {
      const model = params.get("model");
      if (model) {
        const allowed = new Set(listingQuickChoices(slug, "model", next).map((choice) => choice.value));
        if (allowed.size > 0 && !allowed.has(model)) params.delete("model");
      }
    }
    const query = params.toString();
    router.push(query ? `${action}?${query}` : action);
  };
  const active = Boolean(
    keys.some((key) => values[queryName(key)]) ||
      (showCondition && values.condition) ||
      (showPrice && values.min) ||
      (showSalary && values.salary),
  );
  return (
    <div className="flex gap-1.5 overflow-x-auto pb-1" data-testid="category-quick-filters">
      {keys.map((key) => {
        const name = queryName(key);
        const label = labels[key] ?? { en: key, ar: key };
        const options = listingQuickChoices(slug, key, values.brand);
        return (
          <QuickSelect
            key={key}
            name={name}
            label={arabic ? label.ar : label.en}
            value={values[name] ?? ""}
            options={options.map((choice) => ({ value: choice.value, label: arabic ? choice.ar : choice.en }))}
            onChange={(value) => go(name, value)}
          />
        );
      })}
      {showCondition ? (
        <QuickSelect
          name="condition"
          label={arabic ? "الحالة" : "Condition"}
          value={values.condition ?? ""}
          options={[
            { value: "new", label: arabic ? "جديد" : "New" },
            { value: "used", label: arabic ? "مستعمل" : "Used" },
            { value: "scrap", label: arabic ? "سكراب" : "Scrap" },
          ]}
          onChange={(value) => go("condition", value)}
        />
      ) : null}
      {showSalary ? (
        <QuickSelect
          name="salary"
          label={arabic ? "الراتب" : "Salary"}
          value={values.salary ?? ""}
          options={[100, 200, 300, 500, 800, 1000].map((amount) => ({ value: String(amount), label: `${amount}+` }))}
          onChange={(value) => go("salary", value)}
        />
      ) : null}
      {showPrice ? (
        <QuickSelect
          name="min"
          label={arabic ? "السعر" : "Price"}
          value={values.min ?? ""}
          options={listingQuickPriceMinimums(slug).map((amount) => ({ value: String(amount), label: `${amount}+` }))}
          onChange={(value) => go("min", value)}
        />
      ) : null}
      {active ? (
        <button
          type="button"
          className="shrink-0 rounded-full border border-line px-3 py-1.5 text-sm font-bold"
          onClick={() => {
            const params = new URLSearchParams();
            for (const [key, value] of Object.entries(preserved)) if (value) params.set(key, value);
            const query = params.toString();
            router.push(query ? `${action}?${query}` : action);
          }}
        >
          {arabic ? "مسح التصفية" : "Clear filters"}
        </button>
      ) : null}
    </div>
  );
}
