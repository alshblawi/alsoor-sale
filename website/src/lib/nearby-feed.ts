import { numericPrice } from "./format";
import { countryIdForCode, coverFromMedia } from "./listings";
import type { NearbyListing } from "./nearby";
import { createPublicClient } from "./supabase/server";

function slugOf(value: unknown) {
  const row = Array.isArray(value) ? value[0] : value;
  if (row && typeof row === "object" && "slug" in row) {
    const slug = (row as { slug?: unknown }).slug;
    return typeof slug === "string" ? slug : "";
  }
  return "";
}

/** Active listings that already store a latitude and longitude. */
export async function loadNearbyListings(countryCode: string) {
  const supabase = createPublicClient();
  const countryId = await countryIdForCode(countryCode);
  const run = (columns: string) => {
    let query = supabase
      .from("listings")
      .select(columns)
      .eq("status", "active")
      .not("latitude", "is", null)
      .not("longitude", "is", null);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
    return query.order("created_at", { ascending: false }).limit(200);
  };
  const columns = "id, title, description, price_kwd, latitude, longitude, listing_origin, categories(slug), listing_media(media_type, storage_path, position, mime_type)";
  let loaded = await run(columns);
  if (loaded.error && loaded.error.message.toLowerCase().includes("listing_origin")) {
    loaded = await run("id, title, description, price_kwd, latitude, longitude, categories(slug), listing_media(media_type, storage_path, position, mime_type)");
  }
  if (loaded.error) return { listings: [] as NearbyListing[], error: loaded.error.message };
  const listings: NearbyListing[] = [];
  for (const row of (loaded.data ?? []) as unknown as Record<string, unknown>[]) {
    const latitude = Number(row.latitude);
    const longitude = Number(row.longitude);
    const id = typeof row.id === "string" ? row.id : "";
    const title = typeof row.title === "string" ? row.title : "";
    const description = typeof row.description === "string" ? row.description : "";
    if (!id || !title || !Number.isFinite(latitude) || !Number.isFinite(longitude)) continue;
    listings.push({
      id,
      title,
      description,
      latitude,
      longitude,
      categorySlug: slugOf(row.categories),
      price: numericPrice(row.price_kwd),
      imageUrl: coverFromMedia(row.listing_media),
    });
  }
  return { listings, error: null as string | null };
}
