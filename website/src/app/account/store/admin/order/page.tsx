import Link from "next/link";
import { redirect } from "next/navigation";
import { setStorePosition } from "@/app/stores/actions";
import { storeImageUrl } from "@/lib/digital-stores";
import { compareStoresByDisplayOrder, readStorePages } from "@/lib/store-order";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

type StoreRow = {
  id: string;
  name: string;
  logo_path: string | null;
  display_order: number | null;
};

export default async function StoreOrderPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; notice?: string }>;
}) {
  const { locale } = await requestPreferences();
  const query = await searchParams;
  const arabic = locale !== "en";
  const supabase = await createClient();
  const access = await supabase.rpc("admin_directory_access");
  if (access.error || access.data !== true) redirect("/account");
  const loaded = await readStorePages<StoreRow>((from, to) =>
    supabase
      .from("digital_stores")
      .select("id, name, logo_path, display_order")
      .order("display_order", { ascending: true })
      .order("id", { ascending: true })
      .range(from, to),
  );
  const stores = [...loaded.rows].sort(compareStoresByDisplayOrder);
  return (
    <section className="space-y-3">
      <div className="flex items-center justify-between gap-3">
        <h1 className="text-2xl font-extrabold">{arabic ? "ترتيب المتاجر" : "Store Order"}</h1>
        <Link className="text-sm font-bold" href="/account/store/admin">
          {arabic ? "القائمة" : "List"}
        </Link>
      </div>
      {query.notice === "updated" ? (
        <p className="rounded-xl bg-[#1B7F3A] px-4 py-2 text-sm font-bold text-white">
          {arabic ? "تم تحديث الترتيب." : "The order was updated."}
        </p>
      ) : null}
      {query.error ? <p className="text-sm text-[var(--danger)]">{query.error}</p> : null}
      <ul className="space-y-2">
        {stores.map((store, index) => {
          const logo = storeImageUrl(store.logo_path);
          const position = index + 1;
          return (
            <li key={store.id} className="rounded-2xl border border-line bg-[var(--panel)] px-3 py-2">
              <form action={setStorePosition} className="flex items-center gap-3">
                <input type="hidden" name="id" value={store.id} />
                {logo ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img src={logo} alt="" className="h-12 w-12 rounded-xl bg-[var(--icon-plate)] object-contain p-1" />
                ) : (
                  <span className="h-12 w-12 rounded-xl bg-[var(--icon-plate)]" />
                )}
                <span className="min-w-0 flex-1">
                  <span className="block truncate font-bold">{store.name}</span>
                  <span className="block text-xs">
                    {arabic ? `الموضع ${position}` : `Position ${position}`}
                  </span>
                </span>
                <input
                  name="position"
                  inputMode="numeric"
                  defaultValue={position}
                  min={1}
                  max={stores.length}
                  aria-label={arabic ? `موضع ${store.name}` : `Position for ${store.name}`}
                  className="field w-20 text-center"
                />
                <button className="text-sm font-bold" type="submit">
                  {arabic ? "حفظ" : "Save"}
                </button>
              </form>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
