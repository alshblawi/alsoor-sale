import assert from "node:assert/strict";
import test from "node:test";
import { coverPath, orderedImages, publicMediaUrl } from "./media.ts";

const base = "https://example.supabase.co";

test("builds a public listing image URL", () => {
  assert.equal(
    publicMediaUrl("listing-1/photo.jpg", "image", base),
    "https://example.supabase.co/storage/v1/object/public/listing-images/listing-1/photo.jpg",
  );
});

test("strips a duplicated bucket prefix and encodes path segments", () => {
  assert.equal(
    publicMediaUrl("/listing-images/listing 1/a b.jpg", "image", `${base}/`),
    "https://example.supabase.co/storage/v1/object/public/listing-images/listing%201/a%20b.jpg",
  );
});

test("serves HEIC through the display converter", () => {
  assert.equal(
    publicMediaUrl("listing-1/photo.HEIC", "image", base),
    "/api/listing-image?path=listing-1%2Fphoto.HEIC",
  );
});

test("keeps an absolute URL and rejects an empty path", () => {
  assert.equal(publicMediaUrl("https://cdn.example/a.jpg", "image", base), "https://cdn.example/a.jpg");
  assert.equal(publicMediaUrl("  ", "image", base), null);
  assert.equal(publicMediaUrl("photo.jpg", "video", ""), null);
});

test("sorts images and prefers a displayable cover over HEIC", () => {
  const media = {
    media_type: "image",
    storage_path: "only.jpg",
    position: 3,
  };
  assert.equal(coverPath(media), "only.jpg");
  const images = orderedImages([
    { media_type: "image", storage_path: "second.jpg", position: 2, mime_type: "image/jpeg" },
    { media_type: "video", storage_path: "clip.mp4", mime_type: "video/mp4" },
    { media_type: "image", storage_path: "first.heic", position: 0, mime_type: "image/heic" },
    { media_type: "image", storage_path: "", position: 1, mime_type: "image/jpeg" },
  ]);
  assert.deepEqual(
    images.map((item) => item.storage_path),
    ["first.heic", "second.jpg"],
  );
  assert.equal(coverPath(images), "second.jpg");
  assert.equal(
    coverPath([{ media_type: "image", storage_path: "only.heic", position: 0, mime_type: "image/heic" }]),
    "only.heic",
  );
});
