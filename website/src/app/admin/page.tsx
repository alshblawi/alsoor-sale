import { signOutOfAdmin } from "@/app/auth/sign-in/admin-actions";
import type { Metadata } from "next";
import Link from "next/link";
import { signOut } from "@/app/actions";
import { requestPreferences } from "@/lib/preferences";
import { toEnglishDigits } from "@/lib/digits";
import { BannerTabs } from "./banner-tabs";
import { adminDate } from "./history";
import { requireAdmin } from "./access";
import { createAdminBanner, sendAdminAnnouncement, updateAdminRecord } from "./actions";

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
  payments: ["المدفوعات", "Payments"],
  notifications: ["الإشعارات", "Notifications"],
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
  searchParams: Promise<{ section?: string; q?: string; result?: string; page?: string; bannerView?: string }>;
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
  let paymentCount: number | undefined;
  let totalUsers: number | undefined;
  let matchedUsers: number | undefined;
  const bannerView = params.bannerView === "ended" ? "ended" : "active";
  const bannerEntries: Record<"active" | "ended", Entry[]> = { active: [], ended: [] };
  let failed = false;
  let metrics: { title: string; value: number | string }[] = [];

  if (section === "users") {
    const batchSize = 40;
    const fetchUsers = (offset: number) => client.rpc("admin_search_users", {
      p_query: toEnglishDigits(q), p_account_type: null, p_verified: null, p_status: null,
      p_limit: batchSize, p_offset: offset,
    });
    const first = await fetchUsers(0);
    failed = Boolean(first.error);
    totalUsers = first.data?.total;
    matchedUsers = first.data?.matched;
    const rows = [...(first.data?.users ?? [])];
    for (let offset = batchSize; offset < (matchedUsers ?? 0); offset += batchSize) {
      const result = await fetchUsers(offset);
      if (result.error) {
        failed = true;
        break;
      }
      rows.push(...(result.data?.users ?? []));
    }
    for (const row of new Map(rows.map((row) => [row.id, row])).values()) {
      const restricted = row.status === "suspended" || row.status === "banned";
      entries.push({
        id: row.id,
        href: "/admin/users/" + row.id,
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
    const placementNames: Record<string, string> = {
      home_top: text("أعلى الرئيسية", "Top of home"),
      home_inline: text("ضمن الرئيسية", "In home feed"),
      categories_top: text("صفحة الأقسام", "Category directory"),
      category_top: text("داخل القسم", "Inside category"),
      listing_detail: text("تفاصيل الإعلان", "Listing details"),
      search_results: text("نتائج البحث", "Search results"),
    };
    const { data, error } = await client.from("banners")
      .select("id,title,placement,is_active,starts_at,ends_at").order("sort_order").order("id");
    failed = Boolean(error);
    const now = Date.now();
    for (const row of data ?? []) {
      const expired = Date.parse(row.ends_at) <= now;
      const status = expired ? "expired" : !row.is_active ? "hidden" : Date.parse(row.starts_at) > now ? "scheduled" : "active";
      const active = status === "active" || status === "scheduled";
      bannerEntries[active ? "active" : "ended"].push({
        id: row.id, title: row.title,
        detail: placementNames[row.placement] + " · " + text("الانتهاء", "Ends") + " " + adminDate(row.ends_at),
        status,
        operation: expired ? undefined : row.is_active ? "deactivate" : "activate",
        action: row.is_active ? text("إيقاف", "Deactivate") : text("تفعيل", "Activate"),
      });
    }
  } else if (section === "payments") {
    const { data, error } = await client.rpc("admin_web_payments");
    failed = Boolean(error);
    paymentCount = data?.count;
    for (const row of data?.records ?? []) {
      entries.push({
        id: row.id, title: row.listing_title, href: "/admin/payments/" + row.id,
        detail: [row.display_name, row.provider, adminDate(row.created_at)].filter(Boolean).join(" · "),
        status: row.environment,
      });
    }
  } else if (section === "notifications") {
    const { data, error } = await client.rpc("admin_list_announcements");
    failed = Boolean(error);
    for (const row of data ?? []) {
      entries.push({
        id: row.id, title: row.title_en, status: row.status,
        detail: [adminDate(row.created_at), text("المستلمون", "Recipients") + " " + row.recipient_count,
          text("وصل للجهاز", "Push delivered") + " " + row.push_sent,
          text("بانتظار الإرسال", "Push pending") + " " + row.push_pending,
          text("تعذّر إرساله", "Push failed") + " " + row.push_failed].join(" · "),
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
    expired: text("منتهي", "Expired"), scheduled: text("مجدول", "Scheduled"),
    active: text("نشط", "Active"), hidden: text("مخفي", "Hidden"),
    suspended: text("موقوف", "Suspended"), banned: text("محظور", "Banned"),
    sold: text("تم البيع", "Sold"), reserved: text("محجوز", "Reserved"),
    draft: text("مسودة", "Draft"), removed: text("محذوف", "Removed"),
  };

  const hrefForPage = (next: number) =>
    `/admin?${new URLSearchParams({ section, q, page: String(next) })}`;

  const renderEntries = (records: Entry[], bannerView?: "active" | "ended") => (
    records.length > 0 ? <ul className="divide-y divide-[var(--line)] overflow-hidden rounded-2xl border border-line bg-surface">
              {records.map((entry) => (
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
                    {section === "banners" ? <input type="hidden" name="bannerView" value={bannerView} /> : null}
                    {entry.needsReason ? <input name="reason" required maxLength={1000} className="field min-w-0 flex-1" aria-label={text("السبب", "Reason")} placeholder={text("السبب", "Reason")} /> : null}
                    <button type="submit" className="btn btn-line">{entry.action}</button>
                  </form> : null}
                  {section === "banners" ? (
                    <div className="flex flex-wrap items-center gap-2">
                      <form action={updateAdminRecord} className="flex items-center gap-2">
                        <input type="hidden" name="section" value="banners" />
                        <input type="hidden" name="id" value={entry.id} />
                        <input type="hidden" name="operation" value="renew" />
                        <input name="days" type="number" min={1} max={365} defaultValue={7} required className="field w-20" aria-label={text("أيام التجديد", "Renewal days")} />
                        <button className="btn btn-line" type="submit">{text("تجديد", "Renew")}</button>
                      </form>
                      <details>
                        <summary className="cursor-pointer">{text("حذف", "Delete")}</summary>
                        <form action={updateAdminRecord} className="mt-1">
                          <input type="hidden" name="section" value="banners" />
                          <input type="hidden" name="id" value={entry.id} />
                          <input type="hidden" name="operation" value="delete" />
                          <input type="hidden" name="bannerView" value={bannerView} />
                          <button name="confirm" value="yes" className="btn btn-line" type="submit">{text("تأكيد حذف البنر", "Confirm banner deletion")}</button>
                        </form>
                      </details>
                    </div>
                  ) : null}
                </li>
              ))}
            </ul> : !failed ? <p className="text-sm text-muted">{text("لا توجد نتائج.", "No results.")}</p> : null
  );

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
          <a href="https://alsoor.shop">{text("الموقع", "Marketplace")}</a>
          <form action={process.env.ALSOOR_ADMIN_ONLY === "true" ? signOutOfAdmin : signOut}><button type="submit">{text("تسجيل الخروج", "Sign out")}</button></form>
        </div>
      </aside>
      <section className="min-w-0 space-y-5 p-4 sm:p-8">
        <h1 className="text-3xl font-extrabold">{heading}</h1>
        {section === "users" && totalUsers !== undefined ? (
          <p className="font-semibold">
            {text("إجمالي المستخدمين", "Total users")} <strong className="tabular-nums">{totalUsers}</strong>
            {q && matchedUsers !== undefined ? <span className="ms-3 text-muted">{text("نتائج البحث", "Search results")} {matchedUsers}</span> : null}
          </p>
        ) : null}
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
        {section === "payments" && paymentCount !== undefined ? (
          <div className="rounded-2xl border border-line bg-surface p-4">
            <p>{text("عدد عمليات الدفع المسجّلة", "Recorded payments")} <strong>{paymentCount}</strong></p>
            <p>{text("إجمالي المبلغ", "Total amount")} <strong>{paymentCount === 0 ? "0.000 د.ك" : text("المبالغ غير مسجّلة", "Amounts unavailable")}</strong></p>
          </div>
        ) : null}
        {section === "notifications" ? (
          <form action={sendAdminAnnouncement} className="grid max-w-xl gap-3 rounded-2xl border border-line bg-surface p-4">
            <label className="grid gap-1">{text("عنوان الإشعار", "Notification title")}<input name="title" required maxLength={200} className="field" /></label>
            <label className="grid gap-1">{text("نص الإشعار", "Notification message")}<textarea name="body" required maxLength={1000} className="field" rows={4} /></label>
            <button type="submit" className="btn btn-primary">{text("إرسال إشعار لجميع المستخدمين", "Send notification to all users")}</button>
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
            {section === "banners" ? (
              <div className="space-y-4">
                <form action={createAdminBanner} className="grid gap-3 rounded-2xl border border-line bg-surface p-4 sm:grid-cols-2">
                  <h2 className="text-lg font-bold sm:col-span-2">{text("رفع بنر جديد", "Upload a new banner")}</h2>
                  <label className="grid gap-1">{text("مكان العرض", "Placement")}
                    <select name="placement" required defaultValue="" className="field">
                      <option value="" disabled>{text("اختر مكان العرض", "Choose a placement")}</option>
                      <option value="home_inline">{text("الرئيسية", "Home")}</option>
                      <option value="categories_top">{text("الأقسام", "Categories")}</option>
                    </select>
                  </label>
                  <label className="grid gap-1">{text("اسم البنر", "Banner name")}<input name="title" required maxLength={120} className="field" /></label>
                  <label className="grid gap-1">{text("صورة البنر (حتى 5 ميغابايت)", "Banner image (up to 5 MB)")}<input name="image" type="file" accept="image/jpeg,image/png,image/webp" required className="min-w-0" /></label>
                  <p className="text-sm text-muted sm:col-span-2">{text("استخدم صورة 1200 × 400 بكسل (قياسي) أو 2400 × 800 بكسل (عالي الدقة). حافظ على نسبة 3:1. النسب الأخرى تُعرض بالكامل داخل الإطار دون قص أو تمديد.", "Use a 1200 × 400 px image (standard) or 2400 × 800 px (high-res). Keep a 3:1 aspect ratio. Other ratios are letterboxed with contain — they are never cropped or stretched.")}</p>
                  <label className="grid gap-1">{text("مدة العرض بالأيام", "Display days")}<input name="days" type="number" min={1} max={365} defaultValue={7} required className="field" /></label>
                  <button type="submit" className="btn btn-primary sm:justify-self-start">{text("رفع ونشر البنر", "Upload and publish banner")}</button>
                </form>

              </div>
            ) : null}
            {section === "banners" ? (
              <BannerTabs key={bannerView + ":" + (params.result ?? "")} initialView={bannerView} label={text("حالة البنرات", "Banner status")} tabs={[
                { id: "active", label: text("نشطة", "Active"), count: bannerEntries.active.length, panel: renderEntries(bannerEntries.active, "active") },
                { id: "ended", label: text("منتهية", "Ended"), count: bannerEntries.ended.length, panel: renderEntries(bannerEntries.ended, "ended") },
              ]} />
            ) : renderEntries(entries)}
            {section === "listings" && (page > 1 || more) ? <nav className="flex gap-2" aria-label={text("الصفحات", "Pages")}>
              {page > 1 ? <Link href={hrefForPage(page - 1)} className="btn btn-line">{text("السابق", "Previous")}</Link> : null}
              {more ? <Link href={hrefForPage(page + 1)} className="btn btn-line">{text("التالي", "Next")}</Link> : null}
            </nav> : null}
          </>
        )}
      </section>
    </div>
  );
}
