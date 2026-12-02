export const maxListingImages = 5;
export const maxListingVideoSeconds = 30;

export function listingImageCountIssue(count: number) {
  if (count < 1) return "image_required" as const;
  if (count > maxListingImages) return "too_many_photos" as const;
  return null;
}

/** Exactly 30 seconds is allowed. A missing or longer duration is rejected. */
export function listingVideoDurationIssue(seconds: number | null) {
  if (seconds == null || !Number.isFinite(seconds) || seconds <= 0 || seconds > maxListingVideoSeconds) {
    return "video_too_long" as const;
  }
  return null;
}

/** Duration from an MP4 or MOV `mvhd` atom, in seconds. */
export function readContainerDurationSeconds(bytes: Uint8Array) {
  return walkAtoms(bytes, 0, bytes.length);
}

function walkAtoms(bytes: Uint8Array, start: number, end: number): number | null {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  let offset = start;
  while (offset + 8 <= end) {
    let size = view.getUint32(offset);
    const type = String.fromCharCode(
      bytes[offset + 4],
      bytes[offset + 5],
      bytes[offset + 6],
      bytes[offset + 7],
    );
    let header = 8;
    if (size === 1) {
      if (offset + 16 > end) return null;
      size = Number(view.getBigUint64(offset + 8));
      header = 16;
    } else if (size === 0) {
      size = end - offset;
    }
    if (!Number.isFinite(size) || size < header || offset + size > end) return null;
    const contentStart = offset + header;
    const contentEnd = offset + size;
    if (type === "mvhd") return mvhdDuration(view, contentStart, contentEnd);
    if (type === "moov" || type === "trak" || type === "mdia" || type === "minf" || type === "stbl") {
      const nested = walkAtoms(bytes, contentStart, contentEnd);
      if (nested != null) return nested;
    }
    offset += size;
  }
  return null;
}

function mvhdDuration(view: DataView, start: number, end: number) {
  if (start >= end) return null;
  const version = view.getUint8(start);
  if (version === 0) {
    const timescaleAt = start + 12;
    const durationAt = timescaleAt + 4;
    if (durationAt + 4 > end) return null;
    const timescale = view.getUint32(timescaleAt);
    if (timescale === 0) return null;
    return view.getUint32(durationAt) / timescale;
  }
  if (version === 1) {
    const timescaleAt = start + 20;
    const durationAt = timescaleAt + 4;
    if (durationAt + 8 > end) return null;
    const timescale = view.getUint32(timescaleAt);
    if (timescale === 0) return null;
    return Number(view.getBigUint64(durationAt)) / timescale;
  }
  return null;
}
