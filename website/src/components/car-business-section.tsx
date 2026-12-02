import Link from "next/link";
import { CategoryIconFrame } from "@/components/category-photo";
import { carBusinessCopy, carBusinessDirectoryPath } from "@/lib/car-businesses";
import type { Locale } from "@/lib/i18n";

export function CarBusinessSection({ locale }: { locale: Locale }) {
  const copy = carBusinessCopy(locale);
  const featured = [
    { href: "/categories/vehicles-new-cars", label: copy.fresh, slug: "vehicles-new-cars" },
    { href: "/categories/vehicles-used-cars", label: copy.used, slug: "vehicles-used-cars" },
  ];
  const offices = [
    { href: carBusinessDirectoryPath("dealership"), label: copy.dealerships, slug: "vehicles-dealerships" },
    { href: carBusinessDirectoryPath("agency"), label: copy.agencies, slug: "vehicles-agencies" },
    { href: carBusinessDirectoryPath("rental"), label: copy.rentals, slug: "vehicles-rentals" },
  ];
  const card = (item: { href: string; label: string; slug: string }) => (
    <li key={item.href}>
      <Link href={item.href} className="flex h-full flex-col gap-2">
        <CategoryIconFrame slug={item.slug} en={item.label} ar={item.label} alt="" className="aspect-square rounded-[20px]" />
        <span className="line-clamp-2 text-center text-[13px] font-semibold leading-4">{item.label}</span>
      </Link>
    </li>
  );
  return (
    <section className="space-y-3" data-section="cars">
      <ul className="grid max-w-xl grid-cols-2 gap-3">{featured.map(card)}</ul>
      <h2 className="text-lg font-extrabold">{copy.cars}</h2>
      <ul className="grid max-w-2xl grid-cols-3 gap-3">{offices.map(card)}</ul>
    </section>
  );
}
