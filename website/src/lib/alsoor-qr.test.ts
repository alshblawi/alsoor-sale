import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { BinaryBitmap, HybridBinarizer, MultiFormatReader, RGBLuminanceSource } from "@zxing/library";
import { PNG } from "pngjs";
import { alsoorQrBadge, alsoorQrUrl, renderAlsoorQr } from "./alsoor-qr.ts";

function decode(png: PNG) {
  const luminances = new Uint8ClampedArray(png.width * png.height);
  for (let index = 0; index < luminances.length; index += 1) {
    const offset = index * 4;
    luminances[index] = (png.data[offset] + png.data[offset + 1] + png.data[offset + 2]) / 3;
  }
  const bitmap = new BinaryBitmap(new HybridBinarizer(new RGBLuminanceSource(luminances, png.width, png.height)));
  return new MultiFormatReader().decode(bitmap).getText();
}

function stampIcon(png: PNG, rendered: ReturnType<typeof renderAlsoorQr>) {
  const icon = PNG.sync.read(readFileSync(new URL("../../public/alsoor-sale-icon.png", import.meta.url)));
  const { badge, origin } = alsoorQrBadge(rendered.modules, rendered.cell, rendered.quiet);
  for (let y = 0; y < badge; y += 1) {
    for (let x = 0; x < badge; x += 1) {
      const sx = Math.floor((x / badge) * icon.width);
      const sy = Math.floor((y / badge) * icon.height);
      const source = (sy * icon.width + sx) * 4;
      const target = ((origin + y) * png.width + origin + x) * 4;
      const alpha = icon.data[source + 3] / 255;
      for (let channel = 0; channel < 3; channel += 1) {
        png.data[target + channel] = Math.round(icon.data[source + channel] * alpha + png.data[target + channel] * (1 - alpha));
      }
    }
  }
}

test("the ALSOOR QR decodes to https://alsoor.shop", () => {
  const rendered = renderAlsoorQr();
  const png = new PNG({ width: rendered.width, height: rendered.width });
  png.data.set(rendered.pixels);
  stampIcon(png, rendered);
  assert.equal(decode(png), alsoorQrUrl);
  const saved = PNG.sync.read(PNG.sync.write(png));
  assert.equal(decode(saved), alsoorQrUrl);
});
