"use client";

import { useMemo, useState, type FormEvent } from "react";
import { useRouter } from "next/navigation";
import { useFormStatus } from "react-dom";
import {
  authorizeSampleContact,
  deleteAllSampleListings,
  deleteSampleListings,
  generateNextSampleBatch,
  generateSampleListings,
} from "./actions";
import { idsForSimulatedDeletion, selectAllSimulated } from "@/lib/simulated-admin";
import { categoryLabel } from "@/lib/categories";
import { errorText, t, type Locale } from "@/lib/i18n";

export type GeneratedRow = {
  id: string;
  title: string;
  price: number | null;
  category: string;
  chatEnabled: boolean;
  hasMedia: boolean;
};

function leafName(
  item: { slug: string; nameAr?: string; nameEn?: string },
  locale: Locale,
) {
  if (locale === "ar" && item.nameAr) return item.nameAr;
  if (item.nameEn) return item.nameEn;
  return categoryLabel(item.slug, locale);
}

function SubmitButton({ label }: { label: string }) {
  const status = useFormStatus();
  return (
    <button className="btn btn-line" type="submit" disabled={status.pending}>
      {label}
    </button>
  );
}

export function GeneratedListingsManager({
  locale,
  category,
  query,
  poolReady,
  total,
  counts,
  rows,
  notice,
  error,
  migration,
}: {
  locale: Locale;
  category: string;
  query: string;
  poolReady: boolean;
  total: number;
  counts: { slug: string; count: number; nameAr?: string; nameEn?: string; target?: number }[];
  rows: GeneratedRow[];
  notice: string;
  error: string;
  migration: boolean;
}) {
  const copy = t(locale);
  const router = useRouter();
  const [selected, setSelected] = useState<string[]>([]);
  const [creatingAll, setCreatingAll] = useState(false);
  const [allProgress, setAllProgress] = useState("");
  const [allError, setAllError] = useState("");
  const choices = useMemo(() => rows.map((row) => ({ id: row.id, simulated: true })), [rows]);
  const allSelected = rows.length > 0 && rows.every((row) => selected.includes(row.id));
  const message = notice.startsWith("created:")
    ? notice
    : notice.startsWith("deleted:")
      ? notice
      : notice === "authorized"
        ? (locale === "ar" ? "اعتُمد رقمك المحفوظ." : "Your saved number is authorized.")
        : "";
  const errorMessage = error ? errorText(locale, error) : "";

  async function createAll() {
    if (creatingAll) return;
    setCreatingAll(true);
    setAllError("");
    let failures = 0;
    let finished = 0;
    const total = counts.filter((item) => item.count < (item.target ?? 600)).length;
    while (failures < 3) {
      try {
        const result = await generateNextSampleBatch();
        if ("error" in result && result.error) {
          failures += 1;
          if (failures >= 3) {
            setAllError(result.error);
            break;
          }
          continue;
        }
        failures = 0;
        if (result.done) {
          finished = total;
          setAllProgress(locale === "ar" ? `${finished} من ${total} قسم` : `${finished} of ${total} categories`);
          break;
        }
        if ((result.remainingCategories ?? 0) < (result.created ? total : total)) {
          finished = Math.max(0, total - (result.remainingCategories ?? total));
        }
        setAllProgress(locale === "ar" ? `${finished} من ${total} قسم` : `${finished} of ${total} categories`);
      } catch {
        failures += 1;
      }
    }
    setCreatingAll(false);
    router.refresh();
  }

  function toggleAll(checked: boolean) {
    setSelected(checked ? selectAllSimulated(choices) : []);
  }

  function onDeleteSelected(event: FormEvent<HTMLFormElement>) {
    const confirmed = window.confirm(
      locale === "ar"
        ? "حذف الإعلانات المنشأة المحددة؟ إعلانات الأعضاء تبقى."
        : "Delete the selected generated listings? Genuine advertisements stay.",
    );
    if (!confirmed) {
      event.preventDefault();
      return;
    }
    try {
      idsForSimulatedDeletion(choices, selected);
    } catch {
      event.preventDefault();
    }
  }

  return (
    <div className="space-y-5">
      <header className="space-y-2">
        <h1 className="text-2xl font-extrabold">{copy.generatedListings}</h1>
        <p className="text-sm leading-6 text-muted">
          {locale === "ar"
            ? "هذه السجلات نماذج توضيحية. ليست إعلانات عن سلع متوفرة للبيع، ولا تمثل تاجرًا. بلا صور وبلا محادثة داخل التطبيق. الحذف يزيل هذه السجلات فقط."
            : "These records are samples. They are not advertisements for items that are available for sale, and they do not represent a merchant. They have no photos and no in-app chat. Deletion removes only these records."}
        </p>
      </header>
      {migration ? <p role="alert">{errorText(locale, "migration_required")}</p> : null}
      {message ? <p className="text-sm font-semibold">{message}</p> : null}
      {errorMessage ? <p role="alert" className="text-sm text-[var(--danger)]">{errorMessage}</p> : null}
      <p>{poolReady
        ? (locale === "ar" ? "رقم التواصل المعتمد جاهز." : "An authorized contact number is ready.")
        : (locale === "ar" ? "احفظ رقمك الخليجي ثم اعتمده. لا يُختلق أي رقم." : "Save your own GCC number, then authorize it. No number is invented.")}</p>
      <div className="flex flex-wrap gap-2">
        {counts.map((item) => (
          <span key={item.slug} className="rounded-full bg-[var(--media)] px-3 py-1 text-sm font-semibold">
            {leafName(item, locale)} {item.count}/{item.target ?? 600}
          </span>
        ))}
      </div>
      <p className="text-sm font-semibold">{total}</p>
      <form className="grid gap-3 sm:grid-cols-[16rem_1fr_auto]" action="/account/generated-listings">
        <label className="space-y-1 text-sm font-semibold">
          <span>{locale === "ar" ? "القسم" : "Category"}</span>
          <select name="category" defaultValue={category} className="field">
            <option value="">{locale === "ar" ? "كل الإعلانات المنشأة" : "All generated listings"}</option>
            {counts.map((item) => (
              <option key={item.slug} value={item.slug}>{leafName(item, locale)}</option>
            ))}
          </select>
        </label>
        <label className="space-y-1 text-sm font-semibold">
          <span>{locale === "ar" ? "بحث" : "Search"}</span>
          <input name="q" defaultValue={query} className="field" />
        </label>
        <button className="btn btn-ink self-end" type="submit">{locale === "ar" ? "عرض" : "Show"}</button>
      </form>
      <div className="flex flex-wrap gap-2">
        <form action={authorizeSampleContact}>
          <input type="hidden" name="category" value={category} />
          <input type="hidden" name="q" value={query} />
          <SubmitButton label={locale === "ar" ? "اعتماد رقمي المحفوظ" : "Authorize my saved number"} />
        </form>
        <button
          className="btn btn-primary"
          type="button"
          disabled={creatingAll || counts.every((item) => item.count >= (item.target ?? 600))}
          onClick={createAll}
        >
          {locale === "ar" ? "إنشاء جميع الإعلانات" : "Create all listings"}
        </button>
        <form action={generateSampleListings}>
          <input type="hidden" name="category" value={category} />
          <input type="hidden" name="q" value={query} />
          <button className="btn btn-primary" type="submit" disabled={!category}>
            {locale === "ar" ? "إنشاء 600 نموذج" : "Generate 600 samples"}
          </button>
        </form>
        <form action={deleteAllSampleListings} onSubmit={(event) => {
          const confirmed = window.confirm(
            locale === "ar"
              ? "حذف كل الإعلانات المنشأة في هذا التصفية؟ إعلانات الأعضاء تبقى."
              : "Delete every generated listing in this filter? Genuine advertisements stay.",
          );
          if (!confirmed) event.preventDefault();
        }}>
          <input type="hidden" name="category" value={category} />
          <input type="hidden" name="q" value={query} />
          <SubmitButton label={locale === "ar" ? "حذف كل الإعلانات المنشأة" : "Delete all generated listings"} />
        </form>
      </div>
      {allProgress ? <p className="text-sm font-semibold">{allProgress}</p> : null}
      {allError ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, allError)}</p> : null}
      {rows.length === 0 ? (
        <p className="text-sm text-muted">{locale === "ar" ? "لا توجد إعلانات منشأة مطابقة." : "No generated listings match this filter."}</p>
      ) : (
        <form action={deleteSampleListings} onSubmit={onDeleteSelected} className="space-y-3">
          <input type="hidden" name="category" value={category} />
          <input type="hidden" name="q" value={query} />
          <label className="flex items-center gap-2 text-sm font-semibold">
            <input
              type="checkbox"
              checked={allSelected}
              onChange={(event) => toggleAll(event.target.checked)}
            />
            {locale === "ar" ? "تحديد الكل" : "Select all"}
          </label>
          <ul className="divide-y divide-line rounded-2xl border border-line">
            {rows.map((row) => (
              <li key={row.id} className="flex items-start gap-3 px-3 py-3">
                <input
                  type="checkbox"
                  name="id"
                  value={row.id}
                  checked={selected.includes(row.id)}
                  onChange={(event) => {
                    setSelected((current) => event.target.checked
                      ? [...current, row.id]
                      : current.filter((id) => id !== row.id));
                  }}
                />
                <span className="min-w-0">
                  <span className="block font-semibold">{row.title}</span>
                  <span className="block text-xs text-muted">
                    {categoryLabel(row.category, locale)} · {row.price ?? "-"} KWD
                    {row.hasMedia ? (locale === "ar" ? " · يحتوي وسائط" : " · Has media") : ""}
                    {row.chatEnabled ? (locale === "ar" ? " · المحادثة مفعلة" : " · Chat enabled") : ""}
                  </span>
                </span>
              </li>
            ))}
          </ul>
          <button className="btn btn-line" type="submit" disabled={selected.length === 0}>
            {locale === "ar" ? "حذف المحدد" : "Delete selected"}
          </button>
        </form>
      )}
    </div>
  );
}
