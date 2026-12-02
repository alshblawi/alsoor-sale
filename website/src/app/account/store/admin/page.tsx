import Link from "next/link";
import { redirect } from "next/navigation";
import { retireExternalStore, setExternalStoreVisibility } from "@/app/stores/actions";
import { ExternalStoreForm } from "@/components/external-store-form";
import { storeImageUrl } from "@/lib/digital-stores";
import { compareStoresByDisplayOrder, readStorePages } from "@/lib/store-order";
import { storeSaveNotice } from "@/lib/store-notices";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

type StoreRow = {
  id: string;
  name: string;
  slug: string;
  status: string;
  logo_path: string | null;
  external_website_url: string | null;
  display_order: number | null;
};

export default async function AdminStoresPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; notice?: string; compose?: string; edit?: string; filter?: string }>;
}) {
  const { locale } = await requestPreferences();
  const query = await searchParams;
  const arabic = locale !== "en";
  const supabase = await createClient();
  const access = await supabase.rpc("admin_directory_access");
  if (access.error) {
    return (
      <section className="space-y-3">
        <h1 className="text-2xl font-extrabold">{arabic ? "المتاجر الرقمية" : "Digital stores"}</h1>
        <p className="text-sm text-[var(--danger)]">
          {arabic
            ? "إدارة المتاجر غير متاحة قبل تطبيق ترحيل دليل المتاجر الخارجية."
            : "Store management is unavailable until the external directory migration is applied."}
        </p>
      </section>
    );
  }
  if (access.data !== true) redirect("/account");
  const loaded = await readStorePages<StoreRow>((from, to) =>
    supabase
      .from("digital_stores")
      .select("id, name, slug, status, logo_path, external_website_url, display_order")
      .order("display_order", { ascending: true })
      .order("id", { ascending: true })
      .range(from, to),
  );
  const stores = [...loaded.rows].sort(compareStoresByDisplayOrder);
  const editing = stores.find((store) => store.id === query.edit);
  const composing = query.compose === "1" || (query.edit != null && query.edit !== "");
  const filter = query.filter === "published" || query.filter === "hidden" ? query.filter : "all";
  const visible = stores.filter((store) =>
    filter === "published" ? store.status === "active" : filter === "hidden" ? store.status !== "active" : true,
  );
  const message =
    query.error === "invalid_store_website"
      ? arabic
        ? "أدخل عنوان موقع عام يبدأ بـ https."
        : "Enter a public HTTPS website address."
      : query.error === "store_logo"
        ? arabic
          ? "اختر شعاراً بصيغة JPEG أو PNG أو WebP وأقل من 8 ميغابايت."
          : "Choose a JPEG, PNG, or WebP logo under 8 MB."
        : query.error === "store_name"
          ? arabic
            ? "أدخل اسم متجر من حرفين إلى 80 حرفاً."
            : "Enter a store name between 2 and 80 characters."
          : query.error;
  return (
    <section className="space-y-3">
      <div className="flex items-center justify-between gap-3">
        <h1 className="text-2xl font-extrabold">{arabic ? "المتاجر الرقمية" : "Digital stores"}</h1>
        {composing ? (
          <Link className="text-sm font-bold" href={`/account/store/admin${filter === "all" ? "" : `?filter=${filter}`}`}>
            {arabic ? "القائمة" : "List"}
          </Link>
        ) : (
          <span className="flex flex-wrap items-center gap-2">
            <Link className="btn btn-line" href="/account/store/admin/order">
              {arabic ? "ترتيب المتاجر" : "Store Order"}
            </Link>
            <Link className="btn btn-primary" href="/account/store/admin?compose=1">
              {arabic ? "+ إضافة متجر" : "+ Add store"}
            </Link>
          </span>
        )}
      </div>
      {message ? <p className="text-sm text-[var(--danger)]">{message}</p> : null}
      {query.notice === "created" || query.notice === "updated" ? (
        <p className="rounded-xl bg-[#1B7F3A] px-4 py-2 text-sm font-bold text-white">
          {storeSaveNotice(locale, query.notice === "created")}
        </p>
      ) : null}
      {composing ? (
        <ExternalStoreForm
          locale={locale}
          store={
            editing
              ? {
                  id: editing.id,
                  name: editing.name,
                  status: editing.status,
                  external_website_url: editing.external_website_url,
                  logo_path: editing.logo_path,
                  display_order: editing.display_order,
                }
              : undefined
          }
        />
      ) : (
        <>
          <div className="flex flex-wrap gap-2 text-sm font-bold">
            {(
              [
                ["all", arabic ? "الكل" : "All"],
                ["published", arabic ? "المنشورة" : "Published"],
                ["hidden", arabic ? "المخفية" : "Hidden"],
              ] as const
            ).map(([value, label]) => (
              <Link
                key={value}
                href={value === "all" ? "/account/store/admin" : `/account/store/admin?filter=${value}`}
                className={`rounded-full px-3 py-1 ${filter === value ? "bg-[#22C55E] text-white" : "bg-[var(--icon-plate)] text-muted"}`}
              >
                {label}
              </Link>
            ))}
          </div>
          <ul className="space-y-2">
            {visible.map((store) => {
              const published = store.status === "active";
              const logo = storeImageUrl(store.logo_path);
              return (
                <li key={store.id} className="flex items-center gap-3 rounded-2xl border border-line bg-[var(--panel)] px-3 py-2">
                  {logo ? (
                    // Logos are remote storage objects already sized for a small card.
                    // eslint-disable-next-line @next/next/no-img-element
                    <img src={logo} alt="" className="h-12 w-12 rounded-xl bg-[var(--icon-plate)] object-contain p-1" />
                  ) : (
                    <span className="h-12 w-12 rounded-xl bg-[var(--icon-plate)]" />
                  )}
                  <span className="min-w-0 flex-1">
                    <span className="block truncate font-bold">{store.name}</span>
                    <span className="block truncate text-xs" dir="ltr">{store.external_website_url}</span>
                    <span className={`text-xs font-bold ${published ? "text-[#1B7F3A]" : "text-[#C62828]"}`}>
                      {published ? (arabic ? "منشور" : "Published") : arabic ? "مخفي" : "Hidden"}
                    </span>
                  </span>
                  <Link className="text-sm font-bold" href={`/account/store/admin?edit=${store.id}`}>
                    {arabic ? "تعديل" : "Edit"}
                  </Link>
                  <form action={setExternalStoreVisibility}>
                    <input type="hidden" name="id" value={store.id} />
                    <input type="hidden" name="name" value={store.name} />
                    <input type="hidden" name="website" value={store.external_website_url ?? ""} />
                    <input type="hidden" name="logo_path" value={store.logo_path ?? ""} />
                    <input type="hidden" name="display_order" value={String(store.display_order ?? 0)} />
                    <input type="hidden" name="published" value={published ? "hidden" : "published"} />
                    <input type="hidden" name="filter" value={filter} />
                    <button className="text-sm font-bold" type="submit">
                      {published ? (arabic ? "إخفاء" : "Hide") : arabic ? "نشر" : "Publish"}
                    </button>
                  </form>
                  <form action={retireExternalStore}>
                    <input type="hidden" name="id" value={store.id} />
                    <button className="text-xs text-muted" type="submit">
                      {arabic ? "إزالة" : "Remove"}
                    </button>
                  </form>
                </li>
              );
            })}
          </ul>
        </>
      )}
    </section>
  );
}
