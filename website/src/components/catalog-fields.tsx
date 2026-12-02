"use client";

import { useState } from "react";
import { suggestedManufacturerOrigin } from "@/lib/brand-origin";
import {
  brandChoices,
  catalogFieldKeys,
  choiceLabel,
  modelChoices,
  type CatalogChoice,
} from "@/lib/market-catalog";
import type { Locale } from "@/lib/i18n";

const labels = {
  make: { en: "Make", ar: "الماركة" },
  manufacturer: { en: "Manufacturer", ar: "الشركة المصنعة" },
  brand: { en: "Brand", ar: "الماركة" },
  platform: { en: "Platform", ar: "المنصة" },
  model: { en: "Model", ar: "الطراز" },
  edition: { en: "Edition", ar: "الإصدار" },
} as const;

function fieldLabel(key: string, locale: "ar" | "en") {
  const known = labels[key as keyof typeof labels];
  if (known) return known[locale];
  return key;
}

export function CatalogFields({
  slug,
  locale,
  defaults,
  queryNames = false,
}: {
  slug: string;
  locale: Locale;
  defaults?: Record<string, string>;
  queryNames?: boolean;
}) {
  const spec = catalogFieldKeys(slug);
  const brandKey = spec.brand;
  const modelKey = spec.model;
  const [brand, setBrand] = useState(brandKey ? defaults?.[brandKey] ?? "" : "");
  const [model, setModel] = useState(modelKey ? defaults?.[modelKey] ?? "" : "");
  if (!brandKey && !modelKey) return null;
  const brands = brandKey ? brandChoices(slug, brand) : [];
  const models = modelKey ? modelChoices(slug, brand, model) : [];
  return (
    <>
      {brandKey ? (
        <ChoiceField
          name={queryNames ? "brand" : `attr_${brandKey}`}
          label={fieldLabel(brandKey, locale)}
          locale={locale}
          value={brand}
          choices={brands}
          onChange={(value) => {
            setBrand(value);
            const next = modelChoices(slug, value).some((choice) => choice.value === model);
            if (!next) setModel("");
          }}
        />
      ) : null}
      {!queryNames && brandKey === "make" && suggestedManufacturerOrigin(brand) ? (
        <input type="hidden" name="attr_manufacturer_origin" value={suggestedManufacturerOrigin(brand) ?? ""} />
      ) : null}
      {modelKey ? (
        <ChoiceField
          name={queryNames ? "model" : `attr_${modelKey}`}
          label={fieldLabel(modelKey, locale)}
          locale={locale}
          value={model}
          choices={models}
          onChange={setModel}
        />
      ) : null}
    </>
  );
}

function ChoiceField({
  name,
  label,
  locale,
  value,
  choices,
  onChange,
}: {
  name: string;
  label: string;
  locale: Locale;
  value: string;
  choices: CatalogChoice[];
  onChange: (value: string) => void;
}) {
  return (
    <label className="block space-y-1.5 text-sm font-semibold">
      <span>{label}</span>
      <select name={name} value={value} onChange={(event) => onChange(event.target.value)} className="field">
        <option value="">{locale === "ar" ? "اختياري" : "Optional"}</option>
        {choices.map((choice) => (
          <option key={choice.value} value={choice.value}>
            {choiceLabel(choice, locale)}
          </option>
        ))}
      </select>
    </label>
  );
}
