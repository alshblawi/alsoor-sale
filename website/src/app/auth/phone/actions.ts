"use server";

import { createClient as createIsolatedClient } from "@supabase/supabase-js";
import { cookies } from "next/headers";
import { toEnglishDigits } from "@/lib/digits";
import { kuwaitCountryId } from "@/lib/kuwait";
import { publicRedirect } from "@/lib/public-redirect";
import { postLoginPath } from "@/lib/site";
import { createClient } from "@/lib/supabase/server";

const resetCookie = "alsoor-phone-recovery";
const cookieOptions = { path: "/auth/phone", httpOnly: true, secure: process.env.NODE_ENV === "production", sameSite: "strict" as const };
type Stage = "sign-in" | "register" | "recover" | "verify-registration" | "verify-recovery" | "new-password" | "link" | "verify-link";
type State = { stage?: Stage; phone?: string; error?: boolean; resent?: boolean };

export async function phoneAuthAction(_previous: State, form: FormData): Promise<State> {
  const stage = String(form.get("stage")) as Stage;
  const raw = toEnglishDigits(String(form.get("phone") ?? "")).trim().replace(/[ ()-]/g, "");
  const national = raw.replace(/^(?:\+965|00965|965)(?=\d{8}$)/, "");
  const phone = /^(?:41\d{6}|[569]\d{7})$/.test(national) ? `+965${national}` : "";
  const password = String(form.get("password") ?? "");
  const token = toEnglishDigits(String(form.get("token") ?? "")).trim();
  const resend = form.get("intent") === "resend";
  const fail = { stage, phone, error: true };
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH !== "true" || !phone) return fail;
  if ((stage === "register" || stage === "new-password") &&
      (password.length !== 8 || !/^[0-9]{8}$/.test(password))) return fail;
  if (!resend && (stage === "verify-registration" || stage === "verify-recovery" || stage === "verify-link") && !/^\d{6}$/.test(token)) return fail;

  const supabase = await createClient();
  const store = await cookies();
  const isolated = () => createIsolatedClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL ?? "",
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? "",
    { auth: { autoRefreshToken: false, persistSession: false, detectSessionInUrl: false } },
  );

  if (stage === "link" || stage === "verify-link") {
    const { data: { user } } = await supabase.auth.getUser();
    if (!user || user.phone_confirmed_at) return fail;
    if (stage === "link") {
      const { error } = await supabase.auth.updateUser({ phone });
      return error ? fail : { stage: "verify-link", phone };
    }
    if (resend) {
      const { error } = await supabase.auth.resend({ type: "phone_change", phone });
      return error ? fail : { stage, phone, resent: true };
    }
    const { data, error } = await supabase.auth.verifyOtp({ phone, token, type: "phone_change" });
    if (error || data.user?.id !== user.id) return fail;
    await publicRedirect("/settings?saved=phone");
  }

  switch (stage) {
    case "sign-in": {
      const { error } = await supabase.auth.signInWithPassword({ phone, password });
      if (error) return fail;
      break;
    }
    case "register": {
      const name = String(form.get("name") ?? "").trim();
      if (!name || name.length > 120 || form.get("legal") !== "on") return fail;
      const client = isolated();
      const countryId = await kuwaitCountryId(client);
      if (!countryId) return fail;
      const { data, error } = await client.auth.signUp({
        phone, password, options: { data: {
          display_name: name,
          full_name: name,
          preferred_language: form.get("locale") === "en" ? "en" : "ar",
          account_type: "personal",
          country_id: countryId,
          registration_source: "alsoor_app",
          legal_consent: true,
          legal_terms_version: "2026-11-07",
          legal_privacy_version: "2026-11-07",
        } },
      });
      return error || data.session ? fail : { stage: "verify-registration", phone };
    }
    case "recover": {
      store.set(resetCookie, "", { ...cookieOptions, maxAge: 0 });
      const { error } = await isolated().auth.signInWithOtp({ phone, options: { shouldCreateUser: false } });
      // Use the same screen for unknown accounts.
      if (error && !["user_not_found", "signup_disabled", "otp_disabled"].includes(error.code ?? "")) return fail;
      return { stage: "verify-recovery", phone };
    }
    case "verify-registration": {
      if (resend) {
        const { error } = await isolated().auth.resend({ type: "sms", phone });
        return error ? fail : { stage, phone, resent: true };
      }
      const { data, error } = await supabase.auth.verifyOtp({ phone, token, type: "sms" });
      if (error || !data.session) return fail;
      break;
    }
    case "verify-recovery": {
      if (resend) {
        const { error } = await isolated().auth.signInWithOtp({ phone, options: { shouldCreateUser: false } });
        return error ? fail : { stage, phone, resent: true };
      }
      const { data, error } = await isolated().auth.verifyOtp({ phone, token, type: "sms" });
      if (error || !data.session) return fail;
      store.set(resetCookie, data.session.refresh_token, { ...cookieOptions, maxAge: 600 });
      return { stage: "new-password", phone };
    }
    case "new-password": {
      const reset = store.get(resetCookie)?.value;
      if (!reset) return { stage: "recover", phone, error: true };
      const isolatedAuth = isolated().auth;
      const { data, error } = await isolatedAuth.refreshSession({ refresh_token: reset });
      if (error || !data.session || !data.user || `+${data.user.phone?.replace(/^\+/, "")}` !== phone) {
        store.set(resetCookie, "", { ...cookieOptions, maxAge: 0 });
        return { stage: "recover", phone, error: true };
      }
      const updated = await isolatedAuth.updateUser({ password });
      if (updated.error) {
        store.set(resetCookie, data.session.refresh_token, { ...cookieOptions, maxAge: 600 });
        return fail;
      }
      store.set(resetCookie, "", { ...cookieOptions, maxAge: 0 });
      const signedIn = await supabase.auth.signInWithPassword({ phone, password });
      if (signedIn.error) return { stage: "sign-in", phone, error: true };
      break;
    }
    default:
      return { stage: "sign-in", error: true };
  }
  await publicRedirect(postLoginPath(String(form.get("next") ?? "")));
  return {};
}
