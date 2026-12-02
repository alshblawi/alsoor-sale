export type HomeCursor = { at: string; id: string };

const homeCursorId =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/// Keyset predicate for the next homepage page, or null when [cursor] is unusable.
export function homeKeysetFilter(
  column: "created_at" | "pinned_at",
  cursor: HomeCursor | null | undefined,
) {
  if (!cursor) return null;
  const id = cursor.id.trim();
  const at = cursor.at.trim().replaceAll('"', "");
  if (!homeCursorId.test(id) || !at || /[,()]/.test(at)) return null;
  return `${column}.lt."${at}",and(${column}.eq."${at}",id.lt.${id})`;
}

/** Keeps loaded cards when a refresh arrives empty. New cards are added. */
export function retainHomeRows<T extends { id: string }>(current: T[], incoming: T[]) {
  if (incoming.length === 0) return current;
  if (current.length === 0) return incoming;
  return mergeHomeCards(current, incoming);
}

export function mergeHomeCards<T extends { id: string }>(current: T[], incoming: T[]) {
  const seen = new Set(current.map((item) => item.id));
  const merged = [...current];
  for (const item of incoming) {
    if (!item.id || seen.has(item.id)) continue;
    seen.add(item.id);
    merged.push(item);
  }
  return merged;
}

export function isGamesSlug(slug: string) {
  return slug === "games";
}

/// Electronics membership follows the stored slug. Video-game rows keep
/// their electronics slugs, and a legacy games slug stays in this family.
export function isElectronicsSlug(slug: string) {
  return slug === "electronics" || slug === "games" || slug.startsWith("electronics-");
}

export function isVehicleSlug(slug: string) {
  return slug === "vehicles" || slug.startsWith("vehicles-");
}

export function isServicesContractingSlug(slug: string) {
  return (
    slug === "services" ||
    slug.startsWith("services-") ||
    slug === "contracting" ||
    slug.startsWith("contracting-")
  );
}
