import { cache } from "react";
import {
  homeKeysetFilter,
  isElectronicsSlug,
  isServicesContractingSlug,
  isVehicleSlug,
  type HomeCursor,
} from "./home-families";
import { firstBusinessCarPhotoPath, publicBusinessCarText } from "./business-car-display";
import { numericPrice, vehicleCardMileage, vehicleCardYear } from "./format";
import { coverPath, orderedImages, publicMediaUrl, videoPath } from "./media";
import { orderPinnedFirst } from "./pinned-order";
import { linksToCarBusiness, listingMatchesBusiness } from "./car-business-match";
import { vehicleAttributeQuery } from "./vehicle-filters";
import { groupedListingSlugs } from "./market-catalog";
import { createClient, createPublicClient } from "./supabase/server";

const mediaColumns = "listing_media(media_type, storage_path, position, mime_type)";

const cardColumns = `
id, listing_origin, in_app_chat, owner_id, title, price_kwd, created_at, status, expires_at, sold_at, attributes,
cities(name_en, name_ar),
categories(slug),
profiles!listings_owner_id_fkey(is_verified),
companies(is_verified),
${mediaColumns}
`;

const detailColumns = `
id, listing_origin, in_app_chat, owner_id, title, description, price_kwd, created_at, status, expires_at, sold_at,
listing_number, contact_phone, contact_phone_published, condition, attributes,
listing_stats(view_count, reaction_up_count),
cities(name_en, name_ar),
categories(slug),
${mediaColumns},
profiles!listings_owner_id_fkey(display_name, avatar_path, is_verified)
`;

export type ListingStatus = "active" | "reserved" | "sold";

export type ListingCard = {
  id: string;
  title: string;
  price: number | null;
  cityEn: string;
  cityAr: string;
  categorySlug: string;
  ownerId: string | null;
  imageUrl: string | null;
  sold: boolean;
  status: ListingStatus;
  createdAt: string;
  simulated: boolean;
  inAppChat: boolean;
  pinned: boolean;
  modelYear?: string | null;
  mileageText?: string | null;
  sellerVerified?: boolean;
  companyVerified?: boolean;
};

export type ListingDetail = ListingCard & {
  description: string;
  imageUrls: string[];
  videoUrl: string | null;
  ownerId: string | null;
  sellerName: string;
  sellerAvatar: string | null;
  sellerVerified: boolean;
  contactPhone: string | null;
  attributes: Record<string, string>;
  condition: string | null;
  origin: string[];
  listingNumber: number | null;
  viewCount: number | null;
  likeCount: number;
};

type NameRow = { name_en?: string | null; name_ar?: string | null };
type ProfileRow = { display_name?: string | null };

function text(value: unknown) {
  return typeof value === "string" ? value : "";
}

function withoutSampleColumns(columns: string) {
  return columns.replace("id, listing_origin, in_app_chat, ", "id, ");
}

function originMissing(error: { message?: string } | null | undefined) {
  const message = error?.message?.toLowerCase() ?? "";
  return message.includes("listing_origin") || message.includes("in_app_chat");
}

function asRows(result: { data: unknown; error: { message: string } | null }) {
  return {
    data: Array.isArray(result.data) ? result.data : null,
    error: result.error,
  };
}

function listingStatus(value: unknown): ListingStatus {
  if (value === "sold" || value === "reserved") return value;
  return "active";
}

function visible(row: {
  status?: string | null;
  sold_at?: string | null;
  expires_at?: string | null;
}) {
  const now = Date.now();
  if (row.status === "active" || row.status === "reserved") return true;
  if (row.status !== "sold" || !row.sold_at) return false;
  const soldAt = Date.parse(row.sold_at);
  return Number.isFinite(soldAt) && now - soldAt <= 30 * 24 * 60 * 60 * 1000;
}

export function publicFilter(now = new Date()) {
  const soldAfter = `"${new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000).toISOString()}"`;
  return `status.eq.active,status.eq.reserved,and(status.eq.sold,sold_at.gt.${soldAfter})`;
}

export function activeFilter() {
  return "status.eq.active";
}

export { linksToCarBusiness, listingMatchesBusiness };

export type BusinessCarAdvertisement = {
  id: string;
  title: string;
  description: string;
  price: number | null;
  imageUrl: string | null;
};

/** Cars already stored as listings. An unlinked row is not copied. */
export async function listingsForCarBusiness(businessId: string) {
  const supabase = await createPublicClient();
  const business = await supabase.from("car_businesses").select("kind").eq("id", businessId).maybeSingle();
  const kind = business.data?.kind;
  const media = "listing_media(media_type, storage_path, position, mime_type)";
  const columns = kind === "rental"
    ? `id, title, description, price_kwd, status, sold_at, categories!inner(slug), ${media}`
    : `id, title, description, price_kwd, status, sold_at, ${media}`;
  let request = supabase
    .from("listings")
    .select(columns)
    .eq("car_business_id", businessId)
    .or(publicFilter());
  if (kind === "rental") request = request.eq("categories.slug", "vehicles-rentals");
  const result = await request.order("created_at", { ascending: false }).limit(200);
  if (result.error) {
    if (/car_business/i.test(result.error.message)) return { listings: [] as BusinessCarAdvertisement[], error: null };
    return { listings: [] as BusinessCarAdvertisement[], error: result.error.message };
  }
  const listings = (Array.isArray(result.data) ? result.data : [])
    .map((row) => mapBusinessCar(row as unknown as Record<string, unknown>))
    .filter((item): item is BusinessCarAdvertisement => item != null);
  return { listings, error: null as string | null };
}

function mapBusinessCar(row: Record<string, unknown>): BusinessCarAdvertisement | null {
  if (!visible(row as { status?: string | null; sold_at?: string | null })) return null;
  const id = text(row.id);
  if (!id) return null;
  const path = firstBusinessCarPhotoPath(row.listing_media);
  return {
    id,
    title: publicBusinessCarText(text(row.title)),
    description: publicBusinessCarText(text(row.description)),
    price: numericPrice(row.price_kwd),
    imageUrl: path ? publicMediaUrl(path, "image", storageBase()) : null,
  };
}

function storageBase() {
  return process.env.NEXT_PUBLIC_SUPABASE_URL ?? "";
}

export function coverFromMedia(media: unknown) {
  const path = coverPath(media);
  return path ? publicMediaUrl(path, "image", storageBase()) : null;
}

function embeddedSlug(value: unknown): string {
  if (Array.isArray(value)) return embeddedSlug(value[0]);
  if (value && typeof value === "object" && "slug" in value) {
    const slug = (value as { slug?: unknown }).slug;
    return typeof slug === "string" ? slug : "";
  }
  return "";
}

function mapCard(row: Record<string, unknown>): ListingCard | null {
  if (!visible(row as { status?: string | null; sold_at?: string | null })) return null;
  const city = (row.cities ?? {}) as NameRow;
  return {
    id: text(row.id),
    title: text(row.title),
    price: numericPrice(row.price_kwd),
    cityEn: text(city.name_en),
    cityAr: text(city.name_ar),
    categorySlug: embeddedSlug(row.categories),
    ownerId: text(row.owner_id) || null,
    imageUrl: coverFromMedia(row.listing_media),
    sold: row.status === "sold",
    status: listingStatus(row.status),
    createdAt: text(row.created_at),
    simulated: row.listing_origin === "simulated",
    inAppChat: row.in_app_chat !== false && row.listing_origin !== "simulated",
    pinned: row.pinned_at != null,
    modelYear: vehicleCardYear(row.attributes),
    mileageText: vehicleCardMileage(row.attributes),
    sellerVerified: embeddedFlag(row.profiles),
    companyVerified: embeddedFlag(row.companies),
  };
}

function embeddedFlag(value: unknown) {
  const row = Array.isArray(value) ? value[0] : value;
  return Boolean(row && typeof row === "object" && (row as { is_verified?: boolean }).is_verified);
}

export { orderPinnedFirst } from "./pinned-order";

function attributeMap(value: unknown) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return {};
  const result: Record<string, string> = {};
  for (const [key, item] of Object.entries(value as Record<string, unknown>)) {
    if (item === null || item === undefined) continue;
    if (typeof item === "string") {
      const text = item.trim();
      if (!text) continue;
      result[key] = text;
      continue;
    }
    if (typeof item === "number" && Number.isFinite(item)) {
      result[key] = String(item);
      continue;
    }
    if (typeof item === "boolean") result[key] = item ? "true" : "false";
  }
  return result;
}

function mapDetail(row: Record<string, unknown>): ListingDetail | null {
  const card = mapCard(row);
  if (!card) return null;
  const profile = (row.profiles ?? {}) as ProfileRow & { avatar_path?: string | null; is_verified?: boolean | null };
  const video = videoPath(row.listing_media);
  const attributes = attributeMap(row.attributes);
  const rawOrigin = (row.attributes as Record<string, unknown> | null)?.origin;
  const origin = attributes.manufacturer_origin
    ? [attributes.manufacturer_origin]
    : Array.isArray(rawOrigin)
      ? rawOrigin.map(text).map((value) => value.trim()).filter(Boolean)
      : [attributes.origin].filter(Boolean);
  return {
    ...card,
    description: text(row.description),
    imageUrls: orderedImages(row.listing_media)
      .map((item) => publicMediaUrl(item.storage_path as string, "image", storageBase()))
      .filter((url): url is string => Boolean(url)),
    videoUrl: video ? publicMediaUrl(video, "video", storageBase()) : null,
    ownerId: text(row.owner_id) || null,
    sellerName: text(profile.display_name) || "ALSOOR",
    sellerAvatar: text(profile.avatar_path) || null,
    sellerVerified: profile.is_verified === true,
    contactPhone: row.contact_phone_published ? text(row.contact_phone) || null : null,
    attributes,
    condition: text(row.condition) || null,
    origin,
    listingNumber: wholeNumber(row.listing_number),
    viewCount: statNumber(row.listing_stats, "view_count"),
    likeCount: statNumber(row.listing_stats, "reaction_up_count") ?? 0,
  };
}

function wholeNumber(value: unknown) {
  if (typeof value === "number" && Number.isFinite(value)) return Math.trunc(value);
  if (typeof value === "string" && value.trim()) {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? Math.trunc(parsed) : null;
  }
  return null;
}

function statNumber(value: unknown, key: string) {
  const source = Array.isArray(value) ? value[0] : value;
  if (!source || typeof source !== "object") return null;
  return wholeNumber((source as Record<string, unknown>)[key]);
}

export const countryIdForCode = cache(async (code: string) => {
  const supabase = createPublicClient();
  const { data } = await supabase
    .from("countries")
    .select("id")
    .eq("code", code)
    .maybeSingle();
  return (data?.id as string | undefined) ?? null;
});

async function publicCards(
  countryCode: string,
  build: (
    supabase: ReturnType<typeof createPublicClient>,
    countryId: string | null,
    columns: string,
  ) => PromiseLike<{ data: unknown[] | null; error: { message: string } | null }>,
) {
  const supabase = createPublicClient();
  const countryId = await countryIdForCode(countryCode);
  let loaded = await build(supabase, countryId, cardColumns);
  if (originMissing(loaded.error)) {
    loaded = await build(supabase, countryId, withoutSampleColumns(cardColumns));
  }
  const { data, error } = loaded;
  if (error) return { listings: [] as ListingCard[], error: error.message };
  return {
    listings: (data ?? [])
      .map((row) => mapCard(row as Record<string, unknown>))
      .filter((row): row is ListingCard => row !== null && row.status === "active" && !row.sold),
    error: null,
  };
}

export async function recommendationPool(countryCode: string) {
  const family = await categoryIdsForRoots(["electronics"]);
  if (family.error) return { listings: [] as ListingCard[], error: family.error };
  if (family.ids.length === 0) return { listings: [] as ListingCard[], error: null };
  const loaded = await publicCards(countryCode, (supabase, countryId, columns) => {
    let query = supabase
      .from("listings")
      .select(columns)
      .or(activeFilter())
      .is("pinned_at", null)
      .in("category_id", family.ids)
      .order("created_at", { ascending: false })
      .limit(24);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
    return query;
  });
  return {
    ...loaded,
    listings: loaded.listings.filter(
      (listing) => !listing.simulated && isElectronicsSlug(listing.categorySlug),
    ),
  };
}

export async function listingsInFamilies(countryCode: string, roots: string[]) {
  const family = await categoryIdsForRoots(roots);
  if (family.error) return { listings: [] as ListingCard[], error: family.error };
  if (family.ids.length === 0) return { listings: [] as ListingCard[], error: null };
  const loaded = await publicCards(countryCode, (supabase, countryId, columns) => {
    let query = supabase
      .from("listings")
      .select(columns)
      .or(activeFilter())
      .in("category_id", family.ids)
      .order("created_at", { ascending: false })
      .limit(16);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
    return query;
  });
  return { ...loaded, listings: loaded.listings.filter((listing) => !listing.simulated) };
}

async function categoryIdsForRoots(roots: string[]) {
  const supabase = createPublicClient();
  const { data, error } = await supabase.from("categories").select("id, slug, parent_id").limit(2000);
  if (error) return { ids: [] as string[], error: error.message };
  const rows = (data ?? []) as { id?: string; slug?: string; parent_id?: string | null }[];
  const bySlug = new Map<string, string>();
  const children = new Map<string, string[]>();
  for (const row of rows) {
    if (!row.id || !row.slug) continue;
    bySlug.set(row.slug, row.id);
    if (!row.parent_id) continue;
    const list = children.get(row.parent_id) ?? [];
    list.push(row.id);
    children.set(row.parent_id, list);
  }
  const ids: string[] = [];
  const stack = roots.flatMap((slug) => {
    const id = bySlug.get(slug);
    return id ? [id] : [];
  });
  const seen = new Set<string>();
  while (stack.length > 0) {
    const id = stack.pop();
    if (!id || seen.has(id)) continue;
    seen.add(id);
    ids.push(id);
    for (const child of children.get(id) ?? []) stack.push(child);
  }
  return { ids, error: null as string | null };
}

export const homeCarouselPageSize = 20;

export type HomeSectionName = "pinned" | "recommended" | "electronics" | "vehicles" | "services";

const homeSectionRoots: Record<Exclude<HomeSectionName, "pinned" | "recommended">, string[]> = {
  electronics: ["electronics"],
  vehicles: ["vehicles"],
  services: ["services", "contracting"],
};

function acceptsHomeSlug(section: HomeSectionName, slug: string) {
  if (!slug) return true;
  if (section === "electronics") return isElectronicsSlug(slug);
  if (section === "vehicles") return isVehicleSlug(slug);
  if (section === "services") return isServicesContractingSlug(slug);
  return true;
}

export type HomeCarouselPage = {
  listings: ListingCard[];
  cursor: HomeCursor | null;
  hasMore: boolean;
  error: string | null;
};

/// One homepage carousel page. The cursor walks every later row; nothing stops at a fixed total.
export async function homeCarouselPage(
  countryCode: string,
  section: HomeSectionName,
  cursor?: HomeCursor | null,
): Promise<HomeCarouselPage> {
  const empty: HomeCarouselPage = { listings: [], cursor: null, hasMore: false, error: null };
  const column = section === "pinned" ? "pinned_at" : "created_at";
  const keyset = homeKeysetFilter(column, cursor);
  if (cursor && !keyset) return { ...empty, error: "cursor" };
  let familyIds: string[] | null = null;
  if (section !== "pinned" && section !== "recommended") {
    const family = await categoryIdsForRoots(homeSectionRoots[section]);
    if (family.error) return { ...empty, error: family.error };
    if (family.ids.length === 0) return { ...empty, error: "connection_failed" };
    familyIds = family.ids;
  }
  const supabase = createPublicClient();
  const countryId = await countryIdForCode(countryCode);
  const build = (columns: string) => {
    const select = section === "pinned" ? `${columns}, pinned_at` : columns;
    let query = supabase.from("listings").select(select).or(activeFilter());
    if (section === "pinned") query = query.not("pinned_at", "is", null);
    else if (section === "recommended") query = query.is("pinned_at", null);
    else query = query.is("pinned_at", null).in("category_id", familyIds ?? []);
    if (keyset) query = query.or(keyset);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
    return query.order(column, { ascending: false }).order("id", { ascending: false }).limit(homeCarouselPageSize);
  };
  let loaded = asRows(await build(cardColumns));
  if (originMissing(loaded.error)) loaded = asRows(await build(withoutSampleColumns(cardColumns)));
  if (loaded.error) return { ...empty, error: loaded.error.message };
  const rows = (loaded.data ?? []) as Record<string, unknown>[];
  const seen = new Set<string>();
  const listings: ListingCard[] = [];
  for (const row of rows) {
    const card = mapCard(row);
    if (!card || card.status !== "active" || card.sold || card.simulated) continue;
    if (!acceptsHomeSlug(section, card.categorySlug)) continue;
    if (!card.id || seen.has(card.id)) continue;
    seen.add(card.id);
    listings.push(card);
  }
  if (rows.length > 0 && listings.length === 0) {
    return { ...empty, error: "connection_failed" };
  }
  const last = rows[rows.length - 1];
  const at = text(last?.[column]);
  const id = text(last?.id);
  const hasMore = rows.length >= homeCarouselPageSize && Boolean(at && id);
  return {
    listings,
    cursor: hasMore ? { at, id } : null,
    hasMore,
    error: null,
  };
}

export async function listingsByIds(ids: string[], { unpinned = false } = {}) {
  const wanted = [...new Set(ids.filter(Boolean))].slice(0, 12);
  if (wanted.length === 0) return { listings: [] as ListingCard[], error: null };
  const loaded = await publicCards("KW", (supabase, _countryId, columns) => {
    let query = supabase.from("listings").select(columns).or(activeFilter()).in("id", wanted);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (unpinned) query = query.is("pinned_at", null);
    return query;
  });
  if (loaded.error) return loaded;
  const byId = new Map(loaded.listings.map((listing) => [listing.id, listing]));
  return {
    listings: wanted.map((id) => byId.get(id)).filter((row): row is ListingCard => Boolean(row)),
    error: null,
  };
}

export async function pinnedListings(countryCode: string) {
  try {
    await createPublicClient().rpc("expire_listing_pins");
  } catch {
    // A missing expiry function must not hide pins already on screen.
  }
  const loaded = await publicCards(countryCode, (supabase, countryId, columns) => {
    let query = supabase
      .from("listings")
      .select(`${columns}, pinned_at`)
      .or(activeFilter())
      .not("pinned_at", "is", null)
      .order("pinned_at", { ascending: false })
      .order("id", { ascending: false })
      .limit(12);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
    return query;
  });
  const seen = new Set<string>();
  return {
    listings: loaded.listings.filter((listing) => listing.id && seen.add(listing.id)),
    error: loaded.error,
  };
}

export async function recommendedListings(countryCode: string) {
  const loaded = await publicCards(countryCode, (supabase, countryId, columns) => {
    let query = supabase
      .from("listings")
      .select(columns)
      .or(publicFilter())
      .order("created_at", { ascending: false })
      .limit(24);
    if (columns.includes("listing_origin")) query = query.neq("listing_origin", "simulated");
    if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
    return query;
  });
  return { ...loaded, listings: loaded.listings.filter((listing) => !listing.simulated) };
}

const sorts = new Set([
  "newest",
  "oldest",
  "price_asc",
  "price_desc",
  "relevance",
  "year_asc",
  "year_desc",
  "mileage_asc",
  "mileage_desc",
]);

export async function searchListings(input: {
  query: string;
  countryCode: string;
  categorySlug?: string;
  sort?: string;
  minPrice?: number | null;
  maxPrice?: number | null;
  attributes?: Record<string, string>;
}) {
  if (input.attributes && Object.keys(input.attributes).length > 0) {
    return categoryListings(input.countryCode, input.categorySlug ?? "", {
      sort: input.sort,
      minPrice: input.minPrice,
      maxPrice: input.maxPrice,
      query: input.query,
      attributes: input.attributes,
    });
  }
  const supabase = await createClient();
  const countryId = await countryIdForCode(input.countryCode);
  let categoryId: string | undefined;
  if (input.categorySlug) {
    const { data } = await supabase
      .from("categories")
      .select("id")
      .eq("slug", input.categorySlug)
      .maybeSingle();
    categoryId = data?.id as string | undefined;
  }
  const sort = sorts.has(input.sort ?? "") ? input.sort : input.query ? "relevance" : "newest";
  const { data, error } = await supabase.rpc("search_listings", {
    p_query: input.query || null,
    p_sort: sort,
    p_limit: 48,
    p_cursor_value: "0",
    p_country_id: countryId,
    p_category_id: categoryId ?? null,
    p_min_price: input.minPrice ?? null,
    p_max_price: input.maxPrice ?? null,
  });
  if (error) return { listings: [] as ListingCard[], error: error.message };
  const ids = (Array.isArray(data) ? data : [])
    .map((row) => text((row as { id?: string }).id))
    .filter(Boolean);
  if (ids.length === 0) return { listings: [] as ListingCard[], error: null };
  let rowsResult = asRows(await supabase.from("listings").select(`${cardColumns}, pinned_at`).in("id", ids));
  if (originMissing(rowsResult.error)) {
    rowsResult = asRows(
      await supabase.from("listings").select(`${withoutSampleColumns(cardColumns)}, pinned_at`).in("id", ids),
    );
  }
  const { data: rows, error: rowError } = rowsResult;
  if (rowError) return { listings: [] as ListingCard[], error: rowError.message };
  const byId = new Map(
    (rows ?? [])
      .map((row) => mapCard(row as Record<string, unknown>))
      .filter((row): row is ListingCard => row !== null)
      .map((row) => [row.id, row]),
  );
  return {
    listings: orderPinnedFirst(
      ids.map((id) => byId.get(id)).filter((row): row is ListingCard => Boolean(row)),
      sort ?? "newest",
    ),
    error: null,
  };
}

async function descendantCategoryIds(
  supabase: Awaited<ReturnType<typeof createClient>>,
  rootId: string,
) {
  const ids = [rootId];
  let frontier = [rootId];
  for (let depth = 0; depth < 4 && frontier.length > 0; depth += 1) {
    const { data, error } = await supabase.from("categories").select("id").in("parent_id", frontier);
    if (error) return { ids, error: error.message };
    const next = (data ?? [])
      .map((row) => (typeof row.id === "string" ? row.id : ""))
      .filter((id) => id.length > 0 && !ids.includes(id));
    ids.push(...next);
    frontier = next;
  }
  return { ids, error: null as string | null };
}

export async function categoryListings(
  countryCode: string,
  slug: string,
  options?: {
    sort?: string;
    minPrice?: number | null;
    maxPrice?: number | null;
    query?: string;
    attributes?: Record<string, string | number | boolean>;
    minimums?: Record<string, number>;
    condition?: string | null;
    year?: number | null;
  },
) {
  const supabase = await createClient();
  const countryId = await countryIdForCode(countryCode);
  let categoryIds: string[] | null = null;
  const grouped = groupedListingSlugs(slug);
  if (grouped) {
    const { data: rows, error: categoryError } = await supabase
      .from("categories")
      .select("id")
      .in("slug", grouped);
    if (categoryError) return { listings: [] as ListingCard[], error: categoryError.message };
    categoryIds = (rows ?? [])
      .map((row) => (typeof row.id === "string" ? row.id : ""))
      .filter((id) => id.length > 0);
    if (categoryIds.length === 0) return { listings: [] as ListingCard[], error: null };
  } else if (slug) {
    const { data: category, error: categoryError } = await supabase
      .from("categories")
      .select("id")
      .eq("slug", slug)
      .maybeSingle();
    if (categoryError) return { listings: [] as ListingCard[], error: categoryError.message };
    if (!category?.id) return { listings: [] as ListingCard[], error: null };
    const descendants = await descendantCategoryIds(supabase, category.id as string);
    if (descendants.error) return { listings: [] as ListingCard[], error: descendants.error };
    categoryIds = descendants.ids;
  }
  const requested = options?.sort ?? "newest";
  const advanced =
    requested === "oldest" ||
    requested === "year_asc" ||
    requested === "year_desc" ||
    requested === "mileage_asc" ||
    requested === "mileage_desc";
  if (advanced && categoryIds && categoryIds.length > 0) {
    // Prefer numeric RPC sorts when the migration is applied; fall back below.
    const sort = sorts.has(requested) ? requested : "newest";
    const { data: rpcRows, error: rpcError } = await supabase.rpc("search_listings", {
      p_query: options?.query?.trim() ? options.query : null,
      p_sort: sort,
      p_limit: 48,
      p_cursor_value: "0",
      p_country_id: countryId,
      p_category_id: categoryIds[0],
      p_min_price: options?.minPrice ?? null,
      p_max_price: options?.maxPrice ?? null,
    });
    if (!rpcError) {
      const ids = (Array.isArray(rpcRows) ? rpcRows : [])
        .map((row) => {
          const id = (row as { id?: string }).id;
          return typeof id === "string" ? id : "";
        })
        .filter(Boolean);
      if (ids.length > 0) {
        let rowsResult = asRows(
          await supabase.from("listings").select(`${cardColumns}, pinned_at`).in("id", ids),
        );
        if (originMissing(rowsResult.error)) {
          rowsResult = asRows(
            await supabase
              .from("listings")
              .select(`${withoutSampleColumns(cardColumns)}, pinned_at`)
              .in("id", ids),
          );
        }
        const { data: rows, error: rowError } = rowsResult;
        if (!rowError) {
          const byId = new Map(
            (rows ?? [])
              .map((row) => mapCard(row as Record<string, unknown>))
              .filter((row): row is ListingCard => row !== null)
              .map((row) => [row.id, row] as const),
          );
          return {
            listings: orderPinnedFirst(
              ids.map((id) => byId.get(id)).filter((row): row is ListingCard => Boolean(row)),
              sort,
            ),
            error: null,
          };
        }
      }
    }
  }
  // Text JSON year/mileage order is the graceful fallback until the numeric RPC
  // migration is applied. Missing values still trail via nullsFirst: false.
  const sortColumn =
    requested === "price_asc" || requested === "price_desc"
      ? "price_kwd"
      : requested === "year_asc" || requested === "year_desc"
        ? "attributes->>year"
        : requested === "mileage_asc" || requested === "mileage_desc"
          ? "attributes->>mileage_km"
          : "created_at";
  const ascending =
    requested === "oldest" ||
    requested === "price_asc" ||
    requested === "year_asc" ||
    requested === "mileage_asc";
  let query = supabase
    .from("listings")
    .select(`${cardColumns}, pinned_at`)
    .or(publicFilter())
    .order("pinned_at", { ascending: false, nullsFirst: false })
    .order(sortColumn, { ascending, nullsFirst: false })
    .order("id", { ascending })
    .limit(48);
  if (categoryIds) query = query.in("category_id", categoryIds);
  if (countryId) query = query.or(`country_id.eq.${countryId},country_id.is.null`);
  if (typeof options?.minPrice === "number") query = query.gte("price_kwd", options.minPrice);
  if (typeof options?.maxPrice === "number") query = query.lte("price_kwd", options.maxPrice);
  if (options?.condition) query = query.eq("condition", options.condition);
  const attributeMatch: Record<string, string | number | boolean> = {
    ...vehicleAttributeQuery(
      Object.fromEntries(
        Object.entries(options?.attributes ?? {}).filter((entry): entry is [string, string] => typeof entry[1] === "string"),
      ),
      options?.year,
    ),
  };
  for (const [key, value] of Object.entries(options?.attributes ?? {})) {
    if (typeof value === "boolean" || typeof value === "number") attributeMatch[key] = value;
  }
  if (Object.keys(attributeMatch).length > 0) query = query.contains("attributes", attributeMatch);
  for (const [key, value] of Object.entries(options?.minimums ?? {})) {
    query = query.filter(`attributes->${key}`, "gte", value);
  }
  const text = options?.query?.trim().replace(/[%_,"]/g, "");
  if (text) query = query.or(`title.ilike."%${text}%",description.ilike."%${text}%"`);
  let result = asRows(await query);
  if (originMissing(result.error)) {
    let fallback = supabase
      .from("listings")
      .select(`${withoutSampleColumns(cardColumns)}, pinned_at`)
      .or(publicFilter())
      .order("pinned_at", { ascending: false, nullsFirst: false })
      .order(sortColumn, { ascending, nullsFirst: false })
      .order("id", { ascending })
      .limit(48);
    if (categoryIds) fallback = fallback.in("category_id", categoryIds);
    if (countryId) fallback = fallback.or(`country_id.eq.${countryId},country_id.is.null`);
    if (typeof options?.minPrice === "number") fallback = fallback.gte("price_kwd", options.minPrice);
    if (typeof options?.maxPrice === "number") fallback = fallback.lte("price_kwd", options.maxPrice);
    if (options?.condition) fallback = fallback.eq("condition", options.condition);
    if (Object.keys(attributeMatch).length > 0) fallback = fallback.contains("attributes", attributeMatch);
    for (const [key, value] of Object.entries(options?.minimums ?? {})) {
      fallback = fallback.filter(`attributes->${key}`, "gte", value);
    }
    if (text) fallback = fallback.or(`title.ilike."%${text}%",description.ilike."%${text}%"`);
    result = asRows(await fallback);
  }
  const { data, error } = result;
  if (error) return { listings: [] as ListingCard[], error: error.message };
  return {
    listings: orderPinnedFirst(
      (data ?? [])
        .map((row) => mapCard(row as Record<string, unknown>))
        .filter((row): row is ListingCard => row !== null),
      requested,
    ),
    error: null,
  };
}

export async function categoryRecord(slug: string) {
  const supabase = await createClient();
  const { data } = await supabase
    .from("categories")
    .select("slug, name_en, name_ar")
    .eq("slug", slug)
    .eq("is_active", true)
    .maybeSingle();
  if (typeof data?.slug !== "string") return null;
  return {
    slug: data.slug,
    en: typeof data.name_en === "string" ? data.name_en : data.slug,
    ar: typeof data.name_ar === "string" ? data.name_ar : data.slug,
  };
}

export async function childCategories(slug: string) {
  const supabase = await createClient();
  const { data: category } = await supabase
    .from("categories")
    .select("id")
    .eq("slug", slug)
    .maybeSingle();
  if (!category?.id) return [] as { slug: string; en: string; ar: string }[];
  const { data } = await supabase
    .from("categories")
    .select("slug, name_en, name_ar")
    .eq("parent_id", category.id)
    .eq("is_active", true)
    .order("sort_order");
  return (data ?? []).flatMap((row) => {
    const slugValue = typeof row.slug === "string" ? row.slug : "";
    const en = typeof row.name_en === "string" ? row.name_en : "";
    const ar = typeof row.name_ar === "string" ? row.name_ar : "";
    return slugValue && en && ar ? [{ slug: slugValue, en, ar }] : [];
  });
}

export async function listingById(id: string) {
  const supabase = await createClient();
  const first = await supabase.from("listings").select(detailColumns).eq("id", id).maybeSingle();
  const result = originMissing(first.error)
    ? await supabase.from("listings").select(withoutSampleColumns(detailColumns)).eq("id", id).maybeSingle()
    : first;
  if (result.error) throw new Error(result.error.message);
  if (!result.data || typeof result.data !== "object") return null;
  return mapDetail(result.data as Record<string, unknown>);
}

export async function sellerListings(ownerId: string) {
  const supabase = await createClient();
  const { data: profile } = await supabase
    .from("profiles")
    .select("display_name, bio, avatar_path, is_verified, user_number")
    .eq("id", ownerId)
    .maybeSingle();
  let listed = asRows(await supabase
    .from("listings")
    .select(cardColumns)
    .or(publicFilter())
    .eq("owner_id", ownerId)
    .order("created_at", { ascending: false })
    .limit(48));
  if (originMissing(listed.error)) {
    listed = asRows(await supabase
      .from("listings")
      .select(withoutSampleColumns(cardColumns))
      .or(publicFilter())
      .eq("owner_id", ownerId)
      .order("created_at", { ascending: false })
      .limit(48));
  }
  const { data } = listed;
  return {
    name: text(profile?.display_name) || "ALSOOR",
    bio: text(profile?.bio),
    avatarPath: text(profile?.avatar_path) || null,
    verified: profile?.is_verified === true,
    userNumber: profile?.user_number ?? null,
    found: Boolean(profile),
    listings: (data ?? []).map((row) => mapCard(row as Record<string, unknown>)).filter((row): row is ListingCard => row !== null),
  };
}
