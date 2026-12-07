import { signOutOfAdmin } from "@/app/auth/sign-in/admin-actions";
import type { Metadata } from "next";
import Link from "next/link";
import { signOut } from "@/app/actions";
import { requestPreferences } from "@/lib/preferences";
import { toEnglishDigits } from "@/lib/digits";
import { requireAdmin } from "./access";
import { updateAdminRecord } from "./actions";

export const metadata: Metadata = {
  title: "لوحة إدارة السور سيل",
  robots: { index: false, follow: false },
};

const pageSize = 25;

const sections = {
  overview: ["نظرة عامة", "Overview"],
  users: ["المستخدمون", "Users"],
  listings: ["الإعلانات", "Listings"],
  banners: ["البنرات", "Banners"],
} as const;
type Section = keyof typeof sections;

type Entry = {
  id: string;
  title: string;
  detail?: string;
  status: string;
  href?: string;
  operation?: string;
  action?: string;
  needsReason?: boolean;
};

export default async function AdminPage({
  searchParams,
}: {
  searchParams: Promise<{ section?: string; q?: string; result?: string; page?: string }>;
}) {
  const { client, user } = await requireAdmin();
  const { locale } = await requestPreferences();
  const ar = locale === "ar";
  const text = (arabic: string, english: string) => ar ? arabic : english;
  const params = await searchParams;
  const section = Object.prototype.hasOwnProperty.call(sections, params.section ?? "")
    ? params.section as Section
    : "overview";
  const q = typeof params.q === "string" ? params.q.trim().slice(0, 100) : "";
  const page = /^[1-9][0-9]{0,3}$/.test(params.page ?? "") ? Number(params.page) : 1;
  const offset = (page - 1) * pageSize;
  const heading = sections[section][ar ? 0 : 1];
  const entries: Entry[] = [];
  let more = false;
  let failed = false;
  let metrics: { title: string; value: number | string }[] = [];

  if (section === "users") {
    const { data, error } = await client.rpc("admin_search_users", {
      p_query: toEnglishDigits(q), p_account_type: null, p_verified: null, p_status: null,
      p_limit: pageSize, p_offset: offset,
    });
    failed = Boolean(error);
    more = Number(data?.matched ?? 0) > offset + pageSize;
    for (const row of data?.users ?? []) {
      const restricted = row.status === "suspended" || row.status === "banned";
      entries.push({
        id: row.id,
        title: row.display_name || row.username || text("مستخدم", "User"),
        detail: row.user_number != null ? `#${row.user_number}` : undefined,
        status: row.status || "active",
        operation: restricted && row.id !== user.id ? "restore" : undefined,
        action: text("إعادة تفعيل الحساب", "Restore account"),
        needsReason: true,
      });
    }
  } else if (section === "listings") {
    let request = client.from("listings").select("id,title,status,pinned_at")
      .order("pinned_at", { ascending: false, nullsFirst: false })
      .order("created_at", { ascending: false }).order("id");
    if (q) request = request.ilike("title", `%${q.replace(/[\\%_]/g, "\\$&")}%`);
    const { data, error } = await request.range(offset, offset + pageSize);
    failed = Boolean(error);
    more = (data?.length ?? 0) > pageSize;
    for (const row of (data ?? []).slice(0, pageSize)) {
      entries.push({
        id: row.id, title: row.title, status: row.status,
        href: `https://alsoor.shop/listings/${row.id}`,
        operation: row.pinned_at ? "unpin" : "pin",
        action: row.pinned_at ? text("إلغاء التثبيت", "Unpin") : text("تثبيت", "Pin"),
      });
    }
  } else if (section === "banners") {
    const { data, error } = await client.from("banners")
      .select("id,title,placement,is_active")
      .order("sort_order").order("id").range(offset, offset + pageSize);
    failed = Boolean(error);
    more = (data?.length ?? 0) > pageSize;
    for (const row of (data ?? []).slice(0, pageSize)) {
      entries.push({
        id: row.id, title: row.title, detail: row.placement,
        status: row.is_active ? "active" : "hidden",
        operation: row.is_active ? "deactivate" : "activate",
        action: row.is_active ? text("إيقاف", "Deactivate") : text("تفعيل", "Activate"),
      });
    }
  } else {
    const { data, error } = await client.rpc("admin_dashboard_stats");
    failed = Boolean(error);
    metrics = [
      { title: text("المستخدمون", "Users"), value: data?.users?.total ?? "—" },
      { title: text("الإعلانات النشطة", "Active listings"), value: data?.listings?.live ?? "—" },
      { title: text("إعلانات آخر ٧ أيام", "Listings in the last 7 days"), value: data?.listings?.new_7d ?? "—" },
    ];
  }

  const statusLabels: Record<string, string> = {
    active: text("نشط", "Active"), hidden: text("مخفي", "Hidden"),
    suspended: text("موقوف", "Suspended"), banned: text("محظور", "Banned"),
    sold: text("تم البيع", "Sold"), reserved: text("محجوز", "Reserved"),
    draft: text("مسودة", "Draft"), removed: text("محذوف", "Removed"),
  };

  const hrefForPage = (next: number) =>
    `/admin?${new URLSearchParams({ section, q, page: String(next) })}`;

  return (
    <div className="mx-auto grid min-h-screen w-full max-w-7xl lg:grid-cols-[15rem_minmax(0,1fr)]">
      <aside className="border-b border-line bg-surface p-4 sm:p-6 lg:border-b-0 lg:border-e">
        <p className="text-lg font-extrabold">{text("إدارة السور سيل", "ALSOOR SALE Admin")}</p>
        <nav aria-label={text("أقسام الإدارة", "Administration sections")} className="mt-4 flex flex-wrap gap-2 lg:flex-col">
          {Object.entries(sections).map(([id, label]) => (
            <Link key={id} href={id === "overview" ? "/admin" : `/admin?section=${id}`}
              aria-current={id === section ? "page" : undefined}
              className={`rounded-xl px-3 py-2 text-sm font-bold ${id === section ? "bg-foreground text-background" : "text-muted hover:bg-[var(--media)]"}`}>
              {label[ar ? 0 : 1]}
            </Link>
          ))}
        </nav>
        <div className="mt-5 flex flex-wrap gap-3 text-sm font-semibold">
          {/* eslint-disable-next-line @next/next/no-html-link-for-pages -- Leaving admin reloads the public shell. */}
          <a href="https://alsoor.shop">{text("الموقع", "Marketplace")}</a>
          <form action={process.env.ALSOOR_ADMIN_ONLY === "true" ? signOutOfAdmin : signOut}><button type="submit">{text("تسجيل الخروج", "Sign out")}</button></form>
        </div>
      </aside>
      <section className="min-w-0 space-y-5 p-4 sm:p-8">
        <h1 className="text-3xl font-extrabold">{heading}</h1>
        {failed || params.result === "error" ? <p role="alert" className="text-sm text-[var(--danger)]">{text("تعذّر إكمال الطلب. حاول مرة ثانية.", "Could not complete the request. Try again.")}</p> : null}
        {params.result === "saved" ? <p role="status" className="text-sm text-[var(--ok)]">{text("تم الحفظ.", "Saved.")}</p> : null}
        {section === "users" || section === "listings" ? (
          <form action="/admin" role="search" className="flex max-w-xl gap-2">
            <input type="hidden" name="section" value={section} />
            <input type="search" dir="auto" name="q" maxLength={100} defaultValue={q}
              aria-label={text("البحث في " + heading, "Search " + heading)}
              placeholder={section === "users" ? text("الاسم أو رقم المستخدم", "Name or user number") : text("عنوان الإعلان", "Listing title")}
              className="field min-w-0" />
            <button type="submit" className="btn btn-primary">{text("بحث", "Search")}</button>
          </form>
        ) : null}
        {section === "overview" ? (
          <>
            <dl className="grid gap-3 sm:grid-cols-3">
              {metrics.map(({ title, value }) => (
                <div key={title} className="rounded-2xl border border-line bg-surface p-5">
                  <dt className="text-sm text-muted">{title}</dt>
                  <dd className="mt-2 text-3xl font-extrabold tabular-nums">{value}</dd>
                </div>
              ))}
            </dl>
            <div className="flex flex-wrap gap-3">
              <a className="btn btn-line" href="/account/store/admin">{text("إدارة المتاجر", "Manage stores")}</a>
              <a className="btn btn-line" href="/account/car-business/admin">{text("إدارة وكالات السيارات", "Manage car agencies")}</a>
            </div>
          </>
        ) : (
          <>
            {entries.length > 0 ? <ul className="divide-y divide-[var(--line)] overflow-hidden rounded-2xl border border-line bg-surface">
              {entries.map((entry) => (
                <li key={entry.id} className="flex flex-wrap items-center justify-between gap-3 px-4 py-3">
                  <div className="min-w-0 flex-1 basis-40">
                    <p dir="auto" className="break-words text-start font-bold">
                      {entry.href ? <a className="hover:underline" href={entry.href}>{entry.title}</a> : entry.title}
                    </p>
                    <p className="mt-1 text-sm text-muted">{[entry.detail, statusLabels[entry.status] ?? entry.status].filter(Boolean).join(" · ")}</p>
                  </div>
                  {entry.operation ? <form action={updateAdminRecord} className="flex w-full flex-wrap items-center gap-2 sm:w-auto">
                    <input type="hidden" name="section" value={section} />
                    <input type="hidden" name="id" value={entry.id} />
                    <input type="hidden" name="operation" value={entry.operation} />
                    <input type="hidden" name="q" value={q} />
                    {entry.needsReason ? <input name="reason" required maxLength={1000} className="field min-w-0 flex-1" aria-label={text("السبب", "Reason")} placeholder={text("السبب", "Reason")} /> : null}
                    <button type="submit" className="btn btn-line">{entry.action}</button>
                  </form> : null}
                </li>
              ))}
            </ul> : !failed ? <p className="text-sm text-muted">{text("لا توجد نتائج.", "No results.")}</p> : null}
            {(page > 1 || more) ? <nav className="flex gap-2" aria-label={text("الصفحات", "Pages")}>
              {page > 1 ? <Link href={hrefForPage(page - 1)} className="btn btn-line">{text("السابق", "Previous")}</Link> : null}
              {more ? <Link href={hrefForPage(page + 1)} className="btn btn-line">{text("التالي", "Next")}</Link> : null}
            </nav> : null}
          </>
        )}
      </section>
    </div>
  );
}
