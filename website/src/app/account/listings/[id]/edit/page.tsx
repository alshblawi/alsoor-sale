import { notFound } from "next/navigation";
import { EditListingForm } from "@/components/edit-listing-form";
import { numericPrice } from "@/lib/format";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function EditListingPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const supabase = await createClient();
  const { data } = await supabase
    .from("listings")
    .select("title, description, price_kwd, contact_phone, attributes, categories(slug)")
    .eq("id", id)
    .maybeSingle();
  if (!data) notFound();
  const category = data.categories as { slug?: string } | { slug?: string }[] | null;
  const categorySlug = Array.isArray(category) ? category[0]?.slug ?? "" : category?.slug ?? "";
  const stored = data.attributes && typeof data.attributes === "object" ? data.attributes as Record<string, unknown> : {};
  const attributes = Object.fromEntries(Object.entries(stored).map(([key, value]) => [key, String(value ?? "")]));
  const { locale } = await requestPreferences();
  return (
    <EditListingForm
      locale={locale}
      id={id}
      title={(data.title as string) ?? ""}
      description={(data.description as string) ?? ""}
      price={numericPrice(data.price_kwd)}
      phone={(data.contact_phone as string) ?? ""}
      categorySlug={categorySlug}
      attributes={attributes}
    />
  );
}
