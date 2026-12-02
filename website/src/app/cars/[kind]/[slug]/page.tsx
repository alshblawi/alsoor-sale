import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { BusinessCarGrid } from "@/components/business-car-cards";
import { businessIsPublic, carBusinessBySlug, carBusinessCopy, carBusinessDirectoryPath, carBusinessKindFromPath, carBusinessTitle } from "@/lib/car-businesses";
import { carBusinessPlaceholder, carBusinessPublicName, dialBusinessPhone, localBusinessPhone, whatsAppBusinessPhone } from "@/lib/car-business-ownership";
import { listingsForCarBusiness } from "@/lib/listings";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ kind: string; slug: string }>;
}): Promise<Metadata> {
  const { kind, slug } = await params;
  const parsed = carBusinessKindFromPath(kind);
  const business = parsed ? await carBusinessBySlug(slug) : null;
  if (!business || business.kind !== parsed) return {};
  const { locale } = await requestPreferences();
  const title = carBusinessPublicName(business.kind, business.name, locale);
  return publicMetadata({
    title,
    description: business.description || title,
    path: `${carBusinessDirectoryPath(parsed)}/${slug}`,
  });
}

export default async function CarBusinessProfilePage({
  params,
}: {
  params: Promise<{ kind: string; slug: string }>;
}) {
  const { kind, slug } = await params;
  const parsed = carBusinessKindFromPath(kind);
  if (!parsed) notFound();
  const business = await carBusinessBySlug(slug);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const owner = user?.id === business?.ownerId;
  if (!business || business.kind !== parsed || (!businessIsPublic(business) && !owner)) notFound();
  const { locale } = await requestPreferences();
  const copy = carBusinessCopy(locale);
  const cars = await listingsForCarBusiness(business.id);
  const title = carBusinessPublicName(business.kind, business.name, locale);
  const localPhone = localBusinessPhone(business.phone);
  const dial = dialBusinessPhone(business.phone);
  const whatsApp = whatsAppBusinessPhone(business.phone);
  return (
    <section className="mx-auto max-w-5xl space-y-6">
      <p className="text-sm text-muted">
        <Link href={carBusinessDirectoryPath(parsed)} className="font-semibold">
          {carBusinessTitle(parsed, copy)}
        </Link>
      </p>
      <header className="panel space-y-4 p-6">
        <div className="flex items-start gap-4">
          <span className="flex h-24 w-24 shrink-0 items-center justify-center overflow-hidden rounded-3xl border border-line bg-surface">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={business.logoUrl ?? carBusinessPlaceholder(business.kind)} alt="" className="h-full w-full object-contain" />
          </span>
          <div className="min-w-0 space-y-1">
            <h1 className="break-words text-2xl font-extrabold leading-tight">{title}</h1>
            {business.kind === "agency" ? <p className="text-sm font-bold text-brand">{copy.official}</p> : null}
          </div>
        </div>
        {business.description ? (
          <p className="whitespace-pre-wrap break-words text-sm leading-6">{business.description}</p>
        ) : null}
        {business.location ? <p className="break-words text-sm">{business.location}</p> : null}
        {localPhone && dial && whatsApp ? (
          <p className="flex flex-wrap items-center gap-3 text-sm">
            <a className="font-bold" dir="ltr" href={`tel:${dial}`}>{localPhone}</a>
            <a className="font-bold" href={`https://wa.me/${whatsApp}`} target="_blank" rel="noreferrer">{locale === "en" ? "WhatsApp" : "واتساب"}</a>
          </p>
        ) : null}
      </header>
      {cars.error ? (
        <p role="alert" className="text-sm text-[var(--danger)]">{cars.error}</p>
      ) : cars.listings.length === 0 ? (
        <p className="text-sm text-muted">{copy.profileEmpty}</p>
      ) : (
        <BusinessCarGrid listings={cars.listings} locale={locale} />
      )}
    </section>
  );
}
