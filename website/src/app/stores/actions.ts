"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { publicHttpsUrl } from "@/lib/store-website";
import { createClient } from "@/lib/supabase/server";

export async function placeStoreOrder() {
  redirect("/categories/digital-stores");
}

export async function saveStoreBranding() {
  redirect("/account");
}

export async function setStoreOrderStatus() {
  redirect("/account");
}

export async function provisionStore() {
  redirect("/account/store/admin");
}

export async function setAdminStoreType() {
  redirect("/account/store/admin");
}

export async function setAdminStoreStatus() {
  redirect("/account/store/admin");
}

export async function saveStoreProduct() {
  redirect("/account");
}

export async function saveStoreOffer() {
  redirect("/account");
}

const logoTypes = new Set(["image/jpeg", "image/png", "image/webp"]);

export type StoreSaveState = { error?: string; logoPath?: string } | null;

export async function saveExternalStore(
  _previous: StoreSaveState,
  formData: FormData,
): Promise<StoreSaveState> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect("/auth/sign-in?next=/account/store/admin");
  const allowed = await supabase.rpc("admin_directory_access");
  if (allowed.error || allowed.data !== true) {
    return { error: "admin_required" };
  }

  const name = String(formData.get("name") ?? "").trim();
  const website = publicHttpsUrl(String(formData.get("website") ?? ""));
  const published = formData.get("published") === "published";
  const orderText = String(formData.get("display_order") ?? "").trim();
  const displayOrder = orderText === "" ? 0 : Number(orderText);
  const existingId = String(formData.get("id") ?? "").trim();
  const existingLogo = String(formData.get("logo_path") ?? "").trim();
  const creating = formData.get("mode") !== "edit";
  if (name.length < 2 || name.length > 80) return { error: "store_name", logoPath: existingLogo };
  if (!website) return { error: "invalid_store_website", logoPath: existingLogo };
  if (!Number.isInteger(displayOrder) || displayOrder < 0) {
    return { error: "store_order", logoPath: existingLogo };
  }

  const id = existingId || crypto.randomUUID();
  let logo = existingLogo;
  const file = formData.get("logo");
  if (file instanceof File && file.size > 0) {
    if (!logoTypes.has(file.type) || file.size > 8 * 1024 * 1024) {
      return { error: "store_logo", logoPath: existingLogo };
    }
    const ext = file.type === "image/png" ? "png" : file.type === "image/webp" ? "webp" : "jpg";
    logo = `${id}/logo-${Date.now()}.${ext}`;
    const uploaded = await supabase.storage.from("store-images").upload(logo, file, {
      contentType: file.type,
      upsert: false,
    });
    if (uploaded.error) return { error: uploaded.error.message, logoPath: existingLogo };
  }
  if (!logo) return { error: "store_logo", logoPath: existingLogo };

  const saved = await supabase.rpc("admin_save_external_store", {
    p_id: id,
    p_name: name,
    p_url: website,
    p_logo: logo,
    p_published: published,
    p_order: displayOrder,
  });
  if (saved.error) return { error: saved.error.message, logoPath: logo };
  redirect(`/account/store/admin?notice=${creating ? "created" : "updated"}`);
}

export async function setExternalStoreVisibility(formData: FormData) {
  const supabase = await createClient();
  const allowed = await supabase.rpc("admin_directory_access");
  if (allowed.error || allowed.data !== true) redirect("/account");
  const id = String(formData.get("id") ?? "").trim();
  const saved = await supabase.rpc("admin_save_external_store", {
    p_id: id,
    p_name: String(formData.get("name") ?? ""),
    p_url: String(formData.get("website") ?? ""),
    p_logo: String(formData.get("logo_path") ?? ""),
    p_published: formData.get("published") === "published",
    p_order: Number(formData.get("display_order") ?? 0),
  });
  const filter = String(formData.get("filter") ?? "");
  const filterQuery = filter === "published" || filter === "hidden" ? `&filter=${filter}` : "";
  redirect(
    `/account/store/admin?${saved.error ? `error=${encodeURIComponent(saved.error.message)}` : "notice=updated"}${filterQuery}`,
  );
}

export async function setStorePosition(formData: FormData) {
  const supabase = await createClient();
  const allowed = await supabase.rpc("admin_directory_access");
  if (allowed.error || allowed.data !== true) redirect("/account");
  const position = Number(formData.get("position"));
  const saved = await supabase.rpc("admin_set_store_position", {
    p_id: String(formData.get("id") ?? ""),
    p_position: position,
  });
  revalidatePath("/categories/digital-stores");
  revalidatePath("/account/store/admin");
  redirect(
    `/account/store/admin/order?${saved.error ? `error=${encodeURIComponent(saved.error.message)}` : "notice=updated"}`,
  );
}

export async function retireExternalStore(formData: FormData) {
  const supabase = await createClient();
  const allowed = await supabase.rpc("admin_directory_access");
  if (allowed.error || allowed.data !== true) redirect("/account");
  const retired = await supabase.rpc("admin_retire_external_store", {
    p_id: String(formData.get("id") ?? ""),
  });
  redirect(
    `/account/store/admin?${retired.error ? `error=${encodeURIComponent(retired.error.message)}` : "notice=saved"}`,
  );
}
