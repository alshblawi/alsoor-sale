export const leafRootSlugs = [
  "vehicles",
  "real-estate",
  "electronics",
  "contracting",
  "services",
  "camping",
  "sports",
  "animals",
  "fashion-family",
  "fashion-toys",
  "agriculture",
  "gifts",
  "furniture",
  "jobs",
  "education",
  "miscellaneous",
] as const;

export type CategoryNode = {
  id: string;
  slug: string;
  parent_id: string | null;
  is_active: boolean;
};

const roots = new Set<string>(leafRootSlugs);

export function activeLeafSubcategories(rows: CategoryNode[]) {
  const byId = new Map(rows.map((row) => [row.id, row]));
  const parents = new Set(rows.flatMap((row) => (row.parent_id ? [row.parent_id] : [])));
  return rows.filter((row) => {
    if (!row.is_active || !row.parent_id || parents.has(row.id)) return false;
    return roots.has(rootSlug(row, byId));
  });
}

function rootSlug(row: CategoryNode, byId: Map<string, CategoryNode>) {
  let current = row;
  const seen = new Set<string>();
  while (current.parent_id && !seen.has(current.id)) {
    seen.add(current.id);
    const parent = byId.get(current.parent_id);
    if (!parent) break;
    current = parent;
  }
  return current.slug;
}

export function simulatedCategorySlug(value: string) {
  return /^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(value) && value.length <= 80 ? value : "";
}
