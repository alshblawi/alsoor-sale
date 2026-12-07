"use client";

import { useState } from "react";
import { listingShareMessage } from "@/lib/listing-share";

export function ListingShareActions({
  id,
  title,
  description,
  price,
  shareLabel,
  copiedLabel,
}: {
  id: string;
  title: string;
  description: string;
  price: string | null;
  shareLabel: string;
  copiedLabel: string;
}) {
  const [notice, setNotice] = useState("");
  const message = listingShareMessage({ title, description, price, id });

  async function share() {
    setNotice("");
    if (navigator.share) {
      try {
        await navigator.share({ title, text: message });
      } catch (error) {
        if (error instanceof DOMException && error.name === "AbortError") return;
        await copy();
      }
      return;
    }
    await copy();
  }

  async function copy() {
    const written = await writeText(message);
    if (written) setNotice(copiedLabel);
  }

  return (
    <div>
      <button className="btn btn-line size-11 bg-surface !px-0" type="button" aria-label={shareLabel} title={shareLabel} onClick={() => void share()}>
        <svg viewBox="0 0 24 24" aria-hidden="true" className="size-5" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
          <path d="M12 15V3m-4 4 4-4 4 4M7 10H5v11h14V10h-2" />
        </svg>
      </button>
      {notice ? <p className="sr-only" role="status">{notice}</p> : null}
    </div>
  );
}

async function writeText(value: string) {
  try {
    await navigator.clipboard.writeText(value);
    return true;
  } catch {
    const area = document.createElement("textarea");
    area.value = value;
    area.setAttribute("readonly", "");
    area.style.position = "fixed";
    area.style.left = "-9999px";
    document.body.appendChild(area);
    area.select();
    const written = document.execCommand("copy");
    area.remove();
    return written;
  }
}
