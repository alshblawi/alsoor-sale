import { blockUser, deleteConversation } from "@/app/actions";
import { LiveThread } from "@/components/live-thread";
import { MessageComposer } from "@/components/message-composer";
import { formatPrice, formatWhen, numericPrice } from "@/lib/format";
import { publicMediaUrl } from "@/lib/media";
import { ListingImage } from "@/components/listing-image";
import { errorText, t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function ConversationPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ error?: string }>;
}) {
  const { id } = await params;
  const { error: pageError } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const [{ data, error }, { data: conversation }] = await Promise.all([
    supabase.from("messages").select("id, sender_id, body, created_at, kind").eq("conversation_id", id).order("created_at", { ascending: true }),
    supabase.from("conversations").select("buyer_id, seller_id, listing_id").eq("id", id).maybeSingle(),
  ]);
  await supabase.rpc("mark_conversation_read", { p_conversation_id: id });
  const peer = conversation?.buyer_id === user?.id ? conversation?.seller_id : conversation?.buyer_id;
  const presence = peer && peer !== user?.id
    ? await supabase.rpc("get_user_presence", { p_user_ids: [peer] })
    : { data: null };
  const presenceRow = Array.isArray(presence.data) ? presence.data[0] as { is_online?: boolean | null; last_seen_at?: string | null } : null;
  const listingId = typeof conversation?.listing_id === "string" ? conversation.listing_id : "";
  const listing = listingId
    ? await supabase
        .from("listings")
        .select("id, title, price, currency, listing_media(storage_path, media_type, position)")
        .eq("id", listingId)
        .maybeSingle()
    : { data: null };
  const media = Array.isArray(listing.data?.listing_media) ? listing.data.listing_media : [];
  const photo = [...media]
    .filter((item) => item && typeof item === "object" && (item as { media_type?: string }).media_type !== "video")
    .sort((a, b) => Number((a as { position?: number }).position ?? 0) - Number((b as { position?: number }).position ?? 0))[0] as
    | { storage_path?: string }
    | undefined;
  const photoUrl = photo?.storage_path
    ? publicMediaUrl(photo.storage_path, "image", process.env.NEXT_PUBLIC_SUPABASE_URL ?? "")
    : null;
  const price = numericPrice(listing.data?.price);
  const rows = (data ?? []).map((row) => ({
    id: String(row.id),
    sender_id: row.sender_id as string | null,
    body: row.body as string | null,
    created_at: row.created_at as string | null,
    kind: row.kind as string | null,
  }));
  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-3xl font-extrabold tracking-tight">{copy.conversation}</h1>
          {presenceRow?.is_online ? <p className="text-sm font-semibold text-[var(--ok)]">{copy.online}</p> : null}
          {!presenceRow?.is_online && presenceRow?.last_seen_at ? <p className="text-sm text-muted">{copy.lastSeen}: {formatWhen(presenceRow.last_seen_at, locale)}</p> : null}
        </div>
        <div className="flex flex-wrap gap-2">
          {peer && peer !== user?.id ? (
            <form action={blockUser}>
              <input type="hidden" name="user_id" value={peer} />
              <input type="hidden" name="next" value={`/account/messages/${id}`} />
              <button className="btn btn-line h-10" type="submit">{copy.block}</button>
            </form>
          ) : null}
          <form action={deleteConversation}>
            <input type="hidden" name="conversation_id" value={id} />
            <button className="btn btn-line h-10" type="submit">{copy.deleteChat}</button>
          </form>
        </div>
      </div>
      {listingId ? (
        listing.data ? (
          <a href={`/listings/${listingId}`} className="flex items-center gap-3 rounded-2xl border border-[#E6E6E6] bg-white p-3" data-testid="chat-listing-preview">
            <span className="relative h-12 w-12 overflow-hidden rounded-xl bg-[var(--media)]">
              <ListingImage src={photoUrl} alt="" sizes="48px" emptyLabel={copy.noPhoto} errorLabel={copy.photoError} />
            </span>
            <span className="min-w-0">
              <span dir="auto" className="block truncate text-start text-sm font-extrabold">{String(listing.data.title ?? "")}</span>
              {price != null ? (
                <span className="block text-xs text-[#8E8E93]" dir="ltr">{formatPrice(price)} {String(listing.data.currency ?? "")}</span>
              ) : null}
            </span>
          </a>
        ) : (
          <p className="rounded-2xl border border-[#E6E6E6] bg-white px-3 py-3 text-sm" data-testid="chat-listing-preview">
            {locale === "ar" ? "هذا الإعلان لم يعد منشوراً." : "This ad is no longer published."}
          </p>
        )
      ) : null}
      {pageError ? <p role="alert" className="text-sm text-[var(--danger)]">{errorText(locale, pageError)}</p> : null}
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{error.message}</p> : null}
      <LiveThread id={id} userId={user?.id ?? ""} initial={rows} />
      <MessageComposer id={id} locale={locale} />
    </section>
  );
}
