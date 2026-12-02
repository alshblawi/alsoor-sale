/** Vehicle sale feeds that store make, model, and year. */
export const vehicleQuickFilterSlugs = new Set([
  "vehicles",
  "vehicles-cars",
  "vehicles-new-cars",
  "vehicles-used-cars",
  "vehicles-classic-cars",
  "vehicles-scrap-cars",
  "vehicles-wanted-cars",
  "vehicles-motorcycles",
  "vehicles-trucks",
  "vehicles-boats",
  "vehicles-jet-skis",
  "vehicles-heavy-equipment",
  "vehicles-food-trucks",
]);

export const vehicleQuickYearNewest = 2027;
export const vehicleQuickYearOldest = 1900;

export function vehicleQuickYears() {
  const years: number[] = [];
  for (let year = vehicleQuickYearNewest; year >= vehicleQuickYearOldest; year -= 1) years.push(year);
  return years;
}

export function placeQuickMenu(input: {
  trigger: { left: number; right: number; top: number; bottom: number };
  viewport: { width: number; height: number };
  rtl: boolean;
  width?: number;
}) {
  const width = Math.min(input.viewport.width - 24, Math.max(72, input.width ?? 160));
  const minLeft = 12;
  const maxLeft = Math.max(minLeft, input.viewport.width - width - 12);
  const aligned = input.rtl ? input.trigger.right - width : input.trigger.left;
  const left = Math.min(Math.max(minLeft, aligned), maxLeft);
  const spaceBelow = input.viewport.height - input.trigger.bottom - 12;
  const spaceAbove = input.trigger.top - 12;
  const above = spaceBelow < 180 && spaceAbove > spaceBelow;
  const maxHeight = Math.min(320, Math.max(96, above ? spaceAbove : spaceBelow));
  const top = above ? Math.max(12, input.trigger.top - 4 - maxHeight) : input.trigger.bottom + 4;
  return { left, top, width, maxHeight, above };
}

export function vehicleYear(value?: string | null) {
  const year = Number(value);
  if (!Number.isInteger(year) || year < vehicleQuickYearOldest || year > vehicleQuickYearNewest) return null;
  return year;
}

/** Make and model stay text. Year is the stored JSON number, so all three match together. */
export function vehicleAttributeQuery(attributes: Record<string, string>, year?: number | null) {
  const payload: Record<string, string | number> = {};
  for (const [key, value] of Object.entries(attributes)) {
    if (!value.trim() || key === "year") continue;
    payload[key] = value.trim();
  }
  if (year != null) payload.year = year;
  return payload;
}
