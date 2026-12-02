import { updatePrivacy } from "@/app/actions";
import { t, type Locale } from "@/lib/i18n";

type Contact = {
  phone?: string | null;
  whatsapp_number?: string | null;
  show_phone?: boolean | null;
  allow_chat?: boolean | null;
  allow_calls?: boolean | null;
  allow_whatsapp?: boolean | null;
} | null;

type Privacy = {
  show_online_status?: boolean | null;
  show_last_seen?: boolean | null;
  send_read_receipts?: boolean | null;
} | null;

export function PrivacyForm({ locale, contact, privacy }: { locale: Locale; contact: Contact; privacy: Privacy }) {
  const copy = t(locale);
  return (
    <form action={updatePrivacy} className="panel space-y-3 p-5">
      <h2 className="text-lg font-extrabold">{copy.privacySettings}</h2>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.phone}</span>
        <input name="phone" defaultValue={contact?.phone ?? ""} dir="ltr" placeholder="+965xxxxxxxx" className="field" />
      </label>
      <label className="block space-y-1.5 text-sm font-semibold">
        <span>{copy.whatsapp}</span>
        <input name="whatsapp" defaultValue={contact?.whatsapp_number ?? ""} dir="ltr" placeholder="+965xxxxxxxx" className="field" />
      </label>
      <Toggle name="show_phone" label={copy.showPhone} checked={Boolean(contact?.show_phone)} />
      <Toggle name="allow_chat" label={copy.allowChat} checked={contact?.allow_chat !== false} />
      <Toggle name="allow_calls" label={copy.allowCalls} checked={Boolean(contact?.allow_calls)} />
      <Toggle name="allow_whatsapp" label={copy.allowWhatsapp} checked={Boolean(contact?.allow_whatsapp)} />
      <Toggle name="show_online_status" label={copy.showOnline} checked={privacy?.show_online_status !== false} />
      <Toggle name="show_last_seen" label={copy.showLastSeen} checked={privacy?.show_last_seen !== false} />
      <Toggle name="send_read_receipts" label={copy.readReceipts} checked={privacy?.send_read_receipts !== false} />
      <button className="btn btn-primary" type="submit">{copy.save}</button>
    </form>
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
