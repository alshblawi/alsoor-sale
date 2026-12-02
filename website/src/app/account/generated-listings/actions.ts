"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { simulatedSampleCount } from "@/lib/simulated-admin";

function codeOf(message: string) {
  const codes = [
    "contact_pool_empty",
    "contact_not_owned",
    "invalid_category",
    "not_simulated_listing",
    "invalid_selection",
    "admin_required",
    "country_required",
    "invalid_attributes",
  ];
  return codes.find((code) => message.includes(code)) ?? (
    message.includes("Could not find the function") || message.includes("PGRST202")
      ? "migration_required"
      : "failed"
  );
}

async function adminClient() {
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("current_user_is_admin");
  if (error || data !== true) redirect("/account");
  return supabase;
}

function back(input: { category?: string; q?: string; notice?: string; error?: string }) {
  const params = new URLSearchParams();
  if (input.category) params.set("category", input.category);
  if (input.q) params.set("q", input.q);
  if (input.notice) params.set("notice", input.notice);
  if (input.error) params.set("error", input.error);
  redirect(`/account/generated-listings?${params.toString()}`);
}

export async function authorizeSampleContact(formData: FormData) {
  const category = String(formData.get("category") ?? "");
  const q = String(formData.get("q") ?? "");
  const supabase = await adminClient();
  const { error } = await supabase.rpc("admin_authorize_own_contact");
  if (error) back({ category, q, error: codeOf(error.message) });
  back({ category, q, notice: "authorized" });
}

export async function generateNextSampleBatch() {
  return { error: "generation_disabled" as const, done: true, created: 0, remainingCategories: 0 };
}

export async function generateSampleListings() {
  redirect("/account");
}

export async function deleteSampleListings(formData: FormData) {
  const category = String(formData.get("category") ?? "");
  const q = String(formData.get("q") ?? "");
  const ids = formData.getAll("id").map((value) => String(value)).filter(Boolean);
  if (ids.length === 0 || ids.length > simulatedSampleCount) back({ category, q, error: "invalid_selection" });
  const supabase = await adminClient();
  let deleted = 0;
  for (let start = 0; start < ids.length; start += 100) {
    const { data, error } = await supabase.rpc("admin_delete_simulated_listings", {
      p_ids: ids.slice(start, start + 100),
    });
    if (error) back({ category, q, error: codeOf(error.message) });
    deleted += Number((data as { deleted?: number } | null)?.deleted ?? 0);
  }
  back({ category, q, notice: `deleted:${deleted}` });
}

export async function deleteAllSampleListings(formData: FormData) {
  const category = String(formData.get("category") ?? "");
  const q = String(formData.get("q") ?? "");
  const supabase = await adminClient();
  let deleted = 0;
  let remaining = 1;
  for (let attempt = 0; attempt < 90 && remaining > 0; attempt += 1) {
    const { data, error } = await supabase.rpc("admin_delete_all_simulated_listings", {
      p_category: category || null,
    });
    if (error) back({ category, q, error: codeOf(error.message) });
    const row = data as { deleted?: number; remaining?: number } | null;
    const batch = Number(row?.deleted ?? 0);
    remaining = Number(row?.remaining ?? 0);
    if (batch === 0 && remaining > 0) back({ category, q, error: "failed" });
    deleted += batch;
  }
  back({ category, q, notice: `deleted:${deleted}` });
}
