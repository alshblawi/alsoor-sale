import assert from "node:assert/strict";
import test from "node:test";
import { errorText } from "./i18n.ts";
import {
  listingImageCountIssue,
  listingVideoDurationIssue,
  readContainerDurationSeconds,
} from "./listing-media.ts";

function atom(type: string, payload: Uint8Array) {
  const out = new Uint8Array(8 + payload.length);
  new DataView(out.buffer).setUint32(0, out.length);
  out.set(new TextEncoder().encode(type), 4);
  out.set(payload, 8);
  return out;
}

function mvhd(seconds: number) {
  const payload = new Uint8Array(20);
  const view = new DataView(payload.buffer);
  view.setUint32(12, 1000);
  view.setUint32(16, seconds * 1000);
  return atom("mvhd", payload);
}

test("five listing images are accepted and a sixth is rejected", () => {
  assert.equal(listingImageCountIssue(5), null);
  assert.equal(listingImageCountIssue(6), "too_many_photos");
  assert.equal(listingImageCountIssue(0), "image_required");
  assert.equal(errorText("en", "too_many_photos"), "Maximum 5 images per listing.");
  assert.equal(errorText("ar", "too_many_photos"), "الحد الأقصى للصور هو 5 صور");
});

test("a 30 second listing video is accepted and 31 seconds is rejected", () => {
  const accepted = readContainerDurationSeconds(atom("moov", mvhd(30)));
  const rejected = readContainerDurationSeconds(atom("moov", mvhd(31)));
  assert.equal(accepted, 30);
  assert.equal(rejected, 31);
  assert.equal(listingVideoDurationIssue(accepted), null);
  assert.equal(listingVideoDurationIssue(rejected), "video_too_long");
  assert.equal(listingVideoDurationIssue(null), "video_too_long");
  assert.equal(errorText("en", "video_too_long"), "Maximum video duration is 30 seconds.");
  assert.equal(errorText("ar", "video_too_long"), "الحد الأقصى لمدة الفيديو هو 30 ثانية");
});
