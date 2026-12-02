"use client";

import { useActionState, useState } from "react";
import { useFormStatus } from "react-dom";
import { saveExternalStore, type StoreSaveState } from "@/app/stores/actions";

function storeError(locale: "ar" | "en", error: string) {
  if (error === "invalid_store_website") {
    return locale === "en" ? "Enter a public HTTPS website address." : "أدخل عنوان موقع عام يبدأ بـ https.";
  }
  if (error === "store_logo") {
    return locale === "en"
      ? "Choose a JPEG, PNG, or WebP logo under 8 MB."
      : "اختر شعاراً بصيغة JPEG أو PNG أو WebP وأقل من 8 ميغابايت.";
  }
  if (error === "store_name") {
    return locale === "en" ? "Enter a store name between 2 and 80 characters." : "أدخل اسم متجر من حرفين إلى 80 حرفاً.";
  }
  if (error === "admin_required") {
    return locale === "en" ? "Only an administrator can save a store." : "حفظ المتجر متاح للمشرف فقط.";
  }
  return error;
}

export function ExternalStoreForm({
  locale,
  store,
}: {
  locale: "ar" | "en";
  store?: {
    id: string;
    name: string;
    status: string;
    external_website_url?: string | null;
    logo_path?: string | null;
    display_order?: number | null;
  };
}) {
  const [draftId] = useState(() => store?.id ?? crypto.randomUUID());
  const [preview, setPreview] = useState<string | null>(null);
  const [state, action] = useActionState<StoreSaveState, FormData>(saveExternalStore, null);
  const copy = locale === "en"
    ? {
        name: "Store name",
        logo: "Store logo",
        website: "Website URL",
        status: "Status",
        published: "Published",
        hidden: "Hidden",
        save: "Save",
      }
    : {
        name: "اسم المتجر",
        logo: "شعار المتجر",
        website: "رابط الموقع",
        status: "الحالة",
        published: "منشور",
        hidden: "مخفي",
        save: "حفظ",
      };
  const logoPath = state?.logoPath || store?.logo_path || "";
  return (
    <form action={action} className="panel space-y-3 p-4">
      <input type="hidden" name="id" value={draftId} />
      <input type="hidden" name="mode" value={store ? "edit" : "create"} />
      {logoPath ? <input type="hidden" name="logo_path" value={logoPath} /> : null}
      {state?.error ? <p className="text-sm text-[var(--danger)]">{storeError(locale, state.error)}</p> : null}
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.name}</span>
        <input name="name" required minLength={2} maxLength={80} defaultValue={store?.name ?? ""} className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.logo}</span>
        {preview || logoSrc(logoPath) ? (
          // The preview is the file the administrator just chose, or the saved logo.
          // eslint-disable-next-line @next/next/no-img-element
          <img
            src={preview || logoSrc(logoPath) || ""}
            alt=""
            className="h-16 w-16 rounded-xl bg-[var(--icon-plate)] object-contain p-1"
          />
        ) : null}
        <input
          name="logo"
          type="file"
          accept="image/jpeg,image/png,image/webp"
          className="block w-full text-sm"
          required={!logoPath}
          onChange={(event) => {
            const file = event.target.files?.[0];
            setPreview(file ? URL.createObjectURL(file) : null);
          }}
        />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.website}</span>
        <input
          name="website"
          type="url"
          required
          dir="ltr"
          defaultValue={store?.external_website_url ?? ""}
          placeholder="https://"
          className="field"
        />
      </label>
      <fieldset className="space-y-1.5">
        <legend className="text-sm font-semibold">{copy.status}</legend>
        <div className="grid grid-cols-2 gap-2">
          <label>
            <input
              className="peer sr-only"
              type="radio"
              name="published"
              value="published"
              defaultChecked={!store || store.status === "active"}
            />
            <span className="block rounded-full border border-line px-3 py-2 text-center text-sm font-bold text-muted peer-checked:border-transparent peer-checked:bg-[#22C55E] peer-checked:text-white">
              {copy.published}
            </span>
          </label>
          <label>
            <input
              className="peer sr-only"
              type="radio"
              name="published"
              value="hidden"
              defaultChecked={Boolean(store) && store?.status !== "active"}
            />
            <span className="block rounded-full border border-line px-3 py-2 text-center text-sm font-bold text-muted peer-checked:border-transparent peer-checked:bg-[#22C55E] peer-checked:text-white">
              {copy.hidden}
            </span>
          </label>
        </div>
      </fieldset>
      <p className="text-sm text-[#3a3a3c]">
        {locale === "en"
          ? "A new store is added at the end. Change its position from Store Order."
          : "يُضاف المتجر الجديد في نهاية القائمة. غيّر موضعه من ترتيب المتاجر."}
      </p>
      <SaveButton label={copy.save} />
    </form>
  );
}

function logoSrc(path: string) {
  const base = (process.env.NEXT_PUBLIC_SUPABASE_URL ?? "").replace(/\/$/, "");
  const trimmed = path.trim();
  if (!base || !trimmed || trimmed.includes("..")) return null;
  const encoded = trimmed.split("/").filter(Boolean).map((part) => encodeURIComponent(part)).join("/");
  return `${base}/storage/v1/object/public/store-images/${encoded}`;
}

function SaveButton({ label }: { label: string }) {
  const status = useFormStatus();
  return (
    <button className="btn btn-primary" type="submit" disabled={status.pending}>
      {label}
    </button>
  );
}
