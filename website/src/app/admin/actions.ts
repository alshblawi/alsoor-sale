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
