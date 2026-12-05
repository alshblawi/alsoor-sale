import Link from "next/link";
import { saveWebsiteSettings, updateNotifications } from "@/app/actions";
import { PreferenceChoice } from "@/components/preference-choice";
import { PrivacyForm } from "@/components/privacy-form";
import { errorText, t } from "@/lib/i18n";
import { notificationGroupEnabled, notificationGroups, type NotificationPreference } from "@/lib/notification-preferences";
import { requestPreferences } from "@/lib/preferences";
import { OwnedBusinesses } from "@/components/owned-businesses";
import { OwnedBusinessesRefresh } from "@/components/owned-businesses-refresh";
import { loadOwnCarBusinesses } from "@/lib/car-businesses";
import { createClient } from "@/lib/supabase/server";

export default async function SettingsPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; saved?: string }>;
}) {
  const { error, saved } = await searchParams;
  const { locale, theme } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const [{ data: contact }, { data: privacy }, { data: notifications }] = user
    ? await Promise.all([
        supabase.from("user_contact_settings").select("phone, whatsapp_number, show_phone, allow_chat, allow_calls, allow_whatsapp").eq("user_id", user.id).maybeSingle(),
        supabase.from("user_privacy_settings").select("show_online_status, show_last_seen, send_read_receipts").eq("user_id", user.id).maybeSingle(),
        supabase.from("notification_preferences").select("notification_type, in_app_enabled, push_enabled"),
      ])
    : [{ data: null }, { data: null }, { data: null }];
  const notificationRows = (notifications ?? []) as NotificationPreference[];
  const owned = user ? await loadOwnCarBusinesses() : { businesses: [], error: null };
  const notifyLabel = {
    messages: copy.notifyMessages,
    reactions: copy.notifyReactions,
    support: copy.notifySupport,
    follows: copy.notifyFollows,
    listings: copy.notifyListings,
    account: copy.notifyAccount,
  } as const;
  return (
    <div className="mx-auto max-w-xl space-y-4">
      <h1 className="text-3xl font-extrabold">{copy.settings}</h1>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, error)}</p> : null}
      {saved === "preferences" || saved === "privacy" || saved === "notifications" ? <p className="text-sm font-semibold text-[var(--ok)]">{copy.settingsSaved}</p> : null}
      {saved === "phone" && user?.phone_confirmed_at ? (
        <p role="status" className="text-sm font-semibold text-[var(--ok)]">{locale === "ar" ? "تم ربط رقم الهاتف بحسابك." : "Your phone number is linked."}</p>
      ) : null}
      <form key={`${locale}-${theme}`} action={saveWebsiteSettings} className="panel space-y-5 p-5">
        <fieldset className="space-y-2">
          <legend className="text-sm font-bold">{copy.sidebarLanguage}</legend>
          <PreferenceChoice name="locale" value="ar" current={locale} label="العربية" />
          <PreferenceChoice name="locale" value="en" current={locale} label="English" />
        </fieldset>
        <fieldset className="space-y-2">
          <legend className="text-sm font-bold">{copy.appearance}</legend>
          <PreferenceChoice name="theme" value="light" current={theme} label={copy.light} />
          <PreferenceChoice name="theme" value="dark" current={theme} label={copy.dark} />
          <PreferenceChoice name="theme" value="system" current={theme} label={copy.system} />
        </fieldset>
        <button className="btn btn-primary" type="submit">{copy.save}</button>
      </form>
      {user ? (
        <form action={updateNotifications} className="panel space-y-3 p-5">
          <h2 className="text-lg font-extrabold">{copy.notifyGroups}</h2>
          <p className="text-sm text-muted">{copy.notifyGroupsHint}</p>
          {notificationGroups.map((group) => (
            <Toggle
              key={group.id}
              name={group.id}
              label={notifyLabel[group.id]}
              checked={notificationGroupEnabled(group.types, notificationRows)}
            />
          ))}
          <button className="btn btn-primary" type="submit">{copy.save}</button>
        </form>
      ) : null}
      {user ? <PrivacyForm locale={locale} contact={contact} privacy={privacy} /> : null}
      <OwnedBusinessesRefresh />
      <OwnedBusinesses businesses={owned.businesses} error={owned.error} locale={locale} />
      {user ? (
        <section className="panel space-y-3 p-5">
          <h2 className="text-lg font-extrabold">{copy.account}</h2>
          <p className="text-sm text-muted" dir="ltr">{user.email || user.phone}</p>
          {process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && !user.phone_confirmed_at && (
            <Link href="/auth/phone?mode=link" className="btn btn-line">{locale === "ar" ? "ربط رقم الهاتف" : "Link a phone number"}</Link>
          )}
          <Link href="/account" className="btn btn-line">{copy.account}</Link>
        </section>
      ) : (
        <p className="text-sm text-muted">
          <Link href="/auth/sign-in?next=/settings" className="font-semibold text-brand">{copy.signIn}</Link>
        </p>
      )}
    </div>
  );
}

function Toggle({ name, label, checked }: { name: string; label: string; checked: boolean }) {
  return (
    <label className="flex items-center justify-between gap-3 rounded-2xl border border-line px-3 py-3 text-sm font-semibold">
      <span>{label}</span>
      <input type="checkbox" name={name} defaultChecked={checked} className="h-5 w-5" />
    </label>
  );
}
