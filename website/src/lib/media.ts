const DISPLAYABLE = new Set(["image/jpeg", "image/jpg", "image/png", "image/webp"]);

export type MediaInput = {
  storage_path?: string | null;
  media_type?: string | null;
  position?: number | null;
  mime_type?: string | null;
};

export function publicAvatarUrl(path: string | null | undefined, baseUrl: string) {
  const trimmed = path?.trim() ?? "";
  if (!trimmed || trimmed.includes("..")) return null;
  const encoded = trimmed
    .replace(/^\/+/, "")
    .replace(/^avatars\//, "")
    .split("/")
    .filter(Boolean)
    .map((part) => encodeURIComponent(part))
    .join("/");
  const base = baseUrl.replace(/\/$/, "");
  if (!base || !encoded) return null;
  return `${base}/storage/v1/object/public/avatars/${encoded}`;
}

export function publicMediaUrl(path: string, kind: "image" | "video", baseUrl: string) {
  const trimmed = path.trim();
  if (!trimmed) return null;
  if (/^https?:\/\//i.test(trimmed)) return trimmed;
  const bucket = kind === "video" ? "listing-videos" : "listing-images";
  let clean = trimmed.replace(/^\/+/, "");
  if (clean.startsWith(`${bucket}/`)) clean = clean.slice(bucket.length + 1);
  const encoded = clean
    .split("/")
    .filter(Boolean)
    .map((part) => encodeURIComponent(part))
    .join("/");
  if (kind === "image" && /\.(heic|heif)$/i.test(clean)) {
    return `/api/listing-image?path=${encodeURIComponent(clean)}`;
  }
  const base = baseUrl.replace(/\/$/, "");
  if (!base || !encoded) return null;
  return `${base}/storage/v1/object/public/${bucket}/${encoded}`;
}

export function mediaList(media: unknown): MediaInput[] {
  const list = Array.isArray(media) ? media : media && typeof media === "object" ? [media] : [];
  return list.filter((item): item is MediaInput => Boolean(item) && typeof item === "object");
}

export function orderedImages(media: unknown) {
  return mediaList(media)
    .filter((item) => item.media_type === "image" && typeof item.storage_path === "string" && item.storage_path.trim())
    .sort((a, b) => (a.position ?? 0) - (b.position ?? 0));
}

/** First browser-displayable image, otherwise the first image of any type. */
export function coverPath(media: unknown) {
  const images = orderedImages(media);
  const displayable = images.find((item) => !item.mime_type || DISPLAYABLE.has(item.mime_type));
  const chosen = displayable ?? images[0];
  return typeof chosen?.storage_path === "string" ? chosen.storage_path : null;
}

export function videoPath(media: unknown) {
  const video = mediaList(media).find(
    (item) => item.media_type === "video" && typeof item.storage_path === "string" && item.storage_path.trim(),
  );
  return typeof video?.storage_path === "string" ? video.storage_path : null;
}
