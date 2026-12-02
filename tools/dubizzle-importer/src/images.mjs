import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";

const TYPES = {
  "image/jpeg": "jpg",
  "image/png": "png",
  "image/webp": "webp",
};

export async function stageImages(listing, { fetchImpl, directory, log = () => {} }) {
  const folder = path.join(directory, listing.sourceId);
  await mkdir(folder, { recursive: true });
  const files = [];
  for (const [index, imageUrl] of listing.images.entries()) {
    if (!imageUrl.startsWith("https://")) continue;
    const response = await fetchImpl(imageUrl, { redirect: "follow" });
    if (!response.ok) {
      log({ level: "image-skipped", url: imageUrl, status: response.status });
      continue;
    }
    const type = (response.headers.get("content-type") ?? "").split(";")[0].trim();
    const extension = TYPES[type];
    if (!extension) {
      log({ level: "image-skipped", url: imageUrl, status: response.status, message: type || "unsupported" });
      continue;
    }
    const bytes = Buffer.from(await response.arrayBuffer());
    if (bytes.length < 32 || bytes.length > 8_000_000) continue;
    const name = `${String(index + 1).padStart(2, "0")}.${extension}`;
    await writeFile(path.join(folder, name), bytes);
    files.push({
      sourceUrl: imageUrl,
      localPath: path.join(folder, name),
      contentType: type,
      bucket: "listing-images",
      storagePath: null,
    });
  }
  return files;
}
