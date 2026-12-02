export type StoreOrderKey = {
  id: string;
  name: string;
  display_order?: number | null;
};

/// Lowest display_order first. A tie uses the id only.
/// Arabic and English names never change the rank.
export function compareStoresByDisplayOrder(a: StoreOrderKey, b: StoreOrderKey) {
  const order = (a.display_order ?? 0) - (b.display_order ?? 0);
  if (order !== 0) return order;
  if (a.id < b.id) return -1;
  if (a.id > b.id) return 1;
  return 0;
}

/// Moves one store to a 1-based position and shifts the stores in between.
export function moveStorePosition<T extends { id: string }>(stores: readonly T[], id: string, position: number) {
  const current = stores.findIndex((store) => store.id === id);
  if (current < 0) throw new Error("store_unavailable");
  const target = Math.min(stores.length, Math.max(1, position)) - 1;
  if (current === target) return [...stores];
  const next = [...stores];
  const [store] = next.splice(current, 1);
  next.splice(target, 0, store);
  return next;
}

export async function readStorePages<T>(
  page: (from: number, to: number) => PromiseLike<{ data: T[] | null; error: { message: string } | null }>,
) {
  const rows: T[] = [];
  const size = 1000;
  for (let from = 0; ; from += size) {
    const result = await page(from, from + size - 1);
    if (result.error) return { rows, error: result.error.message };
    const chunk = result.data ?? [];
    rows.push(...chunk);
    if (chunk.length < size) return { rows, error: null as string | null };
  }
}
