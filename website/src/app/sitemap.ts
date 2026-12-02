import type { MetadataRoute } from "next";
import { CATEGORIES } from "@/lib/categories";
import { SITE_URL } from "@/lib/site";
import { createClient } from "@/lib/supabase/server";

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const now = new Date();
  const staticPaths = ["/", "/categories", "/search", "/about", "/support", "/terms", "/privacy", "/advertise"];
  const entries: MetadataRoute.Sitemap = staticPaths.map((path) => ({
    url: path === "/" ? SITE_URL : `${SITE_URL}${path}`,
    lastModified: now,
    changeFrequency: path === "/" ? "hourly" : "weekly",
    priority: path === "/" ? 1 : 0.6,
  }));
  for (const category of CATEGORIES) {
    entries.push({
      url: `${SITE_URL}/categories/${category.slug}`,
      lastModified: now,
      changeFrequency: "daily",
      priority: 0.7,
    });
  }
  const supabase = await createClient();
  const first = await supabase
    .from("listings")
    .select("id, owner_id, updated_at, listing_origin")
    .eq("status", "active")
    .neq("listing_origin", "simulated")
    .limit(5000);
  const listed = (first.error?.message ?? "").toLowerCase().includes("listing_origin")
    ? await supabase.from("listings").select("id, owner_id, updated_at").eq("status", "active").limit(5000)
    : first;
  const { data, error } = listed;
  if (error || !data) return entries;
  const sellers = new Set<string>();
  for (const row of data) {
    if ("listing_origin" in row && row.listing_origin === "simulated") continue;
    entries.push({
      url: `${SITE_URL}/listings/${row.id}`,
      lastModified: row.updated_at ? new Date(row.updated_at) : now,
      changeFrequency: "daily",
      priority: 0.8,
    });
    if (row.owner_id) sellers.add(row.owner_id as string);
  }
  for (const seller of sellers) {
    entries.push({
      url: `${SITE_URL}/sellers/${seller}`,
      lastModified: now,
      changeFrequency: "weekly",
      priority: 0.4,
    });
  }
  return entries;
}
