const hiddenTechnicalValues = new Set([
  "not_applicable",
  "null",
  "undefined",
  "unknown",
]);

const displayablePhotoMimes = new Set([
  "image/jpeg",
  "image/jpg",
  "image/png",
  "image/webp",
  "image/heic",
  "image/heif",
]);

const conditionLabels: Record<string, { en: string; ar: string }> = {
  new: { en: "New", ar: "جديد" },
  used: { en: "Used", ar: "مستعمل" },
  scrap: { en: "Scrap", ar: "سكراب" },
  like_new: { en: "Like new", ar: "كالجديد" },
  refurbished: { en: "Refurbished", ar: "مجددة" },
  for_parts: { en: "For parts", ar: "للقطع" },
};

/** Whole dinars are grouped. A nonzero fraction keeps only significant digits. */
export function formatBusinessCarPrice(value: number | null | undefined) {
  if (value == null || !Number.isFinite(value)) return null;
  const scaled = Math.round(value * 1000);
  const negative = scaled < 0;
  const absolute = Math.abs(scaled);
  const dinars = Math.trunc(absolute / 1000);
  const remainder = absolute % 1000;
  const grouped = new Intl.NumberFormat("en", { maximumFractionDigits: 0 }).format(dinars);
  if (remainder === 0) return negative ? `-${grouped}` : grouped;
  const fraction = String(remainder).padStart(3, "0").replace(/0+$/, "");
  const body = `${grouped}.${fraction}`;
  return negative ? `-${body}` : body;
}

export function publicBusinessCarText(value: string | null | undefined) {
  const text = value?.trim() ?? "";
  if (!text || hiddenTechnicalValues.has(text.toLowerCase())) return "";
  return text;
}

export function publicBusinessCarCondition(value: string | null | undefined, arabic: boolean) {
  const raw = value?.trim() ?? "";
  if (!raw || hiddenTechnicalValues.has(raw.toLowerCase())) return "";
  const labels = conditionLabels[raw];
  if (!labels) return "";
  return arabic ? labels.ar : labels.en;
}

export function businessCarPhotoIsDisplayable(path: string, mimeType = "") {
  const clean = path.trim();
  if (!clean || clean.includes("..") || clean.startsWith("car-businesses/")) return false;
  const mime = mimeType.trim().toLowerCase();
  if (!mime) return true;
  return displayablePhotoMimes.has(mime);
}

type MediaRow = {
  storage_path?: string | null;
  media_type?: string | null;
  position?: number | null;
  mime_type?: string | null;
};

export function firstBusinessCarPhotoPath(media: unknown) {
  const list = Array.isArray(media) ? media : media && typeof media === "object" ? [media] : [];
  const images = list
    .filter((item): item is MediaRow => Boolean(item) && typeof item === "object")
    .filter((item) => item.media_type === "image" && typeof item.storage_path === "string")
    .filter((item) => businessCarPhotoIsDisplayable(item.storage_path ?? "", item.mime_type ?? ""))
    .sort((a, b) => (a.position ?? 0) - (b.position ?? 0));
  return images[0]?.storage_path?.trim() || null;
}
