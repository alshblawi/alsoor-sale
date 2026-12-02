"use client";

import { useActionState, useState } from "react";
import { updateListing } from "@/app/actions";
import { errorText, t, type Locale } from "@/lib/i18n";
import { catalogCategory, nestedCategoryParent } from "@/lib/market-catalog";
import { CatalogFields } from "./catalog-fields";
import { FieldRequirement } from "./field-requirement";

export function EditListingForm({
  id,
  title,
  description,
  price,
  phone,
  categorySlug,
  attributes,
  locale,
}: {
  id: string;
  title: string;
  description: string;
  price: number | null;
  phone: string;
  categorySlug: string;
  attributes: Record<string, string>;
  locale: Locale;
}) {
  const copy = t(locale);
  const current = catalogCategory(categorySlug);
  const ownerSlug = nestedCategoryParent(categorySlug);
  const owner = ownerSlug ? catalogCategory(ownerSlug) : null;
  const categoryName = current
    ? `${owner ? `${locale === "ar" ? owner.ar : owner.en} · ` : ""}${locale === "ar" ? current.ar : current.en}`
    : categorySlug;
  const national = /^\+965\d{8}$/.test(phone) ? phone.slice(4) : phone;
  const [priceOnRequest, setPriceOnRequest] = useState(price == null);
  const [priceText, setPriceText] = useState(price == null ? "" : String(price));
  const [state, action, pending] = useActionState(
    async (_state: { error?: string } | null, formData: FormData) => (await updateListing(formData)) ?? null,
    null,
  );
  return (
    <form action={action} className="mx-auto max-w-2xl space-y-4">
      <h1 className="text-3xl font-extrabold">{copy.editListing}</h1>
      <input type="hidden" name="id" value={id} />
      <p className="text-sm font-semibold">
        <span className="text-muted">{locale === "ar" ? "القسم" : "Category"}: </span>
        {categoryName}
      </p>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span className="flex flex-wrap items-center gap-2"><span>{copy.titleLabel}</span><FieldRequirement required={false} locale={locale} /></span>
        <input name="title" maxLength={120} defaultValue={title} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span className="flex flex-wrap items-center gap-2"><span>{copy.description}</span><FieldRequirement required={false} locale={locale} /></span>
        <textarea name="description" maxLength={5000} rows={5} defaultValue={description} className="field" />
      </label>
      <div className="space-y-2">
        <label className="block space-y-1.5 text-sm font-semibold">
          <span className="flex flex-wrap items-center gap-2"><span>{copy.price}</span><FieldRequirement required={false} locale={locale} /></span>
          <input
            name="price"
            type="number"
            min="0"
            step="0.001"
            inputMode="decimal"
            className="field"
            value={priceOnRequest ? "" : priceText}
            disabled={priceOnRequest}
            onChange={(event) => {
              setPriceText(event.target.value);
              if (event.target.value.trim()) setPriceOnRequest(false);
            }}
          />
        </label>
        <label className="flex items-center gap-2 text-sm font-semibold">
          <input
            type="checkbox"
            checked={priceOnRequest}
            onChange={(event) => {
              setPriceOnRequest(event.target.checked);
              if (event.target.checked) setPriceText("");
            }}
          />
          <span>{copy.priceOnRequest}</span>
        </label>
        <input type="hidden" name="price_on_request" value={priceOnRequest || priceText.trim() === "" ? "1" : ""} />
      </div>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span className="flex flex-wrap items-center gap-2"><span>{copy.phone}</span><FieldRequirement required={false} locale={locale} /></span>
        <input name="phone" inputMode="tel" pattern="([0-9]{8}|\+[1-9][0-9]{7,14})" dir="ltr" defaultValue={national} autoComplete="tel" className="field" />
        <span className="text-xs font-normal text-muted">{copy.phoneHint}</span>
      </label>
      <CatalogFields slug={categorySlug} locale={locale} defaults={attributes} />
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary" type="submit">{pending ? copy.saving : copy.save}</button>
    </form>
  );
}
