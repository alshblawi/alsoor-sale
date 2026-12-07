"use server";

import { redirect } from "next/navigation";
import { requireAdmin } from "./access";

export async function updateAdminRecord(form: FormData) {
  const { client, user } = await requireAdmin();
  const id = String(form.get("id") ?? "");
  const section = String(form.get("section") ?? "");
  const operation = String(form.get("operation") ?? "");
  const reason = String(form.get("reason") ?? "").trim().slice(0, 1000);
  const query = String(form.get("q") ?? "").trim().slice(0, 100);
  const destination = new URLSearchParams({ section, q: query });
  if (section === "banners" && form.get("bannerView") === "ended" && operation !== "activate") destination.set("bannerView", "ended");
  const finish = (status: "saved" | "error"): never => {
    destination.set("result", status);
    redirect(`/admin?${destination}`);
  };

  if (!/^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(id)) finish("error");

  let error;
  if (section === "listings" && (operation === "pin" || operation === "unpin")) {
    ({ error } = await client.rpc("admin_set_listing_pin", {
      p_listing_id: id, p_pinned: operation === "pin",
    }));
  } else if (section === "banners" && operation === "delete" && form.get("confirm") === "yes") {
    ({ error } = await client.from("banners").delete().eq("id", id).select("id").single());
  } else if (section === "banners" && operation === "renew") {
    const days = bannerDays(form);
    if (!days) return finish("error");
    const { data, error: lookupError } = await client.from("banners")
      .select("starts_at,ends_at,updated_at,is_active").eq("id", id).single();
    if (lookupError || !data) return finish("error");
    const now = Date.now();
    const activeEnd = data.is_active && Date.parse(data.starts_at) <= now ? Date.parse(data.ends_at) : now;
    ({ error } = await client.from("banners")
      .update({ is_active: true, starts_at: new Date(Math.min(Date.parse(data.starts_at), now)).toISOString(), ends_at: bannerEnd(Math.max(now, activeEnd), days) })
      .eq("id", id).eq("updated_at", data.updated_at).select("id").single());
  } else if (section === "banners" && (operation === "activate" || operation === "deactivate")) {
    const result = await client.from("banners")
      .update({ is_active: operation === "activate" })
      .eq("id", id).select("id").single();
    error = result.error;
  } else if (section === "users" && operation === "restore" && id !== user.id && reason) {
    ({ error } = await client.rpc("admin_set_user_status", {
      p_user_id: id, p_status: "active", p_reason: reason,
    }));
  } else {
    finish("error");
  }

  finish(error ? "error" : "saved");
}

export async function createAdminBanner(form: FormData) {
  const { client, user } = await requireAdmin();
  const finish = (status: "saved" | "error"): never => redirect("/admin?section=banners&result=" + status);
  const title = String(form.get("title") ?? "").trim();
  const placement = String(form.get("placement") ?? "");
  const image = form.get("image");
  const days = bannerDays(form);
  const extensions: Record<string, string> = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" };

  if (!title || title.length > 120 || !days || !["home_inline", "categories_top"].includes(placement) ||
    !(image instanceof File) || !image.size || image.size > 5 * 1024 * 1024 || !extensions[image.type]) {
    return finish("error");
  }

  const now = Date.now();
  const path = placement + "/" + crypto.randomUUID() + "." + extensions[image.type];
  const storage = client.storage.from("banner-images");
  const uploaded = await storage.upload(path, image, { contentType: image.type });
  if (uploaded.error) finish("error");
  const inserted = await client.from("banners").insert({
    title, placement, image_path_ar: path, image_path_en: path, is_active: true,
    created_by: user.id, starts_at: new Date(now).toISOString(), ends_at: bannerEnd(now, days),
  });
  if (inserted.error) {
    if (inserted.status >= 400 && inserted.status < 500) await storage.remove([path]);
    finish("error");
  }
  finish("saved");
}

function bannerDays(form: FormData) {
  const days = Number(form.get("days"));
  return Number.isInteger(days) && days >= 1 && days <= 365 ? days : null;
}

function bannerEnd(start: number, days: number) {
  return new Date(start + days * 86_400_000).toISOString();
}

export async function sendAdminAnnouncement(form: FormData) {
  const { client } = await requireAdmin();
  const title = String(form.get("title") ?? "").trim();
  const body = String(form.get("body") ?? "").trim();
  if (!title || title.length > 200 || !body || body.length > 1000) {
    redirect("/admin?section=notifications&result=error");
  }
  const { error } = await client.rpc("admin_publish_announcement", {
    p_title_ar: title, p_title_en: title, p_body_ar: body, p_body_en: body,
  });
  redirect("/admin?section=notifications&result=" + (error ? "error" : "saved"));
}
