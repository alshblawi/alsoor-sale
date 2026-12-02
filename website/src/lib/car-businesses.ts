import { carBusinessIsPublic, carBusinessMatchesQuery } from "@/lib/car-business-ownership";
import { createClient, createPublicClient } from "@/lib/supabase/server";

export type CarBusinessKind = "dealership" | "agency" | "rental";

export type CarBusiness = {
  id: string;
  ownerId: string;
  kind: CarBusinessKind;
  slug: string;
  name: string;
  description: string;
  phone: string | null;
  location: string | null;
  status: string;
  approval: string;
  logoUrl: string | null;
  deletedAt?: string | null;
};

export function carBusinessCopy(locale: "ar" | "en") {
  if (locale === "en") {
    return {
      cars: "Cars",
      used: "Used Cars",
      fresh: "New Cars",
      dealerships: "Car Dealerships",
      agencies: "Car Agencies",
      rentals: "Car Rental Offices",
      search: "Search by name",
      empty: "No results.",
      profileEmpty: "This business has no published cars yet.",
      manage: "Manage business",
      name: "Name",
      description: "About",
      phone: "Phone",
      logo: "Logo",
      save: "Save",
      kind: "Type",
      dealership: "Dealership",
      agency: "Agency",
      rental: "Rental office",
      owner: "Owner (username or user number)",
      pending: "Waiting for admin approval before this agency is shown publicly.",
      approved: "This agency is approved and visible to everyone.",
      rejected: "This agency was not approved.",
      companyRequired: "Only an administrator can create a dealership, agency, or rental office.",
      addCar: "Add a car",
      official: "Official agency",
      notFound: "This business is not available.",
      carsOnly: "New, used, classic, and scrap cars are linked to this business automatically.",
      review: "Review agencies",
      approve: "Approve",
      reject: "Reject",
    };
  }
  return {
    cars: "سيارات",
    used: "سيارات مستعملة",
    fresh: "سيارات جديدة",
    dealerships: "مكاتب السيارات",
      agencies: "وكالات السيارات",
      rentals: "مكاتب تأجير السيارات",
    search: "ابحث بالاسم",
    empty: "لا توجد نتائج.",
    profileEmpty: "لا توجد سيارات منشورة لهذا النشاط بعد.",
    manage: "إدارة النشاط",
    name: "الاسم",
    description: "النبذة",
    phone: "الهاتف",
    logo: "الشعار",
    save: "حفظ",
    kind: "النوع",
    dealership: "مكتب سيارات",
      agency: "وكالة سيارات",
      rental: "مكتب تأجير",
      owner: "المالك (اسم المستخدم أو رقم المستخدم)",
    pending: "بانتظار موافقة الإدارة قبل الظهور كوكالة رسمية.",
    approved: "الوكالة معتمدة وتظهر للجميع.",
    rejected: "لم تُعتمد الوكالة.",
      companyRequired: "إنشاء المكتب أو الوكالة أو مكتب التأجير متاح للإدارة فقط.",
    addCar: "إضافة سيارة",
    official: "وكالة رسمية",
    notFound: "هذا النشاط غير متاح.",
    carsOnly: "السيارات الجديدة والمستعملة والكلاسيكية وسيارات السكراب تُربط تلقائيًا بهذا النشاط.",
    review: "مراجعة الوكالات",
    approve: "اعتماد",
    reject: "رفض",
  };
}

export function isCarBusinessKind(value: string): value is CarBusinessKind {
  return value === "dealership" || value === "agency" || value === "rental";
}

export function carBusinessKindFromPath(value: string): CarBusinessKind | null {
  if (value === "dealership" || value === "dealerships") return "dealership";
  if (value === "agency" || value === "agencies") return "agency";
  if (value === "rental" || value === "rentals") return "rental";
  return null;
}

export function carBusinessDirectoryPath(kind: CarBusinessKind) {
  if (kind === "agency") return "/cars/agencies";
  if (kind === "rental") return "/cars/rentals";
  return "/cars/dealerships";
}

export function carBusinessTitle(kind: CarBusinessKind, copy: ReturnType<typeof carBusinessCopy>) {
  if (kind === "agency") return copy.agencies;
  if (kind === "rental") return copy.rentals;
  return copy.dealerships;
}

function logoUrl(path: string | null) {
  const base = process.env.NEXT_PUBLIC_SUPABASE_URL ?? "";
  if (!path || !base) return null;
  return `${base}/storage/v1/object/public/store-images/${path}`;
}

function mapBusiness(row: Record<string, unknown>): CarBusiness | null {
  const id = typeof row.id === "string" ? row.id : "";
  const rawKind = typeof row.kind === "string" ? row.kind : "";
  const kind = isCarBusinessKind(rawKind) ? rawKind : null;
  if (!id || !kind) return null;
  return {
    id,
    ownerId: typeof row.owner_id === "string" ? row.owner_id : "",
    kind,
    slug: typeof row.slug === "string" ? row.slug : "",
    name: typeof row.name === "string" ? row.name : "",
    description: typeof row.description === "string" ? row.description : "",
    phone: typeof row.phone === "string" ? row.phone : null,
    location: typeof row.location === "string" ? row.location : null,
    status: typeof row.status === "string" ? row.status : "active",
    approval: typeof row.approval_status === "string" ? row.approval_status : "not_required",
    logoUrl: logoUrl(typeof row.logo_path === "string" ? row.logo_path : null),
    deletedAt: typeof row.deleted_at === "string" ? row.deleted_at : null,
  };
}

const columns = "id, owner_id, kind, slug, name, description, logo_path, phone, location, status, approval_status";

export async function listCarBusinesses(kind: CarBusinessKind, query = "") {
  const supabase = await createPublicClient();
  const load = (selected: string) => {
    let request = supabase.from("car_businesses").select(selected).eq("kind", kind).eq("status", "active");
    if (kind === "agency") request = request.eq("approval_status", "approved");
    return request.order("name");
  };
  const primary = await load(`${columns}, deleted_at`);
  const result = primary.error && /deleted_at/i.test(primary.error.message) ? await load(columns) : primary;
  if (result.error) {
    if (/car_business/i.test(result.error.message)) return { businesses: [] as CarBusiness[], error: null };
    return { businesses: [] as CarBusiness[], error: result.error.message };
  }
  const rows = (result.data ?? []) as unknown as Record<string, unknown>[];
  return {
    businesses: rows
      .map((row) => mapBusiness(row))
      .filter((item): item is CarBusiness => item != null)
      .filter((item) => carBusinessIsPublic(item) && carBusinessMatchesQuery(item.kind, item.name, query)),
    error: null as string | null,
  };
}

export async function carBusinessBySlug(slug: string) {
  const supabase = await createClient();
  const primary = await supabase.from("car_businesses").select(`${columns}, deleted_at`).eq("slug", slug).maybeSingle();
  const result = primary.error && /deleted_at/i.test(primary.error.message)
    ? await supabase.from("car_businesses").select(columns).eq("slug", slug).maybeSingle()
    : primary;
  if (result.error || !result.data) return null;
  const business = mapBusiness(result.data as unknown as Record<string, unknown>);
  if (!business || business.deletedAt) return null;
  return business;
}

export async function loadOwnCarBusinesses() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return { businesses: [] as CarBusiness[], error: null as string | null };
  const primary = await supabase.from("car_businesses").select(`${columns}, deleted_at`).eq("owner_id", user.id).order("name");
  const result = primary.error && /deleted_at/i.test(primary.error.message)
    ? await supabase.from("car_businesses").select(columns).eq("owner_id", user.id).order("name")
    : primary;
  if (result.error) return { businesses: [] as CarBusiness[], error: result.error.message };
  const rows = (result.data ?? []) as unknown as Record<string, unknown>[];
  return {
    businesses: rows
      .map((row) => mapBusiness(row))
      .filter((item): item is CarBusiness => item != null)
      .filter((item) => item.deletedAt == null),
    error: null as string | null,
  };
}

export async function ownCarBusinesses() {
  const loaded = await loadOwnCarBusinesses();
  return loaded.businesses;
}

export async function ownCarBusiness() {
  const businesses = await ownCarBusinesses();
  return businesses.length === 1 ? businesses[0] : null;
}

export function businessIsPublic(business: CarBusiness) {
  return carBusinessIsPublic(business);
}
