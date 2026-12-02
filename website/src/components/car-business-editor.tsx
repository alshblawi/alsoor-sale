"use client";

import Link from "next/link";
import { startTransition, useActionState, useEffect, useState } from "react";
import { useFormStatus } from "react-dom";
import { saveOwnedCarBusiness } from "@/app/actions";
import { carBusinessEditDirty, carBusinessErrorText } from "@/lib/car-business-ownership";

type EditorBusiness = {
  id: string;
  name: string;
  description: string;
  phone: string;
  location: string;
  logoUrl: string | null;
};

export function CarBusinessEditor({
  business,
  arabic,
  detailsLabel,
  saved,
  addCarHref,
}: {
  business: EditorBusiness;
  arabic: boolean;
  detailsLabel: string;
  saved: boolean;
  addCarHref: string;
}) {
  const [name, setName] = useState(business.name);
  const [phone, setPhone] = useState(business.phone);
  const [location, setLocation] = useState(business.location);
  const [description, setDescription] = useState(business.description);
  const [removeLogo, setRemoveLogo] = useState(false);
  const [replaceLogo, setReplaceLogo] = useState(false);
  const [preview, setPreview] = useState<string | null>(null);
  const [clientError, setClientError] = useState("");
  const [result, submit, pending] = useActionState(saveOwnedCarBusiness, null);
  const loaded = {
    name: business.name,
    description: business.description,
    phone: business.phone,
    location: business.location,
  };
  const dirty = carBusinessEditDirty(loaded, {
    ...loaded,
    name,
    phone,
    location,
    description,
    removeLogo,
    replaceLogo,
  });
  useEffect(() => {
    const warn = (event: BeforeUnloadEvent) => {
      if (!dirty) return;
      event.preventDefault();
    };
    window.addEventListener("beforeunload", warn);
    return () => window.removeEventListener("beforeunload", warn);
  }, [dirty]);
  useEffect(() => () => {
    if (preview) URL.revokeObjectURL(preview);
  }, [preview]);
  const leaveWarning = arabic
    ? "مغادرة الصفحة بدون حفظ هذه التغييرات؟"
    : "Leave without saving these changes?";
  const shownLogo = removeLogo ? null : preview ?? business.logoUrl;
  const error = clientError || result?.error || "";
  return (
    <form
      action={(formData) => {
        void prepareLogo(formData).then((ready) => {
          if (!ready) {
            setClientError("logo_type");
            return;
          }
          setClientError("");
          startTransition(() => {
            submit(ready);
          });
        });
      }}
      className="panel space-y-4 p-6"
    >
      <input type="hidden" name="id" value={business.id} />
      <input type="hidden" name="baseline_name" value={business.name} />
      <input type="hidden" name="baseline_description" value={business.description} />
      <input type="hidden" name="baseline_phone" value={business.phone} />
      <input type="hidden" name="baseline_location" value={business.location} />
      {removeLogo ? <input type="hidden" name="remove_logo" value="1" /> : null}
      <div className="flex flex-col items-center gap-3 text-center">
        <label className="relative inline-flex cursor-pointer">
          <span className="sr-only">{arabic ? "شعار النشاط" : "Business logo"}</span>
          <input
            name="logo"
            type="file"
            accept="image/*"
            className="sr-only"
            onChange={(event) => {
              const file = event.target.files?.[0];
              setReplaceLogo(Boolean(file));
              setRemoveLogo(false);
              setClientError("");
              setPreview((current) => {
                if (current) URL.revokeObjectURL(current);
                return file ? URL.createObjectURL(file) : null;
              });
            }}
          />
          {shownLogo ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={shownLogo} alt="" className="h-24 w-24 object-contain" />
          ) : (
            <span className="flex h-24 w-24 items-center justify-center rounded-2xl border border-line text-sm text-muted">
              {arabic ? "الشعار" : "Logo"}
            </span>
          )}
          <span className="absolute bottom-0 end-0 flex h-7 w-7 items-center justify-center rounded-full bg-[var(--accent)] text-white" aria-hidden>
            <svg viewBox="0 0 24 24" className="h-4 w-4" fill="none" stroke="currentColor" strokeWidth="2">
              <path d="M4 8h3l2-2h6l2 2h3v11H4z" />
              <circle cx="12" cy="13" r="3" />
            </svg>
          </span>
        </label>
        <p className="text-xl font-extrabold">{business.name || (arabic ? "اسم النشاط" : "Business name")}</p>
      </div>
      <h2 className="text-lg font-extrabold">{detailsLabel}</h2>
      {saved && !dirty ? (
        <p className="text-sm font-semibold text-[var(--ok)]">
          {arabic ? "تم حفظ بيانات النشاط." : "Business details saved."}
        </p>
      ) : null}
      {error ? (
        <p role="alert" className="text-sm font-semibold text-[var(--danger)]">
          {carBusinessErrorText(error, arabic ? "ar" : "en")}
        </p>
      ) : null}
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "اسم النشاط *" : "Business name *"}</span>
        <input
          name="name"
          required
          minLength={2}
          maxLength={80}
          value={name}
          onChange={(event) => setName(event.target.value)}
          className="field"
        />
      </label>
      {shownLogo || business.logoUrl ? (
        <button
          type="button"
          className="btn btn-line"
          onClick={() => {
            if (!window.confirm(arabic ? "حذف الشعار من هذا النشاط؟" : "Remove the logo from this business?")) return;
            setRemoveLogo(Boolean(business.logoUrl));
            setReplaceLogo(false);
            setPreview((current) => {
              if (current) URL.revokeObjectURL(current);
              return null;
            });
          }}
        >
          {arabic ? "حذف الشعار" : "Remove logo"}
        </button>
      ) : null}
      {removeLogo ? (
        <p className="text-sm text-muted">{arabic ? "سيُحذف الشعار عند الحفظ." : "The logo will be removed when you save."}</p>
      ) : null}
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "رقم الهاتف (اختياري)" : "Phone (optional)"}</span>
        <input
          name="phone"
          value={phone}
          onChange={(event) => setPhone(event.target.value)}
          dir="ltr"
          inputMode="tel"
          placeholder="12345678"
          className="field"
        />
      </label>
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "الموقع (اختياري)" : "Location (optional)"}</span>
        <input
          name="location"
          maxLength={160}
          value={location}
          onChange={(event) => setLocation(event.target.value)}
          className="field"
        />
      </label>
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "نبذة قصيرة (اختياري)" : "Short description (optional)"}</span>
        <textarea
          name="description"
          maxLength={2000}
          rows={4}
          value={description}
          onChange={(event) => setDescription(event.target.value)}
          className="field"
        />
      </label>
      <SaveButton arabic={arabic} pending={pending} />
      <Link
        href={addCarHref}
        className="btn btn-primary"
        onClick={(event) => {
          if (dirty && !window.confirm(leaveWarning)) event.preventDefault();
        }}
      >
        {arabic ? "أضف سيارة" : "Add a car"}
      </Link>
    </form>
  );
}

async function prepareLogo(formData: FormData) {
  const logo = formData.get("logo");
  if (!(logo instanceof File) || logo.size === 0) return formData;
  const ready = await uploadableLogo(logo);
  if (!ready) return null;
  formData.set("logo", ready);
  return formData;
}

async function uploadableLogo(file: File) {
  if (file.type === "image/jpeg" || file.type === "image/png" || file.type === "image/webp") return file;
  if (typeof createImageBitmap !== "function") return null;
  try {
    const bitmap = await createImageBitmap(file);
    const canvas = document.createElement("canvas");
    const scale = Math.min(1, 1600 / Math.max(bitmap.width, bitmap.height));
    canvas.width = Math.max(1, Math.round(bitmap.width * scale));
    canvas.height = Math.max(1, Math.round(bitmap.height * scale));
    const context = canvas.getContext("2d");
    if (!context) return null;
    context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
    const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85));
    bitmap.close();
    if (!blob) return null;
    return new File([blob], "logo.jpg", { type: "image/jpeg" });
  } catch {
    return null;
  }
}

function SaveButton({ arabic, pending }: { arabic: boolean; pending: boolean }) {
  const status = useFormStatus();
  const busy = pending || status.pending;
  return (
    <button className="btn btn-primary" type="submit" disabled={busy}>
      {busy ? "…" : arabic ? "حفظ" : "Save"}
    </button>
  );
}
