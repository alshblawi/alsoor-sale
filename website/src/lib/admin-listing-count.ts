export type ListingInventory = {
  total: number | null;
  active: number | null;
};

type CountResult = { count: number | null; error: { message: string } | null };

/// Turns the two unfiltered listing counts into the numbers the admin
/// dashboard shows. Callers must count every row, then every active row,
/// with no owner, origin, or expiry filter.
export async function adminListingInventory(
  load: () => Promise<{ total: CountResult; active: CountResult }>,
): Promise<ListingInventory> {
  const { total, active } = await load();
  return {
    total: total.error ? null : total.count,
    active: active.error ? null : active.count,
  };
}
