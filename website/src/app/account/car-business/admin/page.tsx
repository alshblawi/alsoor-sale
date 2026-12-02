import Link from "next/link";
import { redirect } from "next/navigation";
import { reviewCarBusiness, saveCarBusiness } from "@/app/actions";
import { CarBusinessSubmit } from "@/components/car-business-submit";
import { DeleteCarBusiness } from "@/components/delete-car-business";
import { carBusinessErrorText, createdCarBusinessMessage, localBusinessPhone } from "@/lib/car-business-ownership";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

type BusinessRow = {
  id: string;
  name: string;
  kind: string;
  phone: string | null;
  status: string;
  approval_status: string;
  description: string | null;
  deleted_at?: string | null;
  profiles?: { user_number?: number | null } | { user_number?: number | null }[] | null;
};

export const dynamic = "force-dynamic";

export default async function AdminCarBusinessesPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; notice?: string; kind?: string; compose?: string; edit?: string; q?: string }>;
}) {
  const query = await searchParams;
  const { locale } = await requestPreferences();
  const arabic = locale !== "en";
  const supabase = await createClient();
  const admin = await supabase.rpc("current_user_is_admin");
  if (admin.data !== true) redirect("/account");
  const adminColumns = "id, name, kind, phone, status, approval_status, description, deleted_at, profiles!car_businesses_owner_id_fkey(user_number)";
  let request = supabase
    .from("car_businesses")
    .select(adminColumns)
    .in("kind", ["dealership", "agency", "rental"])
    .order("name");
  const needle = query.q?.trim().replace(/[%_]/g, "") ?? "";
  if (needle) request = request.ilike("name", `%${needle}%`);
  const listed = await request.limit(200);
  const fallback = listed.error && /deleted_at|profiles/i.test(listed.error.message)
    ? await supabase
        .from("car_businesses")
        .select("id, name, kind, phone, status, approval_status, description")
        .in("kind", ["dealership", "agency", "rental"])
        .order("name")
        .ilike("name", needle ? `%${needle}%` : "%")
        .limit(200)
    : null;
  const loaded = fallback ?? listed;
  const rows = ((loaded.data ?? []) as unknown as BusinessRow[]);
  const editing = rows.find((row) => row.id === query.edit);
  const composing = query.compose === "1" || editing != null;
  return (
    <section className="mx-auto max-w-2xl space-y-4">
      <div className="flex items-center justify-between gap-3">
        <h1 className="text-2xl font-extrabold">{arabic ? "إدارة مكاتب ووكالات السيارات" : "Dealerships and agencies"}</h1>
        {composing ? (
          <Link className="text-sm font-bold" href="/account/car-business/admin">{arabic ? "القائمة" : "List"}</Link>
        ) : (
          <Link className="btn btn-primary" href="/account/car-business/admin?compose=1">{arabic ? "إضافة مكتب / وكالة" : "Add dealership / agency"}</Link>
        )}
      </div>
      {query.error ? <p role="alert" className="text-sm text-[var(--danger)]">{carBusinessErrorText(query.error, arabic ? "ar" : "en")}</p> : null}
      {query.notice === "created" ? (
        <p className="text-sm font-bold text-[var(--ok)]">{createdCarBusinessMessage(query.kind ?? "dealership", arabic ? "ar" : "en")}</p>
      ) : null}
      {query.notice === "saved" ? <p className="text-sm font-bold text-[var(--ok)]">{arabic ? "تم الحفظ." : "Saved."}</p> : null}
      {query.notice === "deleted" ? <p className="text-sm font-bold text-[var(--ok)]">{arabic ? "تم حذف النشاط بنجاح" : "The business was removed."}</p> : null}
      {query.notice === "restored" ? <p className="text-sm font-bold text-[var(--ok)]">{arabic ? "تم استعادة النشاط" : "The business was restored."}</p> : null}
      {composing && !editing ? (
        <form action={saveCarBusiness} className="panel space-y-4 p-6">
          <input type="hidden" name="next" value="admin" />
          <input type="hidden" name="create" value="1" />
          <fieldset className="space-y-2">
            <legend className="text-sm font-semibold">{arabic ? "النوع" : "Type"}</legend>
            <label className="flex gap-2 text-sm">
              <input type="radio" name="kind" value="dealership" defaultChecked />
              {arabic ? "مكتب سيارات" : "Car dealership"}
            </label>
            <label className="flex gap-2 text-sm">
              <input type="radio" name="kind" value="agency" />
              {arabic ? "وكالة سيارات" : "Official car agency"}
            </label>
            <label className="flex gap-2 text-sm">
              <input type="radio" name="kind" value="rental" />
              {arabic ? "مكتب تأجير سيارات" : "Car rental office"}
            </label>
          </fieldset>
          <label className="block space-y-1 text-sm font-semibold">
            <span>{arabic ? "رقم المستخدم الظاهر في الملف" : "Owner profile number"}</span>
            <input name="owner" required inputMode="numeric" pattern="[0-9]+" className="field" />
          </label>
          <CarBusinessSubmit label={arabic ? "إنشاء" : "Create"} />
        </form>
      ) : composing && editing ? (
        <form action={saveCarBusiness} className="panel space-y-4 p-6">
          <input type="hidden" name="next" value="admin" />
          <input type="hidden" name="id" value={editing.id} />
          <input type="hidden" name="kind" value={editing.kind} />
          <label className="block space-y-1 text-sm font-semibold">
            <span>{arabic ? "الاسم" : "Name"}</span>
            <input name="name" required minLength={2} maxLength={80} defaultValue={editing.name === "setup-pending" ? "" : editing.name} className="field" />
          </label>
          <label className="block space-y-1 text-sm font-semibold">
            <span>{arabic ? "الهاتف (اختياري)" : "Phone (optional)"}</span>
            <input name="phone" defaultValue={localBusinessPhone(editing.phone) ?? ""} dir="ltr" placeholder="12345678" className="field" />
          </label>
          <label className="block space-y-1 text-sm font-semibold">
            <span>{arabic ? "النبذة (اختياري)" : "About (optional)"}</span>
            <textarea name="description" maxLength={2000} rows={3} defaultValue={editing.description ?? ""} className="field" />
          </label>
          <button className="btn btn-primary" type="submit">{arabic ? "حفظ" : "Save"}</button>
        </form>
      ) : (
        <>
          <form className="flex gap-2" action="/account/car-business/admin">
            <input name="q" defaultValue={needle} placeholder={arabic ? "ابحث بالاسم" : "Search by name"} className="field" />
            <button className="btn btn-line" type="submit">{arabic ? "بحث" : "Search"}</button>
          </form>
          {loaded.error ? <p role="alert" className="text-sm text-[var(--danger)]">{loaded.error.message}</p> : null}
          <ul className="space-y-3">
            {rows.map((row) => (
              <li key={row.id} className="panel space-y-2 p-4">
                <div className="flex items-center justify-between gap-3">
                  <h2 className="font-bold">{row.name === "setup-pending" ? (arabic ? "بانتظار استكمال المالك" : "Waiting for the owner") : row.name}</h2>
                  <Link className="text-sm font-bold" href={`/account/car-business/admin?edit=${row.id}`}>{arabic ? "تعديل" : "Edit"}</Link>
                </div>
                <p className="text-sm text-muted">
                  {row.kind === "agency" ? (arabic ? "وكالة سيارات" : "Official agency") : row.kind === "rental" ? (arabic ? "مكتب تأجير سيارات" : "Car rental office") : (arabic ? "مكتب سيارات" : "Car dealership")}
                  {localBusinessPhone(row.phone) ? ` · ${localBusinessPhone(row.phone)}` : ""}
                  {` · ${row.status}`}
                  {row.kind === "agency" ? ` · ${row.approval_status}` : ""}
                  {ownerNumber(row) == null ? "" : arabic ? ` · المالك ${ownerNumber(row)}` : ` · Owner ${ownerNumber(row)}`}
                </p>
                <div className="flex flex-wrap gap-2">
                  {row.kind === "agency" && row.approval_status !== "approved" ? (
                    <form action={reviewCarBusiness}>
                      <input type="hidden" name="id" value={row.id} />
                      <input type="hidden" name="decision" value="approved" />
                      <button className="btn btn-primary" type="submit">{arabic ? "اعتماد" : "Approve"}</button>
                    </form>
                  ) : null}
                  <DeleteCarBusiness id={row.id} arabic={arabic} deleted={Boolean(row.deleted_at)} />
                  {row.deleted_at ? null : row.status === "active" ? (
                    <form action={reviewCarBusiness}>
                      <input type="hidden" name="id" value={row.id} />
                      <input type="hidden" name="decision" value="suspended" />
                      <button className="btn btn-line" type="submit">{arabic ? "إيقاف" : "Deactivate"}</button>
                    </form>
                  ) : (
                    <form action={reviewCarBusiness}>
                      <input type="hidden" name="id" value={row.id} />
                      <input type="hidden" name="decision" value="active" />
                      <button className="btn btn-line" type="submit">{arabic ? "تفعيل" : "Activate"}</button>
                    </form>
                  )}
                </div>
              </li>
            ))}
          </ul>
        </>
      )}
    </section>
  );
}

function ownerNumber(row: BusinessRow) {
  const profile = Array.isArray(row.profiles) ? row.profiles[0] : row.profiles;
  return typeof profile?.user_number === "number" ? profile.user_number : null;
}
