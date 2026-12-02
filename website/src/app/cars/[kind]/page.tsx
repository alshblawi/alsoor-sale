import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { carBusinessCopy, carBusinessDirectoryPath, carBusinessKindFromPath, carBusinessTitle, listCarBusinesses } from "@/lib/car-businesses";
import { carBusinessPlaceholder, carBusinessPublicName } from "@/lib/car-business-ownership";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const dynamic = "force-dynamic";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ kind: string }>;
}): Promise<Metadata> {
  const { kind } = await params;
  const parsed = carBusinessKindFromPath(kind);
  if (!parsed) return {};
  const copy = carBusinessCopy("ar");
  const title = carBusinessTitle(parsed, copy);
  return publicMetadata({ title, description: title, path: carBusinessDirectoryPath(parsed) });
}

export default async function CarBusinessDirectoryPage({
  params,
  searchParams,
}: {
  params: Promise<{ kind: string }>;
  searchParams: Promise<{ q?: string }>;
}) {
  const { kind } = await params;
  const parsed = carBusinessKindFromPath(kind);
  if (!parsed) notFound();
  const { q } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = carBusinessCopy(locale);
  const title = carBusinessTitle(parsed, copy);
  const listed = await listCarBusinesses(parsed, q ?? "");
  return (
    <section className="mx-auto max-w-5xl space-y-5">
      <header className="space-y-1">
        <p className="text-sm text-muted">
          <Link href="/categories/vehicles" className="font-semibold">
            {copy.cars}
          </Link>
        </p>
        <h1 className="text-2xl font-extrabold">{title}</h1>
        {parsed === "rental" ? (
          <p>
            <Link href="/categories/vehicles-rentals" className="font-semibold">{copy.rental}</Link>
          </p>
        ) : null}
      </header>
      <form className="flex gap-2" action={carBusinessDirectoryPath(parsed)}>
        <input name="q" defaultValue={q ?? ""} placeholder={copy.search} aria-label={copy.search} className="field" />
        <button className="btn btn-primary" type="submit">{copy.search}</button>
      </form>
      {listed.error ? (
        <p role="alert" className="text-sm text-[var(--danger)]">{listed.error}</p>
      ) : listed.businesses.length === 0 ? (
        <p className="text-sm text-muted">{copy.empty}</p>
      ) : (
        <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
          {listed.businesses.map((business) => (
            <li key={business.id}>
              <Link href={`${carBusinessDirectoryPath(business.kind)}/${business.slug}`} className="panel flex h-full flex-col items-center gap-3 p-4 text-center">
                <span className="flex h-20 w-20 items-center justify-center overflow-hidden rounded-2xl border border-[#E6E6E6] bg-[var(--surface)]">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={business.logoUrl ?? carBusinessPlaceholder(business.kind)} alt="" className="h-full w-full object-contain" />
                </span>
                <span className="line-clamp-2 font-bold">{carBusinessPublicName(business.kind, business.name, locale)}</span>
                {business.kind === "agency" ? <span className="text-xs font-semibold text-brand">{copy.official}</span> : null}
              </Link>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
