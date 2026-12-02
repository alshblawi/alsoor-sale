import QRCode from "qrcode";

export const alsoorQrUrl = "https://alsoor.shop";
const blue = [0, 79, 159, 255] as const;
const white = [255, 255, 255, 255] as const;

type Modules = {
  size: number;
  get: (column: number, row: number) => boolean;
};

export function alsoorQrModules(text = alsoorQrUrl): Modules {
  const code = QRCode.create(text, { errorCorrectionLevel: "H" });
  return {
    size: code.modules.size,
    get: (column, row) => Boolean(code.modules.get(column, row)),
  };
}

function finder(size: number, column: number, row: number) {
  const boxes = [
    [0, 0],
    [size - 7, 0],
    [0, size - 7],
  ];
  return boxes.some(([x, y]) => column >= x && column < x + 7 && row >= y && row < y + 7);
}

export function alsoorQrBadge(modules: number, cell: number, quiet: number) {
  const span = Math.max(5, Math.round(modules * 0.18));
  const start = Math.floor((modules - span) / 2);
  const badge = Math.round(span * cell * 0.68);
  const hole = quiet * cell + start * cell;
  return { span, badge, origin: hole + Math.floor((span * cell - badge) / 2) };
}

function centerClear(size: number, column: number, row: number) {
  const span = Math.max(5, Math.round(size * 0.18));
  const start = Math.floor((size - span) / 2);
  return column >= start && column < start + span && row >= start && row < start + span;
}

function dot(pixels: Uint8ClampedArray, width: number, x: number, y: number, radius: number, color: readonly number[]) {
  const left = Math.max(0, Math.floor(x - radius));
  const top = Math.max(0, Math.floor(y - radius));
  const right = Math.min(width - 1, Math.ceil(x + radius));
  const bottom = Math.min(pixels.length / (width * 4) / 1 - 1, Math.ceil(y + radius));
  for (let py = top; py <= bottom; py += 1) {
    for (let px = left; px <= right; px += 1) {
      if ((px - x) ** 2 + (py - y) ** 2 > radius ** 2) continue;
      const offset = (py * width + px) * 4;
      pixels[offset] = color[0];
      pixels[offset + 1] = color[1];
      pixels[offset + 2] = color[2];
      pixels[offset + 3] = color[3];
    }
  }
}

function fill(pixels: Uint8ClampedArray, width: number, x: number, y: number, w: number, h: number, radius: number, color: readonly number[]) {
  for (let py = y; py < y + h; py += 1) {
    for (let px = x; px < x + w; px += 1) {
      const dx = px < x + radius ? x + radius - px : px >= x + w - radius ? px - (x + w - radius - 1) : 0;
      const dy = py < y + radius ? y + radius - py : py >= y + h - radius ? py - (y + h - radius - 1) : 0;
      if (dx * dx + dy * dy > radius * radius) continue;
      const offset = (py * width + px) * 4;
      pixels[offset] = color[0];
      pixels[offset + 1] = color[1];
      pixels[offset + 2] = color[2];
      pixels[offset + 3] = color[3];
    }
  }
}

export function renderAlsoorQr(text = alsoorQrUrl, cell = 14) {
  const modules = alsoorQrModules(text);
  const quiet = 4;
  const size = modules.size + quiet * 2;
  const width = size * cell;
  const pixels = new Uint8ClampedArray(width * width * 4);
  pixels.fill(255);
  for (let index = 3; index < pixels.length; index += 4) pixels[index] = 255;

  const origin = quiet * cell;
  for (let row = 0; row < modules.size; row += 1) {
    for (let column = 0; column < modules.size; column += 1) {
      if (!modules.get(column, row) || finder(modules.size, column, row) || centerClear(modules.size, column, row)) continue;
      const cx = origin + column * cell + cell / 2;
      const cy = origin + row * cell + cell / 2;
      dot(pixels, width, cx, cy, cell * 0.46, blue);
      if (column + 1 < modules.size && modules.get(column + 1, row) && !finder(modules.size, column + 1, row)) {
        fill(pixels, width, Math.floor(cx), Math.floor(cy - cell * 0.28), cell, Math.ceil(cell * 0.56), 0, blue);
      }
      if (row + 1 < modules.size && modules.get(column, row + 1) && !finder(modules.size, column, row + 1)) {
        fill(pixels, width, Math.floor(cx - cell * 0.28), Math.floor(cy), Math.ceil(cell * 0.56), cell, 0, blue);
      }
    }
  }

  for (const [x, y] of [
    [0, 0],
    [modules.size - 7, 0],
    [0, modules.size - 7],
  ]) {
    const left = origin + x * cell;
    const top = origin + y * cell;
    fill(pixels, width, left, top, cell * 7, cell * 7, cell * 1.6, blue);
    fill(pixels, width, left + cell, top + cell, cell * 5, cell * 5, cell * 1.1, white);
    fill(pixels, width, left + cell * 2, top + cell * 2, cell * 3, cell * 3, cell * 0.9, blue);
  }

  const span = Math.max(5, Math.round(modules.size * 0.18));
  const badge = Math.floor((modules.size - span) / 2);
  fill(
    pixels,
    width,
    origin + badge * cell - 4,
    origin + badge * cell - 4,
    span * cell + 8,
    span * cell + 8,
    cell,
    white,
  );
  return { width, pixels, modules: modules.size, cell, quiet };
}

