"use client";

import { useState } from "react";
import { toggleFavorite } from "@/app/actions";

export function FavoriteButton({
  listingId,
  label,
}: {
  listingId: string;
  label: string;
}) {
  const [saved, setSaved] = useState(false);
  return (
    <form
      className="absolute bottom-3 end-3 z-10"
      action={async (formData) => {
        setSaved((value) => !value);
        await toggleFavorite(formData);
      }}
    >
      <input type="hidden" name="listing_id" value={listingId} />
      <button
        type="submit"
        aria-pressed={saved}
        aria-label={label}
        className="grid h-9 w-9 place-items-center rounded-full border border-line bg-surface text-foreground shadow-sm"
      >
        <svg viewBox="0 0 24 24" className="h-4 w-4" aria-hidden="true">
          <path
            fill={saved ? "#D32F2F" : "none"}
            stroke={saved ? "#D32F2F" : "currentColor"}
            strokeWidth="1.8"
            d="M12 20s-7-4.4-7-9a4 4 0 0 1 7-2 4 4 0 0 1 7 2c0 4.6-7 9-7 9z"
          />
        </svg>
      </button>
    </form>
  );
}
