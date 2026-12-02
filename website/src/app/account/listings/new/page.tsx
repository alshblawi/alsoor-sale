import { ListingForm } from "@/components/listing-form";
import { ownCarBusiness } from "@/lib/car-businesses";
import { requestPreferences } from "@/lib/preferences";
import { createClient, createPublicClient } from "@/lib/supabase/server";

export default async function NewListingPage() {
  const supabase = await createClient();
  const catalog = createPublicClient();
  const [countries, cities, attributes] = await Promise.all([
    catalog.from("countries").select("id, name_ar, name_en, code").eq("is_active", true).order("sort_order"),
    catalog.from("cities").select("id, country_id, name_ar, name_en").eq("is_active", true).order("sort_order"),
    supabase.from("category_attributes").select("key, label_ar, label_en, is_required, categories!inner(slug)").eq("is_active", true),
  ]);
  const kuwait = (countries.data ?? []).find((country) => String(country.code ?? "").trim().toUpperCase() === "KW");
  const countryId = (kuwait?.id as string | undefined) ?? "";
  const { locale } = await requestPreferences();
  const business = await ownCarBusiness();
  return (
    <ListingForm
      locale={locale}
      businessKind={business?.kind ?? null}
      countryId={countryId}
      cities={(cities.data ?? []).filter((city) => city.country_id === countryId).map((city) => ({
        id: city.id as string,
        country_id: city.country_id as string,
        name_ar: city.name_ar as string,
        name_en: city.name_en as string,
      }))}
      attributes={(attributes.data ?? []).map((attribute) => {
        const category = attribute.categories as { slug?: string } | { slug?: string }[] | null;
        const slug = Array.isArray(category) ? category[0]?.slug : category?.slug;
        return {
          key: attribute.key as string,
          label_ar: attribute.label_ar as string,
          label_en: attribute.label_en as string,
          is_required: Boolean(attribute.is_required),
          category_slug: slug ?? "",
        };
      })}
    />
  );
}
