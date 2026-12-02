import Link from "next/link";
import { redirect } from "next/navigation";
import { CarBusinessEditor } from "@/components/car-business-editor";
import { carBusinessErrorText, localBusinessPhone, unfinishedCarBusinessName } from "@/lib/car-business-ownership";
import { carBusinessCopy, loadOwnCarBusinesses } from "@/lib/car-businesses";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function ManageCarBusinessPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; notice?: string; id?: string }>;
}) {
  const { error, notice, id } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = carBusinessCopy(locale);
  const arabic = locale !== "en";
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect("/auth/sign-in?next=/account/car-business");
  const loaded = await loadOwnCarBusinesses();
  const businesses = loaded.businesses;
  const business = businesses.find((item) => item.id === id) ?? (id ? null : businesses.length === 1 ? businesses[0] : null);
  const kindLabel = business?.kind === "agency"
    ? (arabic ? "إدارة وكالتي" : "Manage my agency")
    : business?.kind === "rental"
      ? (arabic ? "إدارة مكتب التأجير" : "Manage my rental office")
      : business?.kind === "dealership"
        ? (arabic ? "إدارة مكتبي" : "Manage my dealership")
        : copy.manage;
  const cars = business
    ? await supabase.from("listings").select("id, title, status, price_kwd").eq("car_business_id", business.id).eq("owner_id", user.id).order("created_at", { ascending: false })
    : { data: [] as { id: string; title: string | null; status: string | null; price_kwd: number | null }[] };
  const visibleName = business && business.name !== unfinishedCarBusinessName ? business.name : "";
  const detailsLabel = business?.kind === "agency"
    ? (arabic ? "تعديل بيانات الوكالة" : "Edit agency details")
    : business?.kind === "rental"
      ? (arabic ? "تعديل بيانات مكتب التأجير" : "Edit rental office details")
      : (arabic ? "تعديل بيانات المكتب" : "Edit dealership details");
  const carsLabel = business?.kind === "agency"
    ? (arabic ? "سيارات الوكالة" : "Agency cars")
    : business?.kind === "rental"
      ? (arabic ? "سيارات مكتب التأجير" : "Rental office cars")
      : (arabic ? "سيارات المكتب" : "Dealership cars");
  if (!business && businesses.length > 1) {
    return (
      <section className="mx-auto max-w-xl space-y-4">
        <h1 className="text-2xl font-extrabold">{copy.manage}</h1>
        <ul className="space-y-2">
          {businesses.map((item) => (
            <li key={item.id}>
              <Link className="font-bold" href={`/account/car-business?id=${item.id}`}>
                {item.kind === "agency" ? (arabic ? "إدارة وكالتي" : "Manage my agency") : item.kind === "rental" ? (arabic ? "إدارة مكتب التأجير" : "Manage my rental office") : (arabic ? "إدارة مكتبي" : "Manage my dealership")}
              </Link>
            </li>
          ))}
        </ul>
      </section>
    );
  }
  return (
    <section className="mx-auto max-w-xl space-y-5">
      <h1 className="text-2xl font-extrabold">{kindLabel}</h1>
      {error ? <p role="alert" className="text-sm text-[var(--danger)]">{carBusinessErrorText(error, arabic ? "ar" : "en")}</p> : null}
      {notice === "car" ? <p className="text-sm font-bold">{arabic ? "تم حفظ إعلان السيارة." : "The car advertisement was saved."}</p> : null}
      {loaded.error ? (
        <div className="panel space-y-3 p-6">
          <p role="alert">{arabic ? "تعذر تحميل بيانات النشاط." : "The business details could not be loaded."}</p>
          <Link className="btn btn-primary" href={id ? `/account/car-business?id=${id}` : "/account/car-business"}>
            {arabic ? "إعادة المحاولة" : "Retry"}
          </Link>
        </div>
      ) : !business ? (
        <div className="panel space-y-3 p-6">
          <p>{copy.companyRequired}</p>
        </div>
      ) : (
        <div className="space-y-4">
          {business.status === "suspended" ? (
            <p className="text-center text-sm font-bold">{arabic ? "هذا النشاط موقوف." : "This business is suspended."}</p>
          ) : null}
          <CarBusinessEditor
            key={`${business.id}:${visibleName}:${localBusinessPhone(business.phone) ?? ""}:${business.location ?? ""}:${business.description}:${business.logoUrl ?? ""}`}
            business={{
              id: business.id,
              name: visibleName,
              description: business.description,
              phone: localBusinessPhone(business.phone) ?? "",
              location: business.location ?? "",
              logoUrl: business.logoUrl,
            }}
            arabic={arabic}
            detailsLabel={detailsLabel}
            saved={notice === "saved"}
            addCarHref={`/account/car-business/car?business=${business.id}`}
          />
          <section className="space-y-3">
            <h2 className="text-lg font-extrabold">{carsLabel}</h2>
            {(cars.data ?? []).length === 0 ? (
              <p className="text-sm text-muted">{arabic ? "لم تُضف سيارات بعد." : "No cars have been added yet."}</p>
            ) : (
              <ul className="space-y-2">
                {(cars.data ?? []).map((car) => (
                  <li key={car.id} className="panel flex items-center justify-between gap-3 p-4">
                    <div>
                      <p className="font-bold">{car.title}</p>
                      <p className="text-sm text-muted">{car.status}{car.price_kwd != null ? ` · ${car.price_kwd} KWD` : ""}</p>
                    </div>
                    <Link href={`/account/car-business/car?business=${business.id}&listing=${car.id}`} className="text-sm font-bold">{arabic ? "تعديل" : "Edit"}</Link>
                  </li>
                ))}
              </ul>
            )}
          </section>
        </div>
      )}
    </section>
  );
}
