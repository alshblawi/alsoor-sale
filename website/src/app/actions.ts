"use server";

import { revalidatePath } from "next/cache";
import { cookies } from "next/headers";
import { confirmAttempt, confirmationFailure, signInDecision, signupOtpCode, signupOtpFailure, verifiedLocation } from "@/lib/auth-flow";
import { notificationGroups } from "@/lib/notification-preferences";
import { digitsOnly } from "@/lib/digits";
import { kuwaitCountryId, kuwaitPhone } from "@/lib/kuwait";
import { CATEGORIES } from "@/lib/categories";
import { attributeFilter, subcategoriesOf } from "@/lib/market-catalog";
import { publicRedirect as go } from "@/lib/public-redirect";
import { CONFIRM_URL, postLoginPath, safeInternalPath } from "@/lib/site";
import { subcategoryListingTitle } from "@/lib/image-only-listings";
import { listingMatchesBusiness, linksToCarBusiness } from "@/lib/car-business-match";
import { businessCarCategorySlug, businessCarDraftIssue, businessCarFailureCode, businessCarImageIssue, businessCarInsert, businessCarUpdate } from "@/lib/business-car-listing";
import { carBusinessDirectoryPath, isCarBusinessKind } from "@/lib/car-businesses";
import { carBusinessDatabaseError, carBusinessEditPatch, isDuplicateCarBusinessError, normalizeBusinessPhone, unfinishedCarBusinessName } from "@/lib/car-business-ownership";
import { listingImageCountIssue, listingVideoDurationIssue, readContainerDurationSeconds } from "@/lib/listing-media";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

function cookieOptions() {
  return { path: "/", maxAge: 60 * 60 * 24 * 365, sameSite: "lax" as const };
}

function safeNext(value: FormDataEntryValue | null) {
  return safeInternalPath(value, "/");
}

function withLocale(next: string, locale: "ar" | "en") {
  const [pathname, query = ""] = safeNext(next).split("?");
  const stripped = pathname === "/en" ? "/" : pathname.startsWith("/en/") ? pathname.slice(3) || "/" : pathname;
  const params = new URLSearchParams(query);
  params.delete("lang");
  if (locale === "en") params.set("lang", "en");
  const qs = params.toString();
  return qs ? `${stripped}?${qs}` : stripped;
}

export async function setTheme(formData: FormData) {
  const requested = String(formData.get("theme") ?? "");
  const theme = requested === "dark" || requested === "system" ? requested : "light";
  const store = await cookies();
  store.set("alsoor-theme", theme, cookieOptions());
  await go(safeNext(formData.get("next")));
}

export async function saveWebsiteSettings(formData: FormData) {
  const locale = formData.get("locale") === "en" ? "en" : "ar";
  const requested = String(formData.get("theme") ?? "");
  const theme = requested === "dark" || requested === "system" ? requested : "light";
  const store = await cookies();
  store.set("alsoor-locale", locale, cookieOptions());
  store.set("alsoor-theme", theme, cookieOptions());
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (user) {
    await supabase.from("profiles").update({ preferred_language: locale }).eq("id", user.id);
  }
  await go(withLocale("/settings?saved=preferences", locale));
}

export async function updateNotifications(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/settings");
    return;
  }
  const existing = await supabase.from("notification_preferences").select("notification_type");
  if (existing.error) {
    await go(`/settings?error=${encodeURIComponent(existing.error.message)}`);
    return;
  }
  const present = new Set((existing.data ?? []).map((row) => String(row.notification_type)));
  for (const group of notificationGroups) {
    const enabled = formData.get(group.id) === "on";
    const missing = group.types.filter((type) => !present.has(type));
    if (missing.length > 0) {
      const inserted = await supabase.from("notification_preferences").insert(
        missing.map((type) => ({
          notification_type: type,
          in_app_enabled: enabled,
          push_enabled: enabled,
        })),
      );
      if (inserted.error) {
        await go(`/settings?error=${encodeURIComponent(inserted.error.message)}`);
        return;
      }
    }
    const updated = await supabase
      .from("notification_preferences")
      .update({ in_app_enabled: enabled, push_enabled: enabled })
      .in("notification_type", [...group.types])
      .select("notification_type");
    if (updated.error || (updated.data?.length ?? 0) < group.types.length) {
      await go(`/settings?error=${encodeURIComponent(updated.error?.message || "settings_missing")}`);
      return;
    }
  }
  revalidatePath("/account/notifications");
  revalidatePath("/settings");
  await go("/settings?saved=notifications");
}

export async function setLocale(formData: FormData) {
  const locale = formData.get("locale") === "en" ? "en" : "ar";
  const store = await cookies();
  store.set("alsoor-locale", locale, cookieOptions());
  await go(withLocale(safeNext(formData.get("next")), locale));
}

export async function setCountry(formData: FormData) {
  const store = await cookies();
  store.set("alsoor-country", "KW", cookieOptions());
  await go(safeNext(formData.get("next")));
}

export async function signIn(formData: FormData) {
  const supabase = await createClient();
  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("password") ?? "");
  const { error } = await supabase.auth.signInWithPassword({ email, password });
  const decision = signInDecision(error);
  if (decision.status !== "success") return { error: decision.error, email };
  await go(postLoginPath(formData.get("next")));
}

export async function resendConfirmation(
  formData: FormData,
): Promise<{ error?: string; message?: string; email?: string }> {
  const supabase = await createClient();
  const email = String(formData.get("email") ?? "").trim();
  if (!email) return { error: "email_not_confirmed" };
  const { error } = await supabase.auth.resend({
    type: "signup",
    email,
  });
  if (error) return { error: error.message, email };
  await go(`/auth/verify?email=${encodeURIComponent(email)}&sent=1`);
  return { message: "resent", email };
}

export async function confirmAccount(formData: FormData) {
  const params = new URLSearchParams();
  for (const key of ["token_hash", "type", "code", "error", "error_code", "error_description"]) {
    const value = formData.get(key);
    if (typeof value === "string" && value.trim()) params.set(key, value.trim());
  }
  const attempt = confirmAttempt("POST", params);
  if (!("action" in attempt) || attempt.action !== "verify_otp") {
    const recovery = "kind" in attempt && attempt.kind === "recovery";
    await go(recovery ? "/auth/verified?status=recovery" : verifiedLocation("invalid"));
    return;
  }
  const supabase = await createClient();
  const existing = await supabase.auth.getUser();
  if (existing.data.user) {
    await go("/?notice=verified");
    return;
  }
  const { error } = await supabase.auth.verifyOtp({
    token_hash: attempt.tokenHash,
    type: attempt.type,
  });
  if (error) await go(verifiedLocation(confirmationFailure(error)));
  try {
    await supabase.auth.signOut();
  } catch {
    // The address is confirmed. Signing in still works on the website and the app.
  }
  await go("/auth/verified");
}

export async function signUp(formData: FormData) {
  const supabase = await createClient();
  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("password") ?? "");
  const name = String(formData.get("name") ?? "").trim();
  const countryId = await kuwaitCountryId(supabase);
  const language = formData.get("language") === "en" ? "en" : "ar";
  if (!countryId) return { error: "country_required" };
  if (formData.get("legal") !== "on") return { error: "legal_consent_required" };
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: {
        display_name: name,
        full_name: name,
        preferred_language: language,
        account_type: "personal",
        country_id: countryId,
        registration_source: "alsoor_app",
        legal_consent: true,
        legal_terms_version: "2026-11-07",
        legal_privacy_version: "2026-11-07",
      },
    },
  });
  if (error) return { error: error.message };
  const signedIn = Boolean(data.session);
  if (signedIn && countryId && data.user?.id) {
    await supabase.from("profiles").update({ country_id: countryId }).eq("id", data.user.id);
  }
  if (signedIn) await supabase.auth.signOut();
  const next = signedIn
    ? "/auth/sign-in?notice=created"
    : `/auth/verify?email=${encodeURIComponent(email)}&sent=1`;
  await go(next);
}

export async function verifySignupOtp(formData: FormData) {
  const email = String(formData.get("email") ?? "").trim();
  const token = signupOtpCode(String(formData.get("token") ?? ""));
  if (!email || !token) return { error: "otp_invalid", email };
  const supabase = await createClient();
  const { error } = await supabase.auth.verifyOtp({ email, token, type: "signup" });
  if (error) return { error: signupOtpFailure(error), email };
  await go("/?notice=verified");
}

export async function signOut() {
  const supabase = await createClient();
  await supabase.auth.signOut();
  await go("/");
}

export async function toggleFavorite(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go(`/auth/sign-in?next=/listings/${listingId}`);
    return;
  }
  const existing = await supabase
    .from("favorites")
    .select("id")
    .eq("user_id", user.id)
    .eq("listing_id", listingId)
    .maybeSingle();
  if (existing.data?.id) {
    await supabase.from("favorites").delete().eq("id", existing.data.id);
  } else {
    const { error } = await supabase.from("favorites").insert({ listing_id: listingId });
    if (error && error.code !== "23505") {
      await go(`/listings/${listingId}?error=${encodeURIComponent(error.message)}`);
    }
  }
  revalidatePath(`/listings/${listingId}`);
  revalidatePath("/account/favorites");
}

export async function toggleFollow(formData: FormData) {
  const supabase = await createClient();
  const userId = String(formData.get("user_id") ?? "");
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go(`/auth/sign-in?next=/sellers/${userId}`);
    return;
  }
  if (user.id === userId) await go(`/sellers/${userId}`);
  const existing = await supabase
    .from("follows")
    .select("id")
    .eq("follower_id", user.id)
    .eq("followed_user_id", userId)
    .maybeSingle();
  if (existing.data?.id) {
    await supabase.from("follows").delete().eq("id", existing.data.id);
  } else {
    const { error } = await supabase.from("follows").insert({ followed_user_id: userId });
    if (error && error.code !== "23505") {
      await go(`/sellers/${userId}?error=${encodeURIComponent(error.message)}`);
    }
  }
  revalidatePath(`/sellers/${userId}`);
}

export async function startChat(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go(`/auth/sign-in?next=/listings/${listingId}`);
    return;
  }
  const { data, error } = await supabase.rpc("start_conversation", { p_listing_id: listingId });
  if (error) await go(`/listings/${listingId}?error=${encodeURIComponent(error.message)}`);
  const id = typeof data === "string" ? data : (data as { id?: string } | null)?.id;
  if (!id) await go(`/listings/${listingId}?error=conversation_not_found`);
  await go(`/account/messages/${id}`);
}

export async function sendMessage(formData: FormData) {
  const supabase = await createClient();
  const conversationId = String(formData.get("conversation_id") ?? "");
  const body = String(formData.get("body") ?? "").trim();
  if (!body || body.length > 4000) return { error: "invalid_message" };
  const { error } = await supabase.from("messages").insert({
    conversation_id: conversationId,
    kind: "text",
    body,
  });
  if (error) return { error: error.message };
  revalidatePath(`/account/messages/${conversationId}`);
}

export async function markSold(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const { error } = await supabase.rpc("set_listing_status", {
    p_listing_id: listingId,
    p_status: "sold",
  });
  if (error) await go(`/listings/${listingId}?error=${encodeURIComponent(error.message)}`);
  revalidatePath(`/listings/${listingId}`);
  revalidatePath("/account/listings");
}

export async function markNotificationsRead() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return;
  await supabase.rpc("mark_all_notifications_read");
  revalidatePath("/account/notifications");
}

function listingPrice(formData: FormData): number | null | "invalid" {
  const raw = String(formData.get("price") ?? "").trim();
  if (formData.get("price_on_request") === "1" || raw === "") return null;
  const price = Number(raw);
  if (!Number.isFinite(price) || price < 0 || price > 999999999.999) return "invalid";
  return price;
}

function listingTitle(typed: string, slug: string, locale: "ar" | "en") {
  const title = typed.trim();
  if (title.length > 120 || (title.length > 0 && title.length < 3)) return null;
  if (title) return title;
  const fallback = subcategoryListingTitle(slug, locale);
  if (fallback.length < 3 || fallback.length > 120) return null;
  return fallback;
}

function categorySlugOf(value: unknown) {
  const category = value as { slug?: string } | { slug?: string }[] | null;
  return Array.isArray(category) ? category[0]?.slug ?? "" : category?.slug ?? "";
}

export async function createListing(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/account/listings/new");
    return;
  }
  const categorySlug = String(formData.get("category") ?? "");
  const { data: category } = await supabase
    .from("categories")
    .select("id")
    .eq("slug", categorySlug)
    .eq("is_active", true)
    .maybeSingle();
  if (!category?.id) return { error: "category_required" };
  if (
    (CATEGORIES.some((item) => item.slug === categorySlug) || categorySlug.startsWith("real-estate")) &&
    subcategoriesOf(categorySlug).length > 0
  ) {
    return { error: "subcategory_required" };
  }
  const price = listingPrice(formData);
  if (price === "invalid") return { error: "price_invalid" };
  const attributes: Record<string, string | number> = {};
  for (const [key, value] of formData.entries()) {
    if (key.startsWith("attr_") && String(value).trim()) {
      attributes[key.slice(5)] = String(value).trim();
    }
  }
  const { data: definitions } = await supabase
    .from("category_attributes")
    .select("key, data_type")
    .eq("category_id", category.id);
  for (const definition of definitions ?? []) {
    const key = definition.key as string;
    const current = attributes[key];
    if (typeof current === "string" && (definition.data_type === "number" || definition.data_type === "integer")) {
      const digits = digitsOnly(current);
      const parsed = Number(digits);
      if (digits && Number.isFinite(parsed)) {
        attributes[key] = definition.data_type === "integer" ? Math.trunc(parsed) : parsed;
      }
    }
  }
  const rawPhone = String(formData.get("phone") ?? "").trim();
  const phone = rawPhone ? kuwaitPhone(rawPhone) : null;
  if (rawPhone && !phone) return { error: "contact_required" };
  const cityId = String(formData.get("city_id") ?? "");
  let countryForListing: string | null = null;
  if (cityId) {
    const city = await supabase.from("cities").select("country_id").eq("id", cityId).maybeSingle();
    countryForListing = city.data?.country_id ?? null;
    if (!countryForListing) return { error: "city_required" };
  }
  const ownedBusinesses = await supabase
    .from("car_businesses")
    .select("id, kind")
    .eq("owner_id", user.id);
  const ownedBusiness = (ownedBusinesses.data ?? []).find((row) =>
    typeof row.id === "string" && typeof row.kind === "string" && listingMatchesBusiness(categorySlug, row.kind),
  );
  const businessVehicle = !ownedBusinesses.error && ownedBusiness != null;
  const images = formData
    .getAll("images")
    .filter((file): file is File => file instanceof File && file.size > 0);
  const video = formData.get("video");
  const imageIssue = listingImageCountIssue(images.length);
  if (imageIssue && !(businessVehicle && imageIssue === "image_required")) {
    return { error: imageIssue };
  }
  let videoBytes: Uint8Array | null = null;
  let videoDuration: number | null = null;
  let videoType = "video/mp4";
  if (video instanceof File && video.size > 0) {
    if (video.size > 100 * 1024 * 1024) return { error: "video_too_large" };
    videoBytes = new Uint8Array(await video.arrayBuffer());
    videoDuration = readContainerDurationSeconds(videoBytes);
    const durationIssue = listingVideoDurationIssue(videoDuration);
    if (durationIssue) return { error: durationIssue };
    videoType = video.type || "video/mp4";
  }
  const { locale } = await requestPreferences();
  const title = listingTitle(String(formData.get("title") ?? ""), categorySlug, locale);
  if (!title) return { error: "title_invalid" };
  const listingRow = {
    category_id: category.id,
    country_id: countryForListing,
    city_id: cityId || null,
    title,
    description: String(formData.get("description") ?? "").trim(),
    price_kwd: price,
    attributes,
    contact_phone: phone,
    contact_phone_published: phone != null,
  };
  const inserted = await supabase.from("listings").insert(listingRow).select("id").single();
  if (inserted.error || !inserted.data?.id) {
    return { error: inserted.error?.message ?? "create_failed" };
  }
  const id = inserted.data.id as string;
  let holdForIosPayment = false;
  try {
    for (let index = 0; index < images.length; index += 1) {
      const image = images[index];
      if (image.size > 8 * 1024 * 1024) throw new Error("image_too_large");
      const path = `${id}/${crypto.randomUUID()}`;
      const bytes = new Uint8Array(await image.arrayBuffer());
      const uploaded = await supabase.storage.from("listing-images").upload(path, bytes, {
        contentType: image.type || "image/jpeg",
      });
      if (uploaded.error) throw uploaded.error;
      const media = await supabase.from("listing_media").insert({
        listing_id: id,
        media_type: "image",
        storage_path: path,
        position: index,
        size_bytes: image.size,
        mime_type: image.type || "image/jpeg",
      });
      if (media.error) throw media.error;
    }
    if (video instanceof File && video.size > 0 && videoBytes && videoDuration != null) {
      const path = `${id}/${crypto.randomUUID()}.mp4`;
      const uploaded = await supabase.storage.from("listing-videos").upload(path, videoBytes, {
        contentType: videoType,
      });
      if (uploaded.error) throw uploaded.error;
      const media = await supabase.from("listing_media").insert({
        listing_id: id,
        media_type: "video",
        storage_path: path,
        size_bytes: video.size,
        mime_type: videoType,
        duration_seconds: Math.round(videoDuration * 100) / 100,
      });
      if (media.error) throw media.error;
    }
    await linkOwnedCarBusiness(supabase, id, categorySlug);
    if (String(formData.get("pin_decision") ?? "free") === "hold") {
      holdForIosPayment = true;
    } else {
      const published = await supabase.rpc("publish_listing", { p_listing_id: id });
      if (published.error) throw published.error;
    }
  } catch (failure) {
    await supabase.from("listings").delete().eq("id", id);
    return { error: failure instanceof Error ? failure.message : "upload_failed" };
  }
  if (holdForIosPayment) {
    revalidatePath("/account/listings");
    await go("/account/listings?notice=pin_ios");
  }
  revalidatePath("/");
  await go(`/listings/${id}`);
}

export async function updateListing(formData: FormData) {
  const supabase = await createClient();
  const id = String(formData.get("id") ?? "");
  const submittedPhone = String(formData.get("phone") ?? "").trim();
  const price = listingPrice(formData);
  if (price === "invalid") return { error: "price_invalid" };
  const { data: existing } = await supabase.from("listings").select("attributes, contact_phone, categories(slug)").eq("id", id).maybeSingle();
  const storedPhone = typeof existing?.contact_phone === "string" ? existing.contact_phone : "";
  const phone = submittedPhone
    ? kuwaitPhone(submittedPhone) ?? (submittedPhone === storedPhone && /^\+[1-9]\d{7,14}$/.test(storedPhone) ? storedPhone : null)
    : null;
  if (submittedPhone && !phone) return { error: "contact_required" };
  const attributes = {
    ...(existing?.attributes && typeof existing.attributes === "object" ? existing.attributes as Record<string, string | number> : {}),
  };
  for (const [key, value] of formData.entries()) {
    if (!key.startsWith("attr_")) continue;
    const name = key.slice(5);
    const text = String(value).trim();
    if (text) attributes[name] = text;
    else delete attributes[name];
  }
  const { locale } = await requestPreferences();
  const title = listingTitle(String(formData.get("title") ?? ""), categorySlugOf(existing?.categories), locale);
  if (!title) return { error: "title_invalid" };
  const listingPatch: Record<string, unknown> = {
    title,
    description: String(formData.get("description") ?? "").trim(),
    price_kwd: price,
    contact_phone: phone,
    contact_phone_published: phone != null,
    attributes,
  };
  const { error } = await supabase.from("listings").update(listingPatch).eq("id", id);
  if (error) return { error: error.message };
  await linkOwnedCarBusiness(supabase, id, categorySlugOf(existing?.categories));
  revalidatePath(`/listings/${id}`);
  await go(`/listings/${id}`);
}

export async function updateProfile(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/account");
    return;
  }
  const displayName = String(formData.get("display_name") ?? "").trim();
  const bio = String(formData.get("bio") ?? "").trim();
  if (displayName.length < 1 || displayName.length > 80 || bio.length > 500) {
    await go("/account?error=invalid_profile");
  }
  const avatar = formData.get("avatar");
  let avatarPath: string | undefined;
  if (avatar instanceof File && avatar.size > 0) {
    if (avatar.size > 2 * 1024 * 1024) await go("/account?error=avatar_too_large");
    const type = avatar.type === "image/png" ? "png" : avatar.type === "image/webp" ? "webp" : avatar.type === "image/jpeg" ? "jpg" : "";
    if (!type) await go("/account?error=avatar_type");
    avatarPath = `${user.id}/${crypto.randomUUID()}.${type}`;
    const uploaded = await supabase.storage.from("avatars").upload(avatarPath, new Uint8Array(await avatar.arrayBuffer()), {
      contentType: avatar.type,
    });
    if (uploaded.error) await go(`/account?error=${encodeURIComponent(uploaded.error.message)}`);
  }
  const { error } = await supabase
    .from("profiles")
    .update({
      display_name: displayName,
      bio: bio || null,
      preferred_language: formData.get("language") === "en" ? "en" : "ar",
      ...(avatarPath ? { avatar_path: avatarPath } : {}),
    })
    .eq("id", user.id);
  if (error) await go(`/account?error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account");
  revalidatePath(`/sellers/${user.id}`);
  await go("/account?notice=profile");
}

function optionalPhone(value: FormDataEntryValue | null) {
  const phone = String(value ?? "").trim();
  if (!phone) return null;
  return /^\+[1-9]\d{7,14}$/.test(phone) ? phone : undefined;
}

export async function updatePrivacy(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/settings");
    return;
  }
  const phone = optionalPhone(formData.get("phone"));
  const whatsapp = optionalPhone(formData.get("whatsapp"));
  if (phone === undefined || whatsapp === undefined) {
    await go("/settings?error=contact_required");
    return;
  }
  const flag = (name: string) => formData.get(name) === "on";
  const contact = await supabase
    .from("user_contact_settings")
    .update({
      phone,
      whatsapp_number: whatsapp,
      show_phone: flag("show_phone"),
      allow_chat: flag("allow_chat"),
      allow_calls: flag("allow_calls"),
      allow_whatsapp: flag("allow_whatsapp"),
    })
    .eq("user_id", user.id)
    .select("user_id");
  const privacy = await supabase
    .from("user_privacy_settings")
    .update({
      show_online_status: flag("show_online_status"),
      show_last_seen: flag("show_last_seen"),
      send_read_receipts: flag("send_read_receipts"),
    })
    .eq("user_id", user.id)
    .select("user_id");
  if (contact.error || privacy.error || !contact.data?.length || !privacy.data?.length) {
    await go(`/settings?error=${encodeURIComponent(contact.error?.message || privacy.error?.message || "settings_missing")}`);
    return;
  }
  revalidatePath("/account");
  revalidatePath("/settings");
  revalidatePath("/listings");
  await go("/settings?saved=privacy");
}

const ticketCategories = new Set(["account", "listing", "company", "chat", "jobs", "safety", "technical", "other"]);

export async function openSupportTicket(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const department = formData.get("department") === "administration" ? "administration" : "";
  const returnTo = department ? "/support?desk=administration" : "/support";
  if (!user) {
    await go(`/auth/sign-in?next=${encodeURIComponent(returnTo)}`);
    return;
  }
  const subject = String(formData.get("subject") ?? "").trim();
  const body = String(formData.get("body") ?? "").trim();
  const category = String(formData.get("category") ?? "technical");
  if (subject.length < 3 || subject.length > 150) return { error: "invalid_subject" };
  if (!body || body.length > 5000) return { error: "invalid_message" };
  const { data, error } = await supabase.rpc("open_support_ticket", {
    p_subject: subject,
    p_body: body,
    p_category: ticketCategories.has(category) ? category : "other",
    p_department: department || null,
  });
  const ticketId = typeof data === "string" ? data : null;
  if (error || !ticketId) return { error: error?.message ?? "create_failed" };
  revalidatePath("/support");
  await go(`/support/${ticketId}`);
}

export async function replySupportTicket(formData: FormData) {
  const supabase = await createClient();
  const ticketId = String(formData.get("ticket_id") ?? "");
  const body = String(formData.get("body") ?? "").trim();
  if (!body || body.length > 5000) return { error: "invalid_message" };
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go(`/auth/sign-in?next=/support/${ticketId}`);
    return;
  }
  const { error } = await supabase.from("support_messages").insert({
    ticket_id: ticketId,
    body,
  });
  if (error) return { error: error.message };
  revalidatePath(`/support/${ticketId}`);
  revalidatePath("/support");
}

export async function requestPasswordReset(formData: FormData) {
  const email = String(formData.get("email") ?? "").trim();
  if (!email) return { error: "invalid_credentials", email };
  const supabase = await createClient();
  const { error } = await supabase.auth.resetPasswordForEmail(email, { redirectTo: CONFIRM_URL });
  if (error) return { error: error.message, email };
  return { message: "reset_sent", email };
}

export async function completePasswordReset(formData: FormData) {
  const password = String(formData.get("password") ?? "");
  if (password.length < 8) return { error: "password_short" };
  const tokenHash = String(formData.get("token_hash") ?? "").trim();
  if (!tokenHash) await go("/auth/verified?status=invalid");
  const supabase = await createClient();
  const { error } = await supabase.auth.verifyOtp({ token_hash: tokenHash, type: "recovery" });
  if (error) await go(verifiedLocation(confirmationFailure(error)));
  const updated = await supabase.auth.updateUser({ password });
  if (updated.error) return { error: updated.error.message };
  await supabase.auth.signOut();
  await go("/auth/sign-in?notice=reset");
}

const listingStatuses = new Set(["active", "reserved", "sold"]);

export async function setListingStatus(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const status = String(formData.get("status") ?? "");
  if (!listingStatuses.has(status)) await go(`/listings/${listingId}`);
  const { error } = await supabase.rpc("set_listing_status", {
    p_listing_id: listingId,
    p_status: status,
  });
  if (error) await go(`/listings/${listingId}?error=${encodeURIComponent(error.message)}`);
  revalidatePath(`/listings/${listingId}`);
  revalidatePath("/account/listings");
  revalidatePath("/");
}

export async function renewListing(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const { error } = await supabase.rpc("renew_listing", { p_listing_id: listingId });
  if (error) await go(`/account/listings?error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account/listings");
  revalidatePath(`/listings/${listingId}`);
}

export async function removeListing(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const { error } = await supabase.rpc("remove_listing", { p_listing_id: listingId });
  if (error) await go(`/account/listings?error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account/listings");
  revalidatePath("/");
  await go("/account/listings");
}

export async function likeListing(formData: FormData) {
  const supabase = await createClient();
  const listingId = String(formData.get("listing_id") ?? "");
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go(`/auth/sign-in?next=/listings/${listingId}`);
    return;
  }
  const { error } = await supabase.from("listing_reactions").insert({ listing_id: listingId, reaction: "up" });
  if (error && error.code !== "23505") {
    await go(`/listings/${listingId}?error=${encodeURIComponent(error.message)}`);
    return;
  }
  if (error) {
    const existing = await supabase.from("listing_reactions").select("reaction")
      .eq("user_id", user.id).eq("listing_id", listingId).maybeSingle();
    if (existing.data?.reaction !== "up") return;
  }
  revalidatePath(`/listings/${listingId}`);
  const { error: saveError } = await supabase.from("favorites").insert({ listing_id: listingId });
  if (saveError && saveError.code !== "23505") {
    await go(`/listings/${listingId}?error=${encodeURIComponent(saveError.message)}`);
    return;
  }
  revalidatePath("/account/favorites");
}

const reportReasons = new Set(["spam", "fraud", "prohibited_item", "offensive", "misleading", "wrong_category", "duplicate", "harassment", "other"]);

export async function reportContent(formData: FormData) {
  const supabase = await createClient();
  const kind = formData.get("target_type") === "user" ? "user" : "listing";
  const targetId = String(formData.get("target_id") ?? "");
  const reason = String(formData.get("reason") ?? "other");
  const details = String(formData.get("details") ?? "").trim();
  const next = kind === "user" ? `/sellers/${targetId}` : `/listings/${targetId}`;
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go(`/auth/sign-in?next=${encodeURIComponent(next)}`);
    return;
  }
  const { error } = await supabase.from("reports").insert({
    target_type: kind,
    reason: reportReasons.has(reason) ? reason : "other",
    details: details || null,
    ...(kind === "listing" ? { listing_id: targetId } : { reported_user_id: targetId }),
  });
  if (error) {
    const code = error.code === "23505" || /already_reported/i.test(error.message) ? "already_reported" : error.message;
    await go(`${next}?error=${encodeURIComponent(code)}`);
  }
  await go(`${next}?notice=reported`);
}

export async function saveSearch(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const query = String(formData.get("query") ?? "").trim().slice(0, 200);
  const name = (String(formData.get("name") ?? "").trim() || query || "Search").slice(0, 80);
  if (!user) {
    await go(`/auth/sign-in?next=${encodeURIComponent(`/search?q=${query}`)}`);
    return;
  }
  const filters: Record<string, unknown> = {};
  const category = String(formData.get("category") ?? "");
  const country = (await kuwaitCountryId(supabase)) ?? "";
  const min = Number(formData.get("min_price"));
  const max = Number(formData.get("max_price"));
  if (category) filters.category_id = category;
  if (country) filters.country_id = country;
  if (Number.isFinite(min) && String(formData.get("min_price") ?? "") !== "") filters.min_price = min;
  if (Number.isFinite(max) && String(formData.get("max_price") ?? "") !== "") filters.max_price = max;
  const attributes = attributeFilter(
    String(formData.get("category_slug") ?? ""),
    String(formData.get("brand") ?? ""),
    String(formData.get("model") ?? ""),
  );
  if (Object.keys(attributes).length) filters.attributes = attributes;
  const { error } = await supabase.from("saved_searches").insert({
    name,
    query,
    filters,
    notify_new_listings: true,
  });
  if (error) await go(`/search?q=${encodeURIComponent(query)}&error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account/saved-searches");
  await go("/account/saved-searches?notice=saved");
}

export async function deleteSavedSearch(formData: FormData) {
  const supabase = await createClient();
  const id = String(formData.get("id") ?? "");
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) await go("/auth/sign-in?next=/account/saved-searches");
  await supabase.from("saved_searches").delete().eq("id", id).eq("user_id", user?.id ?? "");
  revalidatePath("/account/saved-searches");
}

function imageMime(bytes: Uint8Array) {
  if (bytes.length > 8 * 1024 * 1024) return "too_large";
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return "image/jpeg";
  if (bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47) return "image/png";
  if (bytes[0] === 0x52 && bytes[1] === 0x49 && bytes[2] === 0x46 && bytes[3] === 0x46 && bytes[8] === 0x57 && bytes[9] === 0x45 && bytes[10] === 0x42 && bytes[11] === 0x50) {
    return "image/webp";
  }
  return "";
}

export async function submitVerification(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/account/verification");
    return;
  }
  if (formData.get("consent") !== "on") return { error: "consent_required" };
  const identity = formData.get("identity");
  const selfie = formData.get("selfie");
  if (!(identity instanceof File) || !(selfie instanceof File) || identity.size === 0 || selfie.size === 0) {
    return { error: "verification_file_type" };
  }
  const started = await supabase.rpc("start_verification_request", { p_consent: true });
  if (started.error || !started.data) return { error: started.error?.message ?? "create_failed" };
  const requestId = String(started.data);
  const files = [
    ["identity", identity],
    ["selfie", selfie],
  ] as const;
  const paths: Record<string, string> = {};
  for (const [kind, file] of files) {
    const bytes = new Uint8Array(await file.arrayBuffer());
    const mime = imageMime(bytes);
    if (mime === "too_large") return { error: "verification_file_size" };
    if (!mime) return { error: "verification_file_type" };
    const extension = mime === "image/png" ? "png" : mime === "image/webp" ? "webp" : "jpg";
    const path = `${user.id}/${requestId}/${kind}.${extension}`;
    const uploaded = await supabase.storage.from("verification-documents").upload(path, bytes, { contentType: mime, upsert: true });
    if (uploaded.error) return { error: uploaded.error.message };
    paths[kind] = path;
  }
  const completed = await supabase.rpc("complete_verification_request", {
    p_request_id: requestId,
    p_identity_path: paths.identity,
    p_selfie_path: paths.selfie,
  });
  if (completed.error) return { error: completed.error.message };
  revalidatePath("/account/verification");
  await go("/account/verification?notice=sent");
}

export async function saveCompany(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/account/company");
    return;
  }
  const name = String(formData.get("name") ?? "").trim();
  const license = String(formData.get("license") ?? "").trim();
  const countryId = await kuwaitCountryId(supabase);
  const authority = String(formData.get("authority") ?? "").trim();
  const expires = String(formData.get("expires_on") ?? "").trim();
  const submittedPhone = String(formData.get("phone") ?? "").trim();
  const email = String(formData.get("email") ?? "").trim();
  const description = String(formData.get("description") ?? "").trim();
  const phone = kuwaitPhone(submittedPhone);
  const emailOk = /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email);
  if (name.length < 2 || name.length > 120 || !license || license.length > 60 || !countryId || !authority || !expires || !emailOk) {
    return { error: "company_invalid" };
  }
  const existing = await supabase.from("companies").select("id, country_id, phone").eq("owner_id", user.id).limit(1).maybeSingle();
  if (!existing.data?.id) return { error: "company_registration_closed" };
  const storedPhone = typeof existing.data?.phone === "string" ? existing.data.phone : "";
  const companyPhone = phone ?? (submittedPhone === storedPhone ? storedPhone : "");
  if (!companyPhone) return { error: "company_invalid" };
  const values = {
    name_en: name,
    name_ar: name,
    description: description || null,
    phone: companyPhone,
    email,
  };
  let companyId = existing.data?.id as string | undefined;
  if (!companyId) {
    const slug = `co-${user.id.slice(0, 8)}-${Date.now() % 100000}`;
    const inserted = await supabase.from("companies").insert({ ...values, country_id: countryId, slug }).select("id").single();
    if (inserted.error || !inserted.data?.id) return { error: inserted.error?.message ?? "create_failed" };
    companyId = inserted.data.id as string;
  } else {
    const updated = await supabase.from("companies").update(values).eq("id", companyId);
    if (updated.error) return { error: updated.error.message };
  }
  const document = formData.get("document");
  let documentId: string | null = null;
  if (document instanceof File && document.size > 0) {
    if (document.size > 8 * 1024 * 1024) return { error: "verification_file_size" };
    const bytes = new Uint8Array(await document.arrayBuffer());
    const mime = imageMime(bytes);
    if (mime !== "image/jpeg" && mime !== "image/png") return { error: "verification_file_type" };
    const extension = mime === "image/png" ? "png" : "jpg";
    const path = `${companyId}/license-${Date.now()}.${extension}`;
    const uploaded = await supabase.storage.from("company-documents").upload(path, bytes, { contentType: mime });
    if (uploaded.error) return { error: uploaded.error.message };
    const row = await supabase
      .from("company_documents")
      .insert({
        company_id: companyId,
        document_type: "commercial_license",
        storage_path: path,
        file_name: `license.${extension}`,
        mime_type: mime,
        size_bytes: document.size,
      })
      .select("id")
      .single();
    if (row.error) return { error: row.error.message };
    documentId = row.data?.id as string;
  }
  const licenseRow = await supabase.from("company_licenses").insert({
    company_id: companyId,
    license_number: license,
    issuing_authority: authority,
    country_id: countryId,
    expires_on: expires,
    ...(documentId ? { document_id: documentId } : {}),
  });
  if (licenseRow.error) return { error: licenseRow.error.message };
  revalidatePath("/account/company");
  await go("/account/company?notice=saved");
}

async function linkOwnedCarBusiness(
  supabase: Awaited<ReturnType<typeof createClient>>,
  listingId: string,
  categorySlug: string,
) {
  const businessCategory = linksToCarBusiness(categorySlug) || categorySlug === "vehicles-rentals";
  if (!businessCategory) return;
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return;
  const owned = await supabase.from("car_businesses").select("id, kind").eq("owner_id", user.id);
  const matches = (owned.data ?? []).filter((row) => {
    const kind = row.kind;
    return typeof row.id === "string" && typeof kind === "string" && listingMatchesBusiness(categorySlug, kind);
  });
  if (matches.length > 1) return;
  const only = matches[0];
  await supabase
    .from("listings")
    .update({ car_business_id: typeof only?.id === "string" ? only.id : null })
    .eq("id", listingId);
}

export async function saveBusinessCar(
  _previous: { error: string } | null,
  formData: FormData,
) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const businessId = String(formData.get("business_id") ?? "");
  const listingId = String(formData.get("listing_id") ?? "");
  const formPath = `/account/car-business/car?business=${encodeURIComponent(businessId)}${listingId ? `&listing=${encodeURIComponent(listingId)}` : ""}`;
  if (!user) {
    await go(`/auth/sign-in?next=${encodeURIComponent(formPath)}`);
    return { error: "sign_in_required" };
  }
  const ownerId = user.id;
  const business = await supabase
    .from("car_businesses")
    .select("id, kind, phone, slug, owner_id")
    .eq("id", businessId)
    .eq("owner_id", ownerId)
    .maybeSingle();
  const ownedBusiness = business.data;
  if (!ownedBusiness || !isCarBusinessKind(String(ownedBusiness.kind))) {
    return { error: "forbidden" };
  }
  const kind = String(ownedBusiness.kind);
  const price = String(formData.get("price") ?? "");
  const description = String(formData.get("description") ?? "");
  const images = formData.getAll("images").filter((file): file is File => file instanceof File && file.size > 0);
  const requestedRemoval = formData.getAll("remove_media").map((value) => String(value)).filter(Boolean);
  let existingIds: string[] = [];
  let nextPosition = 0;
  if (listingId) {
    const ownedListing = await supabase
      .from("listings")
      .select("id, owner_id, car_business_id")
      .eq("id", listingId)
      .eq("owner_id", ownerId)
      .eq("car_business_id", businessId)
      .maybeSingle();
    if (!ownedListing.data) {
      return { error: "forbidden" };
    }
    const media = await supabase
      .from("listing_media")
      .select("id, storage_path, position")
      .eq("listing_id", listingId)
      .eq("media_type", "image");
    existingIds = (media.data ?? []).flatMap((row) => (typeof row.id === "string" ? [row.id] : []));
    const removing = new Set(requestedRemoval.filter((id) => existingIds.includes(id)));
    for (const row of media.data ?? []) {
      if (typeof row.id === "string" && removing.has(row.id)) continue;
      if (typeof row.position === "number" && row.position >= nextPosition) nextPosition = row.position + 1;
    }
    const issue = businessCarDraftIssue({
      price,
      description,
      existingPhotoCount: existingIds.length - removing.size,
      addedPhotoCount: images.length,
    });
    if (issue) return { error: issue };
    for (const image of images) {
      const imageIssue = businessCarImageIssue(image);
      if (imageIssue) return { error: imageIssue };
    }
    const updated = await supabase
      .from("listings")
      .update(businessCarUpdate({ description, price }))
      .eq("id", listingId)
      .eq("owner_id", ownerId)
      .eq("car_business_id", businessId);
    if (updated.error) return { error: businessCarFailureCode(updated.error.message) };
    if (removing.size > 0) {
      const paths = (media.data ?? []).flatMap((row) =>
        typeof row.id === "string" && removing.has(row.id) && typeof row.storage_path === "string" ? [row.storage_path] : [],
      );
      await supabase.from("listing_media").delete().eq("listing_id", listingId).in("id", [...removing]);
      if (paths.length > 0) await supabase.storage.from("listing-images").remove(paths);
    }
    const uploaded = await storeBusinessCarPhotos(supabase, listingId, images, nextPosition);
    if (uploaded) return { error: uploaded };
    revalidateBusinessCar(kind, typeof ownedBusiness.slug === "string" ? ownedBusiness.slug : "", listingId);
    await go(`/account/car-business?id=${encodeURIComponent(businessId)}&notice=car`);
    return { error: "" };
  }
  const issue = businessCarDraftIssue({
    price,
    description,
    existingPhotoCount: 0,
    addedPhotoCount: images.length,
  });
  if (issue) return { error: issue };
  for (const image of images) {
    const imageIssue = businessCarImageIssue(image);
    if (imageIssue) return { error: imageIssue };
  }
  const category = await supabase
    .from("categories")
    .select("id")
    .eq("slug", businessCarCategorySlug(kind))
    .eq("is_active", true)
    .maybeSingle();
  const categoryId = category.data?.id;
  if (!categoryId) return { error: "category_unavailable" };
  const inserted = await supabase
    .from("listings")
    .insert(businessCarInsert({
      ownerId,
      businessId,
      kind,
      categoryId,
      description,
      price,
      contactPhone: typeof ownedBusiness.phone === "string" ? ownedBusiness.phone : null,
    }))
    .select("id")
    .single();
  const createdId = inserted.data?.id;
  if (inserted.error || !createdId) {
    return { error: businessCarFailureCode(inserted.error?.message ?? "") };
  }
  const id = createdId;
  const uploaded = await storeBusinessCarPhotos(supabase, id, images, 0);
  if (uploaded) {
    await supabase.from("listings").delete().eq("id", id);
    return { error: uploaded };
  }
  const published = await supabase.rpc("publish_listing", { p_listing_id: id });
  if (published.error) {
    await supabase.from("listings").delete().eq("id", id);
    return { error: businessCarFailureCode(published.error.message) };
  }
  revalidateBusinessCar(kind, typeof ownedBusiness.slug === "string" ? ownedBusiness.slug : "", id);
  await go(`/account/car-business?id=${encodeURIComponent(businessId)}&notice=car`);
  return { error: "" };
}

function revalidateBusinessCar(kind: string, slug: string, listingId: string) {
  revalidatePath("/");
  revalidatePath("/account/car-business");
  revalidatePath(`/listings/${listingId}`);
  if (isCarBusinessKind(kind)) {
    revalidatePath(carBusinessDirectoryPath(kind));
    if (slug) revalidatePath(`/cars/${kind === "agency" ? "agencies" : kind === "rental" ? "rentals" : "dealerships"}/${slug}`);
  }
  revalidatePath(`/categories/${businessCarCategorySlug(kind)}`);
}

async function storeBusinessCarPhotos(
  supabase: Awaited<ReturnType<typeof createClient>>,
  listingId: string,
  images: File[],
  firstPosition: number,
) {
  const uploaded: string[] = [];
  try {
    for (let index = 0; index < images.length; index += 1) {
      const image = images[index];
      const type = image.type === "image/jpg" || image.type === "" ? "image/jpeg" : image.type;
      const extension = type === "image/png" ? "png" : type === "image/webp" ? "webp" : type === "image/heic" ? "heic" : "jpg";
      const path = `${listingId}/${crypto.randomUUID()}.${extension}`;
      const bytes = new Uint8Array(await image.arrayBuffer());
      const stored = await supabase.storage.from("listing-images").upload(path, bytes, { contentType: type });
      if (stored.error) throw stored.error;
      uploaded.push(path);
      const media = await supabase.from("listing_media").insert({
        listing_id: listingId,
        media_type: "image",
        storage_path: path,
        position: firstPosition + index,
        size_bytes: image.size,
        mime_type: type,
      });
      if (media.error) throw media.error;
    }
    return null;
  } catch (error) {
    if (uploaded.length > 0) {
      await supabase.from("listing_media").delete().eq("listing_id", listingId).in("storage_path", uploaded);
      await supabase.storage.from("listing-images").remove(uploaded);
    }
    const message = error instanceof Error ? error.message : "";
    return businessCarFailureCode(message);
  }
}

function ownerBusinessEdit(formData: FormData) {
  return formData.has("baseline_name") && formData.get("next") !== "admin";
}

async function failBusinessSave(formData: FormData, message: string): Promise<{ error: string }> {
  const safe = carBusinessDatabaseError(message);
  if (ownerBusinessEdit(formData)) return { error: safe };
  await carBusinessFailure(formData, safe);
  return { error: safe };
}

export async function saveOwnedCarBusiness(
  _previous: { error: string } | null,
  formData: FormData,
) {
  return (await saveCarBusinessForm(formData)) ?? null;
}

export async function saveCarBusiness(formData: FormData) {
  await saveCarBusinessForm(formData);
}

async function saveCarBusinessForm(formData: FormData): Promise<{ error: string } | undefined> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    await go("/auth/sign-in?next=/account/car-business");
    return;
  }
  const creating = formData.get("create") === "1";
  const postedId = String(formData.get("id") ?? "");
  const adminCreate = (creating || !postedId) && formData.get("next") === "admin";
  let name = String(formData.get("name") ?? "").trim();
  if (adminCreate && (name.length === 0 || name === unfinishedCarBusinessName)) {
    name = unfinishedCarBusinessName;
  }
  const description = String(formData.get("description") ?? "").trim();
  const phone = String(formData.get("phone") ?? "").trim();
  if (
    name.length < 2 ||
    name.length > 80 ||
    description.length > 2000 ||
    (!adminCreate && name === unfinishedCarBusinessName)
  ) {
    return failBusinessSave(formData, "invalid");
  }
  let createdKind = "";
  const location = String(formData.get("location") ?? "").trim();
  let id = postedId;
  if (!creating && !id) await carBusinessFailure(formData, "forbidden");
  let existingPhone: string | null = null;
  if (!creating && id) {
    const current = await supabase.from("car_businesses").select("phone").eq("id", id).maybeSingle();
    existingPhone = typeof current.data?.phone === "string" ? current.data.phone : null;
  }
  let storedPhone: string | null = null;
  try {
    storedPhone = normalizeBusinessPhone(phone, existingPhone);
  } catch {
    await carBusinessFailure(formData, "phone_invalid");
  }
  if (creating || !id) {
    const admin = await supabase.rpc("current_user_is_admin");
    if (admin.data !== true) await carBusinessFailure(formData, "admin_required");
    const requestedKind = String(formData.get("kind") ?? "");
    const kind = requestedKind === "agency" || requestedKind === "rental" ? requestedKind : "dealership";
    createdKind = kind;
    const ownerId = await ownerIdFromVisibleNumber(supabase, String(formData.get("owner") ?? ""));
    if (!ownerId) await carBusinessFailure(formData, "owner_not_found");
    const inserted = await supabase
      .from("car_businesses")
      .insert({
        owner_id: ownerId,
        kind,
        slug: "cb-pending-slug",
        name,
        description,
        phone: storedPhone,
        ...(location ? { location } : {}),
      })
      .select("id")
      .single();
    if (inserted.error && isMissingLocationColumn(inserted.error.message) && location) {
      const retried = await supabase
        .from("car_businesses")
        .insert({
          owner_id: ownerId,
          kind,
          slug: "cb-pending-slug",
          name,
          description,
          phone: storedPhone,
        })
        .select("id")
        .single();
      if (retried.error || typeof retried.data?.id !== "string") {
        await carBusinessFailure(formData, retried.error?.message ?? "save_failed");
      }
      id = retried.data!.id as string;
    } else {
      if (inserted.error || typeof inserted.data?.id !== "string") {
        await carBusinessFailure(formData, inserted.error?.message ?? "save_failed");
      }
      id = inserted.data!.id as string;
    }
  } else if (formData.has("baseline_name")) {
    let patch;
    try {
      patch = carBusinessEditPatch(
        {
          name: String(formData.get("baseline_name") ?? ""),
          description: String(formData.get("baseline_description") ?? ""),
          phone: String(formData.get("baseline_phone") ?? ""),
          location: String(formData.get("baseline_location") ?? ""),
        },
        { name, description, phone, location },
      );
    } catch (error) {
      return failBusinessSave(formData, error instanceof Error ? error.message : "invalid");
    }
    if (patch && (patch.name || patch.description || patch.phone || patch.location || patch.clearDescription || patch.clearPhone || patch.clearLocation)) {
      const changes: { name?: string; description?: string; phone?: string | null; location?: string | null } = {};
      if (patch.name) changes.name = patch.name;
      if (patch.description) changes.description = patch.description;
      if (patch.clearDescription) changes.description = "";
      if (patch.phone) {
        try {
          changes.phone = normalizeBusinessPhone(patch.phone, existingPhone);
        } catch {
          return failBusinessSave(formData, "phone_invalid");
        }
      }
      if (patch.clearPhone) changes.phone = null;
      if (patch.location) changes.location = patch.location;
      if (patch.clearLocation) changes.location = null;
      const updated = await supabase
        .from("car_businesses")
        .update(changes)
        .eq("id", id)
        .eq("owner_id", user.id)
        .select("id, name, description, phone, location")
        .maybeSingle();
      if (updated.error) return failBusinessSave(formData, updated.error.message);
      const row = updated.data;
      if (!row || row.id !== id) return failBusinessSave(formData, "save_rejected");
      if (changes.name !== undefined && row.name !== changes.name) return failBusinessSave(formData, "save_rejected");
      if (changes.description !== undefined && row.description !== changes.description) return failBusinessSave(formData, "save_rejected");
      if (changes.phone !== undefined && (row.phone ?? null) !== changes.phone) return failBusinessSave(formData, "save_rejected");
      if (changes.location !== undefined && (row.location ?? null) !== changes.location) return failBusinessSave(formData, "save_rejected");
    }
  } else {
    const changes: { name: string; description: string; phone: string | null; owner_id?: string; location?: string; kind?: string } = {
      name,
      description,
      phone: storedPhone,
      ...(location ? { location } : {}),
    };
    const requestedKind = String(formData.get("kind") ?? "");
    if (requestedKind === "dealership" || requestedKind === "agency" || requestedKind === "rental") {
      const admin = await supabase.rpc("current_user_is_admin");
      if (admin.data === true) changes.kind = requestedKind;
    }
    const ownerQuery = String(formData.get("owner") ?? "").trim();
    if (ownerQuery) {
      const admin = await supabase.rpc("current_user_is_admin");
      if (admin.data === true) {
        const nextOwner = await ownerIdFromVisibleNumber(supabase, ownerQuery);
        if (!nextOwner) await go("/account/car-business?error=owner_not_found");
        changes.owner_id = nextOwner ?? undefined;
      }
    }
    const updated = await supabase.from("car_businesses").update(changes).eq("id", id);
    if (updated.error) await carBusinessFailure(formData, updated.error.message);
  }
  if (createdKind === "agency" && id) {
    const reviewed = await supabase.rpc("admin_review_car_business", {
      p_id: id,
      p_decision: "approved",
    });
    if (reviewed.error) await carBusinessFailure(formData, "agency_pending");
  }
  const logo = formData.get("logo");
  const removeLogo = formData.get("remove_logo") === "1";
  const logoFile = logo instanceof File && logo.size > 0 ? logo : null;
  if (!logoFile && !removeLogo && formData.has("baseline_name")) {
    const textChanged = formData.get("name") !== formData.get("baseline_name")
      || formData.get("description") !== formData.get("baseline_description")
      || formData.get("phone") !== formData.get("baseline_phone")
      || formData.get("location") !== formData.get("baseline_location");
    if (!textChanged) return { error: "" };
  }
  if (logoFile) {
    if (logoFile.size > 8 * 1024 * 1024) return failBusinessSave(formData, "logo_too_large");
    const type = logoFile.type === "image/png" ? "png" : logoFile.type === "image/webp" ? "webp" : logoFile.type === "image/jpeg" ? "jpg" : "";
    if (!type) return failBusinessSave(formData, "logo_type");
    const previousLogo = await storedLogoPath(supabase, id);
    const path = `car-businesses/${id}/logo-${Date.now()}.${type}`;
    const uploaded = await supabase.storage.from("store-images").upload(path, new Uint8Array(await logoFile.arrayBuffer()), {
      contentType: logoFile.type,
      upsert: false,
    });
    if (uploaded.error) return failBusinessSave(formData, "logo_failed");
    let saved = supabase.from("car_businesses").update({ logo_path: path }).eq("id", id);
    if (ownerBusinessEdit(formData)) saved = saved.eq("owner_id", user.id);
    const confirmed = await saved.select("id, logo_path").maybeSingle();
    if (confirmed.error || confirmed.data?.logo_path !== path) return failBusinessSave(formData, "logo_failed");
    if (previousLogo && previousLogo !== path) await retireUnusedLogo(supabase, previousLogo);
  } else if (removeLogo) {
    const previousLogo = await storedLogoPath(supabase, id);
    let cleared = supabase.from("car_businesses").update({ logo_path: null }).eq("id", id);
    if (ownerBusinessEdit(formData)) cleared = cleared.eq("owner_id", user.id);
    const confirmed = await cleared.select("id, logo_path").maybeSingle();
    if (confirmed.error || confirmed.data?.logo_path != null) return failBusinessSave(formData, "logo_failed");
    if (previousLogo) await retireUnusedLogo(supabase, previousLogo);
  }
  revalidatePath("/cars/dealerships");
  revalidatePath("/cars/agencies");
  revalidatePath("/cars/rentals");
  revalidatePath("/categories/vehicles-rentals");
  revalidatePath("/account/car-business/admin");
  revalidatePath("/account/car-business");
  if (formData.get("next") === "admin" && createdKind && typeof id === "string" && id) {
    await go(`/account/car-business/admin?notice=created&kind=${encodeURIComponent(createdKind)}`);
  }
  const next = formData.get("next") === "admin" ? "/account/car-business/admin?notice=saved" : "/account/car-business?notice=saved";
  await go(next);
}

async function storedLogoPath(
  supabase: Awaited<ReturnType<typeof createClient>>,
  id: string,
) {
  const row = await supabase.from("car_businesses").select("logo_path").eq("id", id).maybeSingle();
  return typeof row.data?.logo_path === "string" && row.data.logo_path ? row.data.logo_path : null;
}

async function retireUnusedLogo(
  supabase: Awaited<ReturnType<typeof createClient>>,
  path: string,
) {
  const refs = await supabase.from("car_businesses").select("id").eq("logo_path", path).limit(1);
  if ((refs.data ?? []).length > 0) return;
  await supabase.storage.from("store-images").remove([path]);
}

function isMissingLocationColumn(message: string) {
  return /location/i.test(message) && /schema cache|does not exist|column/i.test(message);
}

async function carBusinessFailure(formData: FormData, message: string) {
  const safe = isDuplicateCarBusinessError(message) ? "save_rejected" : message;
  const admin = formData.get("next") === "admin";
  if (!admin) await go(`/account/car-business?error=${encodeURIComponent(safe)}`);
  const postedId = String(formData.get("id") ?? "");
  const creating = formData.get("create") === "1" || !postedId;
  const params = new URLSearchParams({ error: safe });
  if (creating) params.set("compose", "1");
  else params.set("edit", postedId);
  await go(`/account/car-business/admin?${params.toString()}`);
}

async function assignedOwnerId(
  supabase: Awaited<ReturnType<typeof createClient>>,
  query: string,
) {
  const trimmed = query.trim();
  if (!trimmed) return null;
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  if (uuid.test(trimmed)) {
    const row = await supabase.from("profiles").select("id, status").eq("id", trimmed).maybeSingle();
    return row.data?.status === "active" && typeof row.data.id === "string" ? row.data.id : null;
  }
  const byName = await supabase.from("profiles").select("id, status").eq("username", trimmed.toLowerCase()).maybeSingle();
  if (byName.data?.status === "active" && typeof byName.data.id === "string") return byName.data.id;
  if (/^\d+$/.test(trimmed)) {
    const byNumber = await supabase.from("profiles").select("id, status").eq("user_number", Number(trimmed)).maybeSingle();
    if (byNumber.data?.status === "active" && typeof byNumber.data.id === "string") return byNumber.data.id;
  }
  return null;
}

export async function lookupCarBusinessOwner(query: string, exceptBusinessId = "") {
  void exceptBusinessId;
  const supabase = await createClient();
  const admin = await supabase.rpc("current_user_is_admin");
  if (admin.data !== true) return { error: "admin_required" as const };
  const trimmed = query.trim();
  if (!/^\d+$/.test(trimmed)) return { error: "owner_not_found" as const };
  const remote = await supabase.rpc("admin_lookup_user_by_number", { p_query: trimmed });
  const payload = remote.data;
  if (payload && typeof payload === "object" && !Array.isArray(payload) && "id" in payload) {
    const row = payload as { id?: unknown; display_name?: unknown; user_number?: unknown; status?: unknown };
    if (typeof row.id === "string" && row.id && row.status === "active") {
      return {
        name: typeof row.display_name === "string" && row.display_name ? row.display_name : trimmed,
        number: typeof row.user_number === "number" ? row.user_number : Number(trimmed),
        ownsBusiness: false,
      };
    }
  }
  return { error: "owner_not_found" as const };
}

async function ownerIdFromVisibleNumber(
  supabase: Awaited<ReturnType<typeof createClient>>,
  query: string,
) {
  const trimmed = query.trim();
  if (!/^\d+$/.test(trimmed)) return null;
  const remote = await supabase.rpc("admin_lookup_user_by_number", { p_query: trimmed });
  const payload = remote.data;
  if (!payload || typeof payload !== "object" || Array.isArray(payload) || !("id" in payload)) return null;
  const row = payload as { id?: unknown; status?: unknown };
  return row.status === "active" && typeof row.id === "string" && row.id ? row.id : null;
}

export async function reviewCarBusiness(formData: FormData) {
  const supabase = await createClient();
  const id = String(formData.get("id") ?? "");
  const rawDecision = String(formData.get("decision") ?? "");
  const decision = rawDecision === "rejected" || rawDecision === "suspended" || rawDecision === "active" ? rawDecision : "approved";
  const reviewed = await supabase.rpc("admin_review_car_business", { p_id: id, p_decision: decision });
  if (reviewed.error) {
    await go(`/account/car-business/admin?error=${encodeURIComponent(reviewed.error.message)}`);
  }
  revalidatePath("/cars/agencies");
  await go("/account/car-business/admin");
}

function revalidateCarBusinesses() {
  revalidatePath("/cars/dealerships");
  revalidatePath("/cars/agencies");
  revalidatePath("/cars/rentals");
  revalidatePath("/account");
  revalidatePath("/settings");
  revalidatePath("/account/car-business");
  revalidatePath("/account/car-business/admin");
}

export async function deleteCarBusiness(formData: FormData) {
  const supabase = await createClient();
  const id = String(formData.get("id") ?? "");
  const removed = await supabase.rpc("admin_delete_car_business", { p_id: id });
  if (removed.error || !removed.data) {
    await go("/account/car-business/admin?error=delete_failed");
  }
  revalidateCarBusinesses();
  await go("/account/car-business/admin?notice=deleted");
}

export async function restoreCarBusiness(formData: FormData) {
  const supabase = await createClient();
  const id = String(formData.get("id") ?? "");
  const restored = await supabase.rpc("admin_restore_car_business", { p_id: id });
  if (restored.error || !restored.data) {
    await go("/account/car-business/admin?error=restore_failed");
  }
  revalidateCarBusinesses();
  await go("/account/car-business/admin?notice=restored");
}

export async function openLiveSupport(formData: FormData) {
  const next = safeInternalPath(formData.get("next"), "/support");
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) await go(`/auth/register?next=${encodeURIComponent(next)}`);
  const started = await supabase.rpc("start_support_conversation");
  const row = started.data as { id?: string } | null;
  if (started.error || !row?.id) {
    await go(`${next}?error=support`);
  }
  await go(`/account/messages/${row!.id}`);
}

export async function blockUser(formData: FormData) {
  const supabase = await createClient();
  const userId = String(formData.get("user_id") ?? "");
  const next = safeNext(formData.get("next"));
  const { error } = await supabase.rpc("block_user", { p_blocked_id: userId });
  if (error) await go(`${next}?error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account/blocked");
  await go(next);
}

export async function unblockUser(formData: FormData) {
  const supabase = await createClient();
  const userId = String(formData.get("user_id") ?? "");
  const { error } = await supabase.from("user_blocks").delete().eq("blocked_id", userId);
  if (error) await go(`/account/blocked?error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account/blocked");
}

export async function deleteConversation(formData: FormData) {
  const supabase = await createClient();
  const id = String(formData.get("conversation_id") ?? "");
  const { error } = await supabase.rpc("delete_conversation_for_me", { p_conversation_id: id });
  if (error) await go(`/account/messages/${id}?error=${encodeURIComponent(error.message)}`);
  revalidatePath("/account/messages");
  await go("/account/messages");
}
