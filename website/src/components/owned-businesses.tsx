import { carBusinessCopy, type CarBusiness } from "@/lib/car-businesses";
import { carBusinessPublicName } from "@/lib/car-business-ownership";

export function OwnedBusinesses({
  businesses,
  error,
  locale,
}: {
  businesses: CarBusiness[];
  error: string | null;
  locale: "ar" | "en";
}) {
  const copy = carBusinessCopy(locale);
  if (error) {
    return (
      <p className="w-full text-center text-sm" role="alert">
        {locale === "ar" ? "تعذر تحميل الأنشطة." : "Businesses could not be loaded."}
      </p>
    );
  }
  if (businesses.length === 0) return null;
  return (
    <section className="flex w-full flex-col items-center gap-4">
      <h2 className="text-center text-lg font-extrabold">
        {locale === "ar" ? "إدارة أنشطتي" : "My businesses"}
      </h2>
      {businesses.map((business) => (
        <div key={business.id} className="flex w-full flex-col items-center gap-1">
          {business.logoUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={business.logoUrl} alt="" className="h-14 w-14 rounded-2xl object-cover" />
          ) : null}
          <p className="text-center font-bold">{carBusinessPublicName(business.kind, business.name, locale)}</p>
          <p className="text-center text-sm text-muted">
            {business.kind === "agency" ? copy.agency : business.kind === "rental" ? copy.rental : copy.dealership}
          </p>
          <a href={`/account/car-business?id=${business.id}`} className="business-glass">
            {business.kind === "agency"
              ? locale === "ar" ? "إدارة الوكالة" : "Manage agency"
              : business.kind === "rental"
                ? locale === "ar" ? "إدارة مكتب التأجير" : "Manage rental office"
                : locale === "ar" ? "إدارة المكتب" : "Manage office"}
          </a>
        </div>
      ))}
    </section>
  );
}
