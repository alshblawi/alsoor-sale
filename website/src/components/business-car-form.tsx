"use client";

import { useRef, useState } from "react";
import { useFormStatus } from "react-dom";
import { saveBusinessCar } from "@/app/actions";
import { businessCarErrorText } from "@/lib/business-car-listing";

type StoredPhoto = { id: string; url: string };

export function BusinessCarForm({
  businessId,
  listingId,
  price: initialPrice,
  description: initialDescription,
  photos,
  arabic,
  error,
}: {
  businessId: string;
  listingId?: string;
  price: string;
  description: string;
  photos: StoredPhoto[];
  arabic: boolean;
  error?: string;
}) {
  const [removed, setRemoved] = useState<string[]>([]);
  const [price, setPrice] = useState(initialPrice);
  const [description, setDescription] = useState(initialDescription);
  const [selected, setSelected] = useState<File[]>([]);
  const [failure, setFailure] = useState(error ?? "");
  const sending = useRef(false);
  const kept = photos.filter((photo) => !removed.includes(photo.id));

  function submit(formData: FormData) {
    if (sending.current) return;
    sending.current = true;
    formData.delete("images");
    formData.set("price", price);
    formData.set("description", description);
    for (const file of selected) formData.append("images", file);
    setFailure("");
    return saveBusinessCar(null, formData).then((result) => {
      if (result?.error) setFailure(businessCarErrorText(result.error, arabic));
    }).finally(() => {
      sending.current = false;
    });
  }

  return (
    <form action={submit} className="panel space-y-4 p-6">
      <input type="hidden" name="business_id" value={businessId} />
      {listingId ? <input type="hidden" name="listing_id" value={listingId} /> : null}
      {removed.map((id) => (
        <input key={id} type="hidden" name="remove_media" value={id} />
      ))}
      <div className="space-y-2">
        <p className="text-sm font-semibold">{arabic ? "صور السيارة (اختياري)" : "Car photos (optional)"}</p>
        <input
          type="file"
          accept="image/jpeg,image/png,image/webp,image/heic"
          multiple
          className="block w-full text-sm"
          onChange={(event) => {
            const files = Array.from(event.target.files ?? []);
            if (files.length > 0) setSelected(files);
          }}
        />
        {selected.length > 0 ? (
          <ul className="text-sm text-[var(--muted)]">
            {selected.map((file) => (
              <li key={`${file.name}:${file.size}:${file.lastModified}`}>{file.name}</li>
            ))}
          </ul>
        ) : null}
        {kept.length > 0 ? (
          <ul className="flex flex-wrap gap-2">
            {kept.map((photo) => (
              <li key={photo.id} className="relative">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={photo.url} alt="" className="h-24 w-24 rounded-xl object-cover" />
                <button
                  type="button"
                  className="absolute end-1 top-1 rounded-full bg-black/70 px-2 text-xs text-white"
                  onClick={() => setRemoved((current) => [...current, photo.id])}
                >
                  {arabic ? "حذف" : "Remove"}
                </button>
              </li>
            ))}
          </ul>
        ) : null}
      </div>
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "السعر (اختياري)" : "Price (optional)"}</span>
        <input
          name="price"
          value={price}
          onChange={(event) => setPrice(event.target.value)}
          inputMode="decimal"
          className="field"
        />
      </label>
      <label className="block space-y-1 text-sm font-semibold">
        <span>{arabic ? "الوصف (اختياري)" : "Description (optional)"}</span>
        <textarea
          name="description"
          value={description}
          onChange={(event) => setDescription(event.target.value)}
          rows={5}
          maxLength={5000}
          className="field"
        />
      </label>
      {failure ? <p role="alert" className="text-sm text-[var(--danger)]">{failure}</p> : null}
      <PublishButton arabic={arabic} editing={Boolean(listingId)} />
    </form>
  );
}

function PublishButton({ arabic, editing }: { arabic: boolean; editing: boolean }) {
  const status = useFormStatus();
  return (
    <button className="btn btn-primary" type="submit" disabled={status.pending}>
      {status.pending ? "…" : editing ? (arabic ? "حفظ" : "Save") : arabic ? "نشر الإعلان" : "Publish advertisement"}
    </button>
  );
}
