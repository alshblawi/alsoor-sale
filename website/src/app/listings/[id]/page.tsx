import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { likeListing, reportContent, setListingStatus, startChat, toggleFollow } from "@/app/actions";
import { JsonLd } from "@/components/json-ld";
import { ListingGallery } from "@/components/listing-gallery";
import { ListingShareActions } from "@/components/listing-share-actions";
import { ListingImage } from "@/components/listing-image";
import { categoryLabel } from "@/lib/categories";
import { isImageOnlyListingSlug } from "@/lib/image-only-listings";
import { toEnglishDigits } from "@/lib/digits";
import { formatPrice, kuwaitListingTime } from "@/lib/format";
import { isVehicleSlug } from "@/lib/home-families";
import { listingShareMessage, openGraphImage, sellerShareText, whatsAppHref } from "@/lib/listing-share";
import { errorText, labelFrom, t } from "@/lib/i18n";
import { listingById } from "@/lib/listings";
import { brandChoices, modelChoices } from "@/lib/market-catalog";
import { publicAvatarUrl } from "@/lib/media";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";
import { SITE_URL } from "@/lib/site";
import { createClient } from "@/lib/supabase/server";

const reasons = [
  ["spam", "إزعاج", "Spam"],
  ["fraud", "احتيال", "Fraud"],
  ["prohibited_item", "ممنوع", "Prohibited"],
  ["offensive", "مسيء", "Offensive"],
  ["misleading", "مضلل", "Misleading"],
  ["wrong_category", "قسم غير صحيح", "Wrong category"],
  ["duplicate", "مكرر", "Duplicate"],
  ["other", "أخرى", "Other"],
] as const;

export async function generateMetadata({ params }: { params: Promise<{ id: string }> }): Promise<Metadata> {
  const { id } = await params;
  const listing = await listingById(id);
  if (!listing) return {};
  const photo = await openGraphImage(listing.imageUrl ?? listing.imageUrls[0]);
  const description = sellerShareText(listing.description);
  return publicMetadata({
    title: listing.title.trim(),
    description: description || listing.title.trim(),
    path: `/listings/${id}`,
    image: photo?.url ?? listing.imageUrl ?? listing.imageUrls[0],
    imageWidth: photo?.width,
    imageHeight: photo?.height,
    imageType: photo?.type,
    listing: true,
  });
}

export default async function ListingPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ error?: string; notice?: string }>;
}) {
  const { id } = await params;
  const { error, notice } = await searchParams;
  const listing = await listingById(id);
  if (!listing) notFound();
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const mine = user?.id === listing.ownerId;
  const [follow, reaction, favorite] = await Promise.all([
    user && listing.ownerId && !mine
      ? supabase.from("follows").select("id").eq("follower_id", user.id).eq("followed_user_id", listing.ownerId).maybeSingle()
      : Promise.resolve({ data: null }),
    user && !mine
      ? supabase.from("listing_reactions").select("reaction").eq("user_id", user.id).eq("listing_id", listing.id).maybeSingle()
      : Promise.resolve({ data: null }),
    user && !mine
      ? supabase.from("favorites").select("id").eq("user_id", user.id).eq("listing_id", listing.id).maybeSingle()
      : Promise.resolve({ data: null }),
  ]);
  const liked = reaction.data?.reaction === "up";
  const published = new Date(listing.createdAt);
  const dateLocale = locale === "ar" ? "ar-KW-u-nu-latn" : "en-GB";
  const publishedDate = Number.isNaN(published.getTime())
    ? ""
    : toEnglishDigits(
        new Intl.DateTimeFormat(dateLocale, {
          day: "numeric",
          month: "short",
          year: "numeric",
          timeZone: "Asia/Kuwait",
        }).format(published),
      );
  const publishedTime = Number.isNaN(published.getTime())
    ? ""
    : kuwaitListingTime(published, locale);
  const facts = [
    publishedDate ? { icon: "calendar", text: publishedDate } : null,
    publishedTime ? { icon: "clock", text: publishedTime } : null,
    listing.listingNumber != null ? { icon: "tag", text: toEnglishDigits(String(listing.listingNumber)) } : null,
    listing.viewCount != null ? { icon: "eye", text: toEnglishDigits(String(listing.viewCount)) } : null,
  ].filter((item): item is { icon: string; text: string } => item !== null);
  const following = Boolean(follow.data);
  const url = `${SITE_URL}/listings/${listing.id}`;
  const city = locale === "ar" ? listing.cityAr : listing.cityEn;
  const category = categoryLabel(listing.categorySlug, locale);
  const statusLabel = labelFrom(copy.listingStatus as Record<string, string>, listing.status);
  const avatar = publicAvatarUrl(listing.sellerAvatar, process.env.NEXT_PUBLIC_SUPABASE_URL ?? "");
  const vehicle = isVehicleSlug(listing.categorySlug);
  const ar = locale === "ar";
  const { make, model } = listing.attributes;
  const countryNames = new Intl.DisplayNames([locale], { type: "region" });
  const origin = listing.origin.map((value) =>
    value === "other" ? (ar ? "أخرى" : "Other")
      : /^[a-z]{2}$/i.test(value) ? countryNames.of(value.toUpperCase()) ?? value
      : value,
  ).join(ar ? "، " : ", ");
  const conditions: Record<string, [string, string]> = {
    new: ["New", "جديد"], used: ["Used", "مستعمل"], scrap: ["Scrap", "سكراب"],
    like_new: ["Like new", "كالجديد"], refurbished: ["Refurbished", "مجددة"], for_parts: ["For parts", "للقطع"],
  };
  const attributes: Record<string, string | null | undefined> = { ...listing.attributes };
  if (vehicle) {
    Object.assign(attributes, {
      condition: conditions[listing.condition ?? ""]?.[ar ? 1 : 0] ?? listing.condition ?? attributes.condition,
      make: make && (brandChoices(listing.categorySlug, make).find((choice) => choice.value === make)?.[locale] ?? make),
      model: model && (modelChoices(listing.categorySlug, make, model).find((choice) => choice.value === model)?.[locale] ?? model),
      year: listing.modelYear ?? attributes.year,
      mileage_value: listing.mileageText?.replace(/ mi$/, ar ? " ميل" : " mi").replace(/ km$/, ar ? " كم" : " km") ?? attributes.mileage_value ?? attributes.mileage_km,
      origin: origin || attributes.manufacturer_origin || attributes.origin,
    });
    delete attributes.mileage_km;
    delete attributes.mileage_unit;
    delete attributes.manufacturer_origin;
  }
  const specKeys = Object.keys(attributes);
  const orderedKeys = vehicle
    ? [...Object.keys(vehicleSpecIcons), ...specKeys.filter((key) => !Object.hasOwn(vehicleSpecIcons, key))]
    : specKeys;
  const specs = orderedKeys.flatMap((key) => {
    const value = attributes[key]?.trim();
    if (!value) return [];
    const spec = vehicle && Object.hasOwn(vehicleSpecIcons, key) ? vehicleSpecIcons[key] : undefined;
    return [{ key, value, label: spec ? spec[locale] : key.replaceAll("_", " "), icon: spec?.path ?? tagPath }];
  });
  let allowChat = true;
  let profilePhone: string | null = null;
  let profileWhatsapp: string | null = null;
  if (user && !mine) {
    const contact = await supabase.rpc("get_listing_contact", { p_listing_id: listing.id });
    const row = Array.isArray(contact.data) ? contact.data[0] as { allow_chat?: boolean | null; phone?: string | null; whatsapp_number?: string | null } : null;
    if (row) {
      allowChat = row.allow_chat !== false;
      profilePhone = row.phone ?? null;
      profileWhatsapp = row.whatsapp_number ?? null;
    }
  }
  const phone = listing.contactPhone || profilePhone;
  const whatsapp = (listing.contactPhone || profileWhatsapp)?.replace(/[^\d]/g, "");
  const sharePrice = listing.price == null ? null : `${formatPrice(listing.price)} ${copy.kwd}`;
  const shareMessage = listingShareMessage({
    title: listing.title,
    description: listing.description,
    price: sharePrice,
    id: listing.id,
  });
  const whatsappHref = whatsapp ? whatsAppHref(whatsapp, shareMessage) : null;
  const canChat = !mine && allowChat && listing.inAppChat && !listing.simulated;
  const hasContactActions = Boolean(phone || whatsappHref || canChat);
  return (
    <article className={`grid gap-8 lg:grid-cols-[minmax(0,1.4fr)_22rem] ${hasContactActions ? "pb-20" : ""}`}>
      <JsonLd
        data={[
          {
            "@context": "https://schema.org",
            "@type": "BreadcrumbList",
            itemListElement: [
              { "@type": "ListItem", position: 1, name: "ALSOOR", item: SITE_URL },
              { "@type": "ListItem", position: 2, name: categoryLabel(listing.categorySlug, "ar"), item: `${SITE_URL}/categories/${listing.categorySlug}` },
              { "@type": "ListItem", position: 3, name: listing.title, item: url },
            ],
          },
          {
            "@context": "https://schema.org",
            "@type": listing.simulated ? "CreativeWork" : "Product",
            name: listing.title,
            description: listing.simulated ? `${copy.sampleListing}. ${listing.description}` : listing.description,
            image: listing.imageUrls,
            url,
            offers: listing.simulated || listing.price === null
              ? undefined
              : {
                  "@type": "Offer",
                  priceCurrency: "KWD",
                  price: listing.price,
                  availability: listing.sold ? "https://schema.org/SoldOut" : "https://schema.org/InStock",
                  url,
                },
          },
        ]}
      />
      <div className="min-w-0 space-y-5">
        {error ? <p role="alert" className="rounded-xl bg-[#fff4f4] px-3 py-2 text-sm text-[var(--danger)]">{errorText(locale, error)}</p> : null}
        {notice === "reported" ? <p className="rounded-xl bg-[var(--media)] px-3 py-2 text-sm">{copy.reportSent}</p> : null}
        <ListingGallery urls={listing.imageUrls} title={listing.title} emptyLabel={copy.noPhoto} errorLabel={copy.photoError} soldLabel={listing.status === "active" ? undefined : statusLabel} />
        {listing.videoUrl ? (
          <video className="aspect-video w-full rounded-[1.4rem] bg-black" controls playsInline preload="metadata" src={listing.videoUrl} />
        ) : null}
        <header className="space-y-3">
          <div className="flex flex-wrap items-center gap-2">
            {listing.simulated ? (
              <span className="rounded-full bg-[#9f2d2d] px-2.5 py-1 text-xs font-bold text-white">{copy.sampleListing}</span>
            ) : null}
            {listing.categorySlug ? (
              <Link href={`/categories/${listing.categorySlug}`} className="text-sm font-semibold text-muted">{category}</Link>
            ) : null}
            <span className="rounded-full bg-[var(--cream)] px-2.5 py-1 text-xs font-bold">{statusLabel}</span>
          </div>
          <div className="flex items-start justify-between gap-3">
            <h1 dir="auto" className="min-w-0 flex-1 break-words text-start text-3xl font-extrabold leading-tight tracking-tight sm:text-4xl">{listing.title}</h1>
            <ListingShareActions
              id={listing.id}
              title={listing.title}
              description={listing.description}
              price={sharePrice}
              shareLabel={copy.shareListing}
              copiedLabel={copy.linkCopied}
            />
          </div>
          {listing.price === null &&
          !listing.categorySlug.startsWith("vehicles") &&
          isImageOnlyListingSlug(listing.categorySlug) ? null : (
            <p className="text-3xl font-extrabold text-brand-2">
              {listing.price === null
                ? listing.categorySlug === "vehicles" || listing.categorySlug.startsWith("vehicles-")
                  ? copy.priceNotSpecified
                  : copy.priceOnRequest
                : `${formatPrice(listing.price)} ${copy.kwd}`}
            </p>
          )}
          {city ? <p className="text-sm text-muted">{city}</p> : null}
          <div className="flex max-w-full flex-nowrap items-center gap-2 overflow-x-auto text-[12px] font-semibold leading-none text-muted [scrollbar-width:none]">
              {facts.map((fact, index) => (
                <span key={fact.icon} className="inline-flex shrink-0 items-center gap-1 whitespace-nowrap">
                  {index > 0 ? <span className="me-1 h-3 w-px bg-current opacity-30" /> : null}
                  <FactIcon name={fact.icon} />
                  <span>{fact.text}</span>
                </span>
              ))}
            <span className="inline-flex shrink-0 items-center gap-1" aria-label={locale === "ar" ? `الإعجابات: ${listing.likeCount}` : `Likes: ${listing.likeCount}`}>
              <HeartIcon filled={false} />
              <span dir="ltr" aria-hidden="true">{toEnglishDigits(String(listing.likeCount))}</span>
            </span>
            <form action={likeListing} className="shrink-0">
              <input type="hidden" name="listing_id" value={listing.id} />
              <button className="inline-flex h-11 min-w-11 items-center justify-center gap-1 rounded-[14px] border border-line px-2 aria-pressed:border-brand-2 aria-pressed:bg-brand-2/10 aria-pressed:text-brand-2" type="submit" disabled={mine || (liked ? Boolean(favorite.data) : Boolean(reaction.data))} aria-pressed={liked} aria-label={locale === "ar" ? "إعجاب وحفظ" : "Like and save"}>
                <HeartIcon filled={liked} />
              </button>
            </form>
          </div>
        </header>
        {listing.description.trim() ? (
          <p dir="auto" className="whitespace-pre-wrap text-start text-base leading-8">{listing.description}</p>
        ) : null}
        {specs.length ? (
          <dl aria-label={copy.specs} className="grid grid-cols-2 gap-x-3 gap-y-4 px-2 py-3 sm:grid-cols-3">
            {specs.map(({ key, label, value, icon }) => (
              <div key={key} className="flex min-w-0 items-center gap-2">
                <svg viewBox="0 0 24 24" aria-hidden="true" className="size-5 shrink-0 text-muted" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
                  <path d={icon} />
                </svg>
                <div className="min-w-0 break-words">
                  <dt className="text-xs text-muted">{label}</dt>
                  <dd dir="auto" className="text-start font-semibold">{value}</dd>
                </div>
              </div>
            ))}
          </dl>
        ) : null}
      </div>
      <aside className="panel h-fit space-y-4 p-5 lg:sticky lg:top-28">
        <p className="text-xs font-bold uppercase tracking-[0.16em] text-muted">{copy.seller}</p>
        <div className="flex items-center gap-3">
          <span className="relative h-14 w-14 overflow-hidden rounded-full bg-[var(--media)]">
            <ListingImage src={avatar} alt="" sizes="56px" compact emptyLabel={copy.noPhoto} errorLabel={copy.photoError} />
          </span>
          <div className="min-w-0">
            <p dir="auto" className="truncate text-start text-lg font-extrabold">{listing.sellerName}</p>
          </div>
        </div>
        {phone ? (
          <a className="block text-lg font-bold" dir="ltr" href={`tel:${phone}`}>{phone}</a>
        ) : null}
        {hasContactActions ? (
          <div className="fixed inset-x-0 bottom-[calc(4.75rem+env(safe-area-inset-bottom,0px))] z-20 border-t border-line bg-surface p-2 lg:bottom-0 lg:pb-[max(0.5rem,env(safe-area-inset-bottom))]">
            <div className="mx-auto flex max-w-xl gap-2 [&>*]:min-w-0 [&>*]:flex-1 [&_.btn]:px-1 [&_.btn]:text-sm">
              {phone ? <a className="btn bg-[#175CD3] text-white" href={`tel:${phone}`}>{copy.call}</a> : null}
              {whatsappHref ? <WhatsAppButton href={whatsappHref} label={copy.whatsapp} /> : null}
              {canChat ? (
                <form action={startChat}>
                  <input type="hidden" name="listing_id" value={listing.id} />
                  <button className="btn btn-primary w-full" type="submit">{ar ? "محادثة" : "Chat"}</button>
                </form>
              ) : null}
            </div>
          </div>
        ) : null}
        {listing.ownerId && !mine ? (
          <form action={toggleFollow}>
            <input type="hidden" name="user_id" value={listing.ownerId} />
            <button className="btn btn-line w-full" type="submit">{following ? copy.unfollow : copy.follow}</button>
          </form>
        ) : null}
        {mine ? (
          <div className="grid gap-2 border-t border-line pt-4">
            {listing.status === "active" ? <StatusButton id={listing.id} status="reserved" label={copy.markReserved} /> : null}
            {listing.status === "reserved" || listing.status === "sold" ? <StatusButton id={listing.id} status="active" label={copy.markAvailable} /> : null}
            {listing.status !== "sold" ? <StatusButton id={listing.id} status="sold" label={copy.markSold} tone="danger" /> : null}
            <Link href={`/account/listings/${listing.id}/edit`} className="btn btn-line w-full">{copy.edit}</Link>
          </div>
        ) : user ? (
          <form action={reportContent} className="space-y-2 border-t border-line pt-4">
            <p className="text-sm font-semibold">{copy.report}</p>
            <input type="hidden" name="target_type" value="listing" />
            <input type="hidden" name="target_id" value={listing.id} />
            <select name="reason" className="field" defaultValue="misleading">
              {reasons.map(([value, ar, en]) => <option key={value} value={value}>{locale === "ar" ? ar : en}</option>)}
            </select>
            <textarea name="details" maxLength={1000} className="field" placeholder={copy.reportDetails} />
            <button className="btn btn-line w-full" type="submit">{copy.report}</button>
          </form>
        ) : null}
      </aside>
    </article>
  );
}

function FactIcon({ name }: { name: string }) {
  const common = { viewBox: "0 0 24 24", "aria-hidden": true, className: "h-3.5 w-3.5 shrink-0", fill: "none", stroke: "currentColor", strokeWidth: 1.8 };
  if (name === "clock") {
    return <svg {...common}><circle cx="12" cy="12" r="8" /><path d="M12 8v5l3 2" /></svg>;
  }
  if (name === "tag") {
    return <svg {...common}><path d="M4 12V5h7l9 9-7 7z" /><circle cx="8.5" cy="8.5" r="1" fill="currentColor" stroke="none" /></svg>;
  }
  if (name === "eye") {
    return <svg {...common}><path d="M2 12s4-6 10-6 10 6 10 6-4 6-10 6S2 12 2 12z" /><circle cx="12" cy="12" r="2.5" /></svg>;
  }
  return <svg {...common}><rect x="4" y="5" width="16" height="15" rx="2" /><path d="M8 3.5v3M16 3.5v3M4 10h16" /></svg>;
}

const tagPath = "M4 12V5h7l9 9-7 7z M8 8h1";

const vehicleSpecIcons: Record<string, { ar: string; en: string; path: string }> = {
  interior_color: { ar: "اللون الداخلي", en: "Interior color", path: "M12 3c-5 0-9 4-9 9s4 9 9 9h1a2 2 0 0 0 1-4c-1-.5-.5-2 1-2h3a3 3 0 0 0 3-3c0-5-4-9-9-9Z M7 11h.1 M10 7h.1 M15 7h.1" },
  mileage_value: { ar: "عداد المسافات", en: "Mileage", path: "M4 17a9 9 0 1 1 16 0H4z M12 14l4-5 M7 12h1 M16 12h1" },
  exterior_color: { ar: "اللون الخارجي", en: "Exterior color", path: "M4 4h13v6H4z M17 7h3v6h-8v3 M10 16h4v5h-4z" },
  year: { ar: "سنة الصنع", en: "Model year", path: "M4 5h16v15H4z M8 3v4 M16 3v4 M4 10h16" },
  transmission: { ar: "ناقل الحركة", en: "Transmission", path: "M6 5v14 M12 5v14 M18 5v7H6" },
  cylinders: { ar: "عدد السلندرات", en: "Cylinders", path: "M4 6h4v12H4z M10 6h4v12h-4z M16 6h4v12h-4z" },
  sunroof: { ar: "فتحة السقف", en: "Sunroof", path: "M4 19v-5l4-6h8l4 6v5 M4 15h16 M9 4h6" },
  fuel_type: { ar: "نوع الوقود", en: "Fuel", path: "M5 21V4h9v17 M3 21h13 M7 8h5 M14 14h2v3a2 2 0 0 0 4 0V9l-2-2" },
  seat_material: { ar: "خامة المقاعد", en: "Seat material", path: "M7 4h3l2 9h6a2 2 0 0 1 0 4H9L7 4z M8 20h11" },
  body_style: { ar: "شكل الهيكل", en: "Body style", path: "M4 17v-4l3-6h10l3 6v4H4z M4 13h16 M6 17v3 M18 17v3" },
  origin: { ar: "بلد المنشأ", en: "Country of origin", path: "M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z M3 12h18 M12 3c-4 5-4 13 0 18m0-18c4 5 4 13 0 18" },
  body_condition: { ar: "حالة الهيكل", en: "Body condition", path: "M5 4h14v16H5z M8 12l3 3 5-6" },
  condition: { ar: "الحالة", en: "Condition", path: "M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z M8 12l3 3 5-6" },
  make: { ar: "الشركة المصنعة", en: "Make", path: "M4 20V8l5 3V8l5 3V5h6v15H4z M8 16h1 M12 16h1 M16 16h1" },
  model: { ar: "الطراز", en: "Model", path: tagPath },
};

function HeartIcon({ filled }: { filled: boolean }) {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true" className="h-[18px] w-[18px]" fill={filled ? "currentColor" : "none"} stroke="currentColor" strokeWidth="1.8">
      <path d="M20.8 4.6a5.6 5.6 0 0 0-7.9 0l-.9.9-.9-.9a5.6 5.6 0 0 0-7.9 7.9l8.8 8.8 8.8-8.8a5.6 5.6 0 0 0 0-7.9Z" />
    </svg>
  );
}

function WhatsAppButton({ href, label }: { href: string; label: string }) {
  return (
    <a className="btn bg-[#1B8A3E] text-white" href={href} target="_blank" rel="noreferrer">
      <svg viewBox="0 0 24 24" aria-hidden="true" className="h-5 w-5 fill-current">
        <path d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 0 1-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 0 1-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 0 1 2.893 6.994c-.003 5.45-4.435 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0 0 12.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 0 0 5.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 0 0-3.48-8.413z" />
      </svg>
      {label}
    </a>
  );
}

function StatusButton({ id, status, label, tone }: { id: string; status: string; label: string; tone?: "danger" }) {
  return (
    <form action={setListingStatus}>
      <input type="hidden" name="listing_id" value={id} />
      <input type="hidden" name="status" value={status} />
      <button className={`btn w-full ${tone === "danger" ? "bg-[#9f2d2d] text-white" : "btn-line"}`} type="submit">{label}</button>
    </form>
  );
}
