import type { HomeBanner } from "./banner-types";
import { countryIdForCode } from "./listings";
import { createPublicClient } from "./supabase/server";
import type { Locale } from "./i18n";

export type { HomeBanner };

function bannerImageUrl(path: string) {
  const base = process.env.NEXT_PUBLIC_SUPABASE_URL?.replace(/\/$/, "") ?? "";
  const clean = path.trim().replace(/^\/+/, "").replace(/^banner-images\//, "");
  if (!base || !clean || clean.includes("..")) return null;
  const encoded = clean
    .split("/")
    .filter(Boolean)
    .map((part) => encodeURIComponent(part))
    .join("/");
  return `${base}/storage/v1/object/public/banner-images/${encoded}`;
}

function destination(linkType: string, linkValue: string) {
  if (linkType === "url" && linkValue.startsWith("https://")) return linkValue;
  if (linkType === "listing" && /^[0-9a-f-]{36}$/i.test(linkValue)) return `/listings/${linkValue}`;
  return null;
}

export async function loadHomeBanners(countryCode: string, locale: Locale): Promise<HomeBanner[]> {
  try {
    const supabase = createPublicClient();
    const countryId = await countryIdForCode(countryCode);
    const { data, error } = await supabase.rpc("get_banners", {
      p_placement: "home_inline",
      p_country_id: countryId,
      p_language: locale,
    });
    if (error || !Array.isArray(data)) return [];
    const banners: HomeBanner[] = [];
    for (const row of data) {
      if (!row || typeof row !== "object") continue;
      const record = row as Record<string, unknown>;
      const english = typeof record.image_path_en === "string" ? record.image_path_en : "";
      const arabic = typeof record.image_path_ar === "string" ? record.image_path_ar : "";
      const path = locale === "ar" && arabic.trim() ? arabic : english;
      const imageUrl = bannerImageUrl(path);
      const id = typeof record.id === "string" ? record.id : "";
      if (!id || !imageUrl) continue;
      const linkType = typeof record.link_type === "string" ? record.link_type : "none";
      const linkValue = typeof record.link_value === "string" ? record.link_value : "";
      const altSource = locale === "ar" ? record.alt_text_ar : record.alt_text_en;
      const title = typeof record.title === "string" ? record.title.trim() : "";
      banners.push({
        id,
        title,
        imageUrl,
        href: destination(linkType, linkValue),
        alt: typeof altSource === "string" && altSource.trim() ? altSource.trim() : title,
      });
    }
    return banners;
  } catch {
    return [];
  }
}
