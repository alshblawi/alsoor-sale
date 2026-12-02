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
        setNotice(copiedLabel);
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
    <div className="flex justify-center">
      <button className="btn btn-line h-10 px-4 text-sm" type="button" onClick={() => void share()}>{shareLabel}</button>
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
