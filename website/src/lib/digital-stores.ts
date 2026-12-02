import { compareStoresByDisplayOrder, readStorePages } from "@/lib/store-order";
import { publicHttpsUrl } from "@/lib/store-website";
import { createPublicClient } from "@/lib/supabase/server";

export type StoreCopy = {
  title: string;
  empty: string;
  search: string;
  open: string;
  closed: string;
  contact: string;
  featured: string;
  arrivals: string;
  offers: string;
  products: string;
  request: string;
  payment: string;
  dashboard: string;
  noStore: string;
  save: string;
  provision: string;
  views: string;
  noPayment: string;
  typeInternal: string;
  typeExternal: string;
  website: string;
  visit: string;
  websiteMissing: string;
  websiteInvalid: string;
  externalNote: string;
  notRevenue: string;
  visitsNotTracked: string;
  name: string;
  description: string;
  phone: string;
  email: string;
  orders: string;
};

export function storeCopy(locale: "ar" | "en"): StoreCopy {
  if (locale === "en") {
    return {
      title: "Digital Stores",
      empty: "No published stores yet.",
      search: "Search",
      open: "Open",
      closed: "Closed",
      contact: "Contact the store",
      featured: "Featured",
      arrivals: "New arrivals",
      offers: "Current offers",
      products: "Products",
      request: "Send a purchase request",
      payment: "This is a purchase request. ALSOOR does not collect payment.",
      dashboard: "Store dashboard",
      noStore: "An administrator creates your store.",
      save: "Save",
      provision: "Create store",
      views: "Product views",
      noPayment: "No payment was collected.",
      typeInternal: "In-app store",
      typeExternal: "External website store",
      website: "Store website URL",
      visit: "Visit website",
      websiteMissing: "This store does not have a website address yet.",
      websiteInvalid: "Enter a public HTTPS website address.",
      externalNote: "This store opens on the merchant's website.",
      notRevenue: "Completed requests are not collected revenue.",
      visitsNotTracked: "Visits to the merchant's website are not measured here.",
      name: "Store name",
      description: "Description",
      phone: "Phone",
      email: "Email",
      orders: "Requests",
    };
  }
  return {
    title: "متاجر رقمية",
    empty: "لا توجد متاجر منشورة بعد.",
    search: "بحث",
    open: "مفتوح",
    closed: "مغلق",
    contact: "تواصل مع المتجر",
    featured: "مميز",
    arrivals: "وصل حديثًا",
    offers: "العروض الحالية",
    products: "المنتجات",
    request: "إرسال طلب شراء",
    payment: "هذا طلب شراء. السور لا تحصّل المدفوعات.",
    dashboard: "لوحة المتجر",
    noStore: "ينشئ المشرف متجرك.",
    save: "حفظ",
    provision: "إنشاء المتجر",
    views: "مشاهدات المنتجات",
    noPayment: "لم يتم تحصيل أي مبلغ.",
    typeInternal: "متجر داخل السور",
    typeExternal: "متجر بموقع خارجي",
    website: "رابط موقع المتجر",
    visit: "زيارة الموقع",
    websiteMissing: "لم يُضف رابط الموقع بعد.",
    websiteInvalid: "أدخل عنوان موقع عام يبدأ بـ https.",
    externalNote: "يفتح هذا المتجر موقع التاجر.",
    notRevenue: "الطلبات المكتملة ليست إيراداً محصلاً.",
    visitsNotTracked: "زيارات موقع التاجر لا تُقاس هنا.",
    name: "اسم المتجر",
    description: "الوصف",
    phone: "الهاتف",
    email: "البريد",
    orders: "الطلبات",
  };
}

export function kwdToFils(raw: string) {
  const text = raw.trim();
  if (!/^\d{1,9}(\.\d{1,3})?$/.test(text)) return null;
  const [whole, fraction = ""] = text.split(".");
  const fils = Number(whole) * 1000 + Number(fraction.padEnd(3, "0"));
  if (!Number.isSafeInteger(fils) || fils > 100000000000) return null;
  return fils;
}

export function filsToKwd(fils: number) {
  const safe = Math.max(0, Math.trunc(fils));
  return `${Math.trunc(safe / 1000)}.${String(safe % 1000).padStart(3, "0")}`;
}

export function storeImageUrl(path: string | null | undefined) {
  const base = (process.env.NEXT_PUBLIC_SUPABASE_URL ?? "").replace(/\/$/, "");
  const trimmed = path?.trim() ?? "";
  if (!base || !trimmed || trimmed.includes("..")) return null;
  const encoded = trimmed
    .split("/")
    .filter(Boolean)
    .map((part) => encodeURIComponent(part))
    .join("/");
  return `${base}/storage/v1/object/public/store-images/${encoded}`;
}

type StoreRow = {
  id: string;
  owner_id: string;
  slug: string;
  name: string;
  description: string;
  theme_color: string;
  logo_path: string | null;
  banner_path: string | null;
  phone: string | null;
  email: string | null;
  status: string;
  is_open: boolean;
  store_type?: string | null;
  external_website_url?: string | null;
  display_order?: number | null;
};

const storeColumns =
  "id, owner_id, slug, name, description, theme_color, logo_path, banner_path, phone, email, status, is_open, store_type, external_website_url, display_order";

const legacyStoreColumns =
  "id, owner_id, slug, name, description, theme_color, logo_path, banner_path, phone, email, status, is_open";

function missingStoreType(message: string | undefined) {
  return message != null && /store_type|external_website_url|display_order/.test(message);
}

export async function listPublicStores(query = "") {
  const supabase = createPublicClient();
  const text = query.trim();
  const load = (columns: string, directory: boolean) =>
    readStorePages<StoreRow>(async (from, to) => {
      let request = supabase.from("digital_stores").select(columns).eq("status", "active");
      if (text) request = request.ilike("name", `%${text}%`);
      const ordered = directory
        ? request.order("display_order", { ascending: true }).order("id", { ascending: true })
        : request.order("created_at", { ascending: false });
      const result = await ordered.range(from, to);
      return { data: (result.data ?? null) as StoreRow[] | null, error: result.error };
    });
  let listed = await load(storeColumns, true);
  if (missingStoreType(listed.error ?? undefined)) listed = await load(legacyStoreColumns, false);
  const stores = listed.rows
    .filter((store) => store.store_type === "external" && store.logo_path && publicHttpsUrl(store.external_website_url))
    .sort(compareStoresByDisplayOrder);
  return {
    stores,
    error: listed.error,
  };
}

export async function storeBySlug(slug: string) {
  const supabase = createPublicClient();
  const first = await supabase.from("digital_stores").select(storeColumns).eq("slug", slug).maybeSingle();
  const result = missingStoreType(first.error?.message)
    ? await supabase.from("digital_stores").select(legacyStoreColumns).eq("slug", slug).maybeSingle()
    : first;
  return (result.data as unknown as StoreRow | null) ?? null;
}

export async function storeProducts(storeId: string) {
  const supabase = createPublicClient();
  const { data } = await supabase
    .from("store_products")
    .select("id, store_id, title, description, price_fils, stock_qty, status, featured, created_at, store_product_media(storage_path, kind)")
    .eq("store_id", storeId)
    .neq("status", "archived")
    .order("created_at", { ascending: false })
    .limit(24);
  return data ?? [];
}

export async function storeOffers(storeId: string) {
  const supabase = createPublicClient();
  const { data } = await supabase
    .from("store_offers")
    .select("id, title, body, template, percent_off, amount_off_fils, starts_at, ends_at, store_offer_products(product_id)")
    .eq("store_id", storeId)
    .limit(20);
  const now = Date.now();
  return (data ?? []).filter((offer) => {
    const start = new Date(offer.starts_at as string).getTime();
    const end = offer.ends_at ? new Date(offer.ends_at as string).getTime() : null;
    return start <= now && (end == null || now < end);
  });
}

export function livePrice(base: number, productId: string, offers: Awaited<ReturnType<typeof storeOffers>>) {
  let price = base;
  for (const offer of offers) {
    const links = (offer.store_offer_products as { product_id: string }[] | null) ?? [];
    if (!links.some((link) => link.product_id === productId)) continue;
    const percent = offer.percent_off as number | null;
    const amount = offer.amount_off_fils as number | null;
    const next = percent != null ? Math.round((base * (100 - percent)) / 100) : Math.max(0, base - (amount ?? 0));
    if (next < price) price = next;
  }
  return price;
}
