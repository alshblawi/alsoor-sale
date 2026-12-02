"use client";

import { useMemo, useRef, useState, type FormEvent } from "react";
import { useActionState } from "react";
import { flushSync } from "react-dom";
import { createListing } from "@/app/actions";
import { CATEGORIES } from "@/lib/categories";
import { caretAfterDigits, digitsOnly, formatGroupedInteger } from "@/lib/digits";
import { errorText, t, type Locale } from "@/lib/i18n";
import { listingMatchesBusiness } from "@/lib/car-business-match";
import { catalogFieldKeys, subcategoriesOf } from "@/lib/market-catalog";
import { CatalogFields } from "./catalog-fields";
import { PinOffer } from "./pin-offer";
import { FieldRequirement, fieldMessage } from "./field-requirement";

type City = { id: string; country_id: string; name_ar: string; name_en: string };
type Attribute = { key: string; label_ar: string; label_en: string; category_slug: string; is_required: boolean };

const hiddenVehicleFields = new Set([
  "model",
  "fuel_type",
  "payment_method",
  "origin",
  "manufacturer_origin",
]);

export function ListingForm({
  countryId,
  cities,
  attributes,
  locale,
  businessKind = null,
}: {
  countryId: string;
  cities: City[];
  attributes: Attribute[];
  locale: Locale;
  businessKind?: string | null;
}) {
  const copy = t(locale);
  const [parent, setParent] = useState(CATEGORIES[0]?.slug ?? "");
  const [child, setChild] = useState("");
  const [priceOnRequest, setPriceOnRequest] = useState(false);
  const [priceText, setPriceText] = useState("");
  const [nested, setNested] = useState("");
  const [part, setPart] = useState("");
  const children = subcategoriesOf(parent);
  const nestedOptions = child ? subcategoriesOf(child) : [];
  const partOptions = nested ? subcategoriesOf(nested) : [];
  const category = part || nested || child || parent;
  const photosOptional = businessKind != null && listingMatchesBusiness(category, businessKind);
  const formRef = useRef<HTMLFormElement>(null);
  const decisionRef = useRef<HTMLInputElement>(null);
  const decided = useRef(false);
  const [offerOpen, setOfferOpen] = useState(false);
  const [attempted, setAttempted] = useState(false);
  const [photoCount, setPhotoCount] = useState(0);
  const [state, action, pending] = useActionState(
    async (_state: { error?: string } | null, formData: FormData) => (await createListing(formData)) ?? null,
    null,
  );
  const visibleCities = useMemo(
    () => cities.filter((city) => city.country_id === countryId),
    [cities, countryId],
  );
  const handled = new Set(Object.values(catalogFieldKeys(category)));
  const fields = attributes.filter(
    (attribute) => attribute.category_slug === category && !hiddenVehicleFields.has(attribute.key) && !handled.has(attribute.key),
  );
  function submitListing(event: FormEvent<HTMLFormElement>) {
    if (decided.current) {
      decided.current = false;
      return;
    }
    event.preventDefault();
    const form = event.currentTarget;
    form.dataset.attempted = "true";
    flushSync(() => setAttempted(true));
    if (!form.reportValidity()) {
      form.querySelector<HTMLElement>(":invalid")?.scrollIntoView({ behavior: "smooth", block: "center" });
      return;
    }
    setOfferOpen(true);
  }
  function choosePin(decision: "free" | "hold") {
    if (decisionRef.current) decisionRef.current.value = decision;
    decided.current = true;
    setOfferOpen(false);
    formRef.current?.requestSubmit();
  }
  return (
    <form ref={formRef} action={action} onSubmit={submitListing} data-attempted={attempted ? "true" : undefined} className="mx-auto max-w-2xl space-y-4">
      <input ref={decisionRef} type="hidden" name="pin_decision" defaultValue="free" />
      <h1 className="text-3xl font-extrabold">{copy.add}</h1>
      <label className="block space-y-1.5 text-sm font-semibold">
        <FieldName label={copy.categories} required locale={locale} missing={attempted && !parent} />
        <select required value={parent} onChange={(event) => { setParent(event.target.value); setChild(""); setNested(""); setPart(""); }} className="field" {...fieldMessage(copy.errors.category_required)}>
          {CATEGORIES.map((item) => (
            <option key={item.slug} value={item.slug}>{locale === "ar" ? item.ar : item.en}</option>
          ))}
        </select>
      </label>
      {children.length ? (
        <label className="block space-y-1.5 text-sm font-semibold">
          <FieldName label={locale === "ar" ? "القسم الفرعي" : "Subcategory"} required locale={locale} missing={attempted && !child} />
          <select required value={child} onChange={(event) => { setChild(event.target.value); setNested(""); setPart(""); }} className="field" {...fieldMessage(copy.errors.subcategory_required)}>
            <option value="">{locale === "ar" ? "اختر القسم الفرعي" : "Choose a subcategory"}</option>
            {children.map((item) => (
              <option key={item.slug} value={item.slug}>{locale === "ar" ? item.ar : item.en}</option>
            ))}
          </select>
        </label>
      ) : null}
      {nestedOptions.length ? (
        <label className="block space-y-1.5 text-sm font-semibold">
          <FieldName
            label={parent === "real-estate" ? (locale === "ar" ? "نوع العقار" : "Property type") : (locale === "ar" ? "داخل القسم" : "Inside this category")}
            required={parent === "real-estate"}
            locale={locale}
            missing={attempted && parent === "real-estate" && !nested}
          />
          <select
            required={parent === "real-estate"}
            value={nested}
            onChange={(event) => { setNested(event.target.value); setPart(""); }}
            className="field"
            {...(parent === "real-estate" ? fieldMessage(copy.errors.subcategory_required) : {})}
          >
            <option value="">{parent === "real-estate" ? (locale === "ar" ? "اختر نوع العقار" : "Choose a property type") : (locale === "ar" ? "هذا القسم" : "This category")}</option>
            {nestedOptions.map((item) => (
              <option key={item.slug} value={item.slug}>{locale === "ar" ? item.ar : item.en}</option>
            ))}
          </select>
        </label>
      ) : null}
      {partOptions.length ? (
        <label className="block space-y-1.5 text-sm font-semibold">
          <span>{locale === "ar" ? "القطعة" : "Part"}</span>
          <select value={part} onChange={(event) => setPart(event.target.value)} className="field">
            <option value="">{locale === "ar" ? "كل القطع" : "All parts"}</option>
            {partOptions.map((item) => (
              <option key={item.slug} value={item.slug}>{locale === "ar" ? item.ar : item.en}</option>
            ))}
          </select>
        </label>
      ) : null}
      <input type="hidden" name="category" value={category} />
      <label className="block space-y-1.5 text-sm font-semibold">
        <FieldName label={copy.titleLabel} required={false} locale={locale} />
        <input name="title" maxLength={120} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <FieldName label={copy.description} required={false} locale={locale} />
        <textarea name="description" maxLength={5000} rows={5} className="field" />
      </label>
      <div className="space-y-2">
        <label className="block space-y-1.5 text-sm font-semibold">
          <FieldName label={copy.price} required={false} locale={locale} />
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
        <FieldName label={locale === "ar" ? "المدينة" : "City"} required={false} locale={locale} />
        <select name="city_id" className="field">
          <option value="">{locale === "ar" ? "بدون مدينة" : "No city"}</option>
          {visibleCities.map((city) => (
            <option key={city.id} value={city.id}>{locale === "ar" ? city.name_ar : city.name_en}</option>
          ))}
        </select>
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <FieldName label={copy.phone} required={false} locale={locale} />
        <input name="phone" inputMode="numeric" pattern="[0-9]{8}" maxLength={8} placeholder="xxxxxxxx" dir="ltr" autoComplete="tel" className="field" />
        <span className="text-xs font-normal text-muted">{copy.phoneHint}</span>
      </label>
      <CatalogFields key={category} slug={category} locale={locale} />
      {fields.map((attribute) => {
        const label = locale === "ar" ? attribute.label_ar : attribute.label_en;
        return (
          <label key={attribute.key} className="block space-y-1.5 text-sm font-semibold">
            <FieldName label={label} required={false} locale={locale} />
            {attribute.key === "mileage_km" ? (
              <MileageInput required={false} message={copy.needField} />
            ) : (
              <input name={`attr_${attribute.key}`} className="field" />
            )}
          </label>
        );
      })}
      <div className="space-y-1.5 text-sm">
        <FieldName label={copy.photos} required={!photosOptional} locale={locale} missing={attempted && !photosOptional && photoCount === 0} />
        {attempted && !photosOptional && photoCount === 0 ? (
          <p role="alert" className="text-sm font-semibold text-[var(--danger)]">{copy.errors.image_required}</p>
        ) : null}
        <label className="block rounded-2xl border border-dashed border-line bg-surface p-4 font-normal">
          <span className="block text-muted">{copy.photosHint}</span>
          <FilePicker
            name="images"
            accept="image/jpeg,image/png,image/webp,image/heic,.heic"
            multiple
            required={!photosOptional}
            limit={5}
            limitMessage={copy.errors.too_many_photos}
            choose={copy.chooseFiles}
            empty={copy.noFiles}
            message={copy.errors.image_required}
            onCount={setPhotoCount}
          />
        </label>
      </div>
      <label className="block rounded-2xl border border-dashed border-line bg-surface p-4 text-sm">
        <FieldName label={copy.video} required={false} locale={locale} />
        <span className="mt-1 block font-normal text-muted">{copy.videoHint}</span>
        <FilePicker
          name="video"
          accept="video/mp4,video/quicktime"
          maxVideoSeconds={30}
          limitMessage={copy.errors.video_too_long}
          choose={copy.chooseFiles}
          empty={copy.noFiles}
        />
      </label>
      {state?.error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, state.error)}</p> : null}
      <button disabled={pending} className="btn btn-primary" type="submit" aria-busy={pending}>
        {pending ? copy.publishing : copy.add}
      </button>
      {offerOpen ? (
        <PinOffer
          locale={locale}
          onClose={() => setOfferOpen(false)}
          onSkip={() => choosePin("free")}
        />
      ) : null}
    </form>
  );
}

function FieldName({
  label,
  required,
  locale,
  missing = false,
}: {
  label: string;
  required: boolean;
  locale: Locale;
  missing?: boolean;
}) {
  const copy = t(locale);
  return (
    <span className="inline-flex flex-wrap items-center gap-2">
      <span>{label}</span>
      {required && missing ? <span className="text-[11px] font-bold text-[var(--danger)]">{copy.requiredMark}</span> : null}
      {required ? null : <FieldRequirement required={false} locale={locale} />}
    </span>
  );
}

function assignFiles(input: HTMLInputElement, files: File[]) {
  const transfer = new DataTransfer();
  for (const file of files) transfer.items.add(file);
  input.files = transfer.files;
}

function measureVideo(file: File) {
  return new Promise<number>((resolve, reject) => {
    const url = URL.createObjectURL(file);
    const video = document.createElement("video");
    video.preload = "metadata";
    video.onloadedmetadata = () => {
      const duration = video.duration;
      URL.revokeObjectURL(url);
      resolve(duration);
    };
    video.onerror = () => {
      URL.revokeObjectURL(url);
      reject(new Error("video_too_long"));
    };
    video.src = url;
  });
}

function FilePicker({
  name,
  accept,
  multiple = false,
  required = false,
  limit,
  maxVideoSeconds,
  limitMessage,
  choose,
  empty,
  message,
  onCount,
}: {
  name: string;
  accept: string;
  multiple?: boolean;
  required?: boolean;
  limit?: number;
  maxVideoSeconds?: number;
  limitMessage?: string;
  choose: string;
  empty: string;
  message?: string;
  onCount?: (count: number) => void;
}) {
  const [names, setNames] = useState<string[]>([]);
  const [limitError, setLimitError] = useState<string | null>(null);
  const keptVideo = useRef<File | null>(null);
  return (
    <div className="file-picker mt-3">
      <input
        name={name}
        type="file"
        accept={accept}
        multiple={multiple}
        required={required}
        className="file-picker-input"
        {...(message ? fieldMessage(message) : {})}
        onChange={(event) => {
          const input = event.currentTarget;
          input.setCustomValidity("");
          const selected = Array.from(input.files ?? []);
          if (multiple && limit != null && selected.length > limit) {
            const kept = selected.slice(0, limit);
            assignFiles(input, kept);
            setNames(kept.map((file) => file.name));
            onCount?.(kept.length);
            setLimitError(limitMessage ?? null);
            return;
          }
          if (maxVideoSeconds != null) {
            const file = selected[0];
            if (!file) {
              keptVideo.current = null;
              setNames([]);
              setLimitError(null);
              onCount?.(0);
              return;
            }
            measureVideo(file).then(
              (duration) => {
                if (!Number.isFinite(duration) || duration <= 0 || duration > maxVideoSeconds) {
                  const previous = keptVideo.current;
                  assignFiles(input, previous ? [previous] : []);
                  setNames(previous ? [previous.name] : []);
                  setLimitError(limitMessage ?? null);
                  onCount?.(previous ? 1 : 0);
                  return;
                }
                keptVideo.current = file;
                setNames([file.name]);
                setLimitError(null);
                onCount?.(1);
              },
              () => {
                const previous = keptVideo.current;
                assignFiles(input, previous ? [previous] : []);
                setNames(previous ? [previous.name] : []);
                setLimitError(limitMessage ?? null);
                onCount?.(previous ? 1 : 0);
              },
            );
            return;
          }
          setLimitError(null);
          setNames(selected.map((file) => file.name));
          onCount?.(selected.length);
        }}
      />
      <span className="file-picker-button">{choose}</span>
      <span className="file-picker-status">{names.length > 0 ? names.join("، ") : empty}</span>
      {limitError ? <span role="alert" className="mt-2 block text-sm font-normal text-[var(--danger)]">{limitError}</span> : null}
    </div>
  );
}

function MileageInput({ required, message }: { required: boolean; message: string }) {
  const [value, setValue] = useState("");
  return (
    <input
      name="attr_mileage_km"
      inputMode="numeric"
      dir="ltr"
      required={required}
      className="field"
      value={value}
      {...(required ? fieldMessage(message) : {})}
      onChange={(event) => {
        const input = event.target;
        input.setCustomValidity("");
        const raw = input.value;
        const cursor = input.selectionStart ?? raw.length;
        const before = digitsOnly(raw.slice(0, cursor)).length;
        const next = formatGroupedInteger(raw);
        const caret = caretAfterDigits(next, Math.min(before, 7));
        flushSync(() => setValue(next));
        input.setSelectionRange(caret, caret);
      }}
    />
  );
}
