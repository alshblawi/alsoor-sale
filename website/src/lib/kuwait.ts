import type { SupabaseClient } from "@supabase/supabase-js";

/// Kuwait is the only country new public records may use.
/// Existing rows are left unchanged.
export async function kuwaitCountryId(supabase: SupabaseClient) {
  const { data } = await supabase.from("countries").select("id").eq("code", "KW").limit(1).maybeSingle();
  return (data?.id as string | undefined) ?? null;
}

/// An 8-digit national number, with or without +965, becomes E.164.
/// Any other value is rejected so a dial-code menu is not required.
export function kuwaitPhone(value: string) {
  const trimmed = value.trim();
  const digits = trimmed.replace(/\D/g, "");
  if (digits.length === 8) return `+965${digits}`;
  if (digits.length === 11 && digits.startsWith("965")) return `+${digits}`;
  return null;
}
