export const recommendationCount = 5;
export const recommendationIntervalMs = 6 * 60 * 60 * 1000;
export const recommendationSeenLimit = 30;

export type Recommendable = {
  id: string;
  ownerId?: string | null;
  categorySlug?: string;
};

export function parseIdList(value: string | undefined) {
  if (!value) return [] as string[];
  return value
    .split(",")
    .map((item) => item.trim())
    .filter(Boolean);
}

export function parseRecommendationCookie(value: string | undefined) {
  if (!value) return null;
  const [idsPart, atPart, session] = value.split("|");
  const at = Number(atPart);
  const ids = parseIdList(idsPart);
  if (!session || !Number.isFinite(at) || ids.length === 0) return null;
  return { ids, at, session };
}

export function recommendationCookieValue(ids: string[], at: number, session: string) {
  return `${ids.join(",")}|${at}|${session}`;
}

export function rememberSeenIds(previous: string[], shown: string[]) {
  const merged = [...previous];
  for (const id of shown) {
    if (!id) continue;
    const index = merged.indexOf(id);
    if (index >= 0) merged.splice(index, 1);
    merged.push(id);
  }
  return merged.slice(-recommendationSeenLimit);
}

function spread<T extends Recommendable>(items: T[], key: (item: T) => string | null | undefined) {
  const primary: T[] = [];
  const deferred: T[] = [];
  const used = new Set<string>();
  for (const item of items) {
    const value = key(item);
    if (!value || used.has(value)) {
      if (!value) primary.push(item);
      else deferred.push(item);
      continue;
    }
    used.add(value);
    primary.push(item);
  }
  return [...primary, ...deferred];
}

/// Newest eligible listings first. Unseen ids lead, then older eligible
/// listings fill the row. Sellers and categories are spread when alternatives exist.
export function chooseRecommendations<T extends Recommendable>(
  eligible: T[],
  seenIds: string[],
  count = recommendationCount,
) {
  const unique: T[] = [];
  const seen = new Set<string>();
  for (const item of eligible) {
    if (!item.id || seen.has(item.id)) continue;
    seen.add(item.id);
    unique.push(item);
  }
  if (unique.length <= count) return unique;
  const previous = new Set(seenIds);
  const fresh = spread(
    spread(
      unique.filter((item) => !previous.has(item.id)),
      (item) => item.ownerId,
    ),
    (item) => item.categorySlug,
  );
  if (fresh.length >= count) return fresh.slice(0, count);
  const chosen = [...fresh];
  const chosenIds = new Set(chosen.map((item) => item.id));
  for (const item of unique) {
    if (chosen.length >= count) break;
    if (chosenIds.has(item.id)) continue;
    chosenIds.add(item.id);
    chosen.push(item);
  }
  return chosen;
}
