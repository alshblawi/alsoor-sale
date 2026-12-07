import Link from "next/link";
import { notFound } from "next/navigation";
import { requireAdmin } from "../../access";
import { AdminHistory, adminDate, type HistoryItem } from "../../history";

type UserDetail = {
  account: { display_name: string; username: string | null; user_number: number; account_type: string; status: string; is_verified: boolean; email: string | null; phone: string | null; created_at: string; last_sign_in_at: string | null };
  listings: (HistoryItem & { title: string; status: string; price_kwd: number | null })[];
  payments: (HistoryItem & { listing_title: string; provider: string; days: number })[];
  reports: (HistoryItem & { target: string; reason: string; status: string; details: string | null })[];
};

export default async function UserDetailPage({ params }: { params: Promise<{ id: string }> }) {
  const { client } = await requireAdmin();
  const { id } = await params;
  if (!/^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(id)) notFound();
  const { data, error } = await client.rpc("admin_web_user_detail", { p_user_id: id });
  if (error) throw new Error("Could not load admin user details");
  if (!data) notFound();
  const { account, listings, payments, reports } = data as UserDetail;
  const facts = [
    ["رقم المستخدم", account.user_number], ["اسم المستخدم", account.username],
    ["تاريخ التسجيل", adminDate(account.created_at)], ["آخر تسجيل دخول", adminDate(account.last_sign_in_at)],
    ["الهاتف", account.phone], ["البريد الإلكتروني", account.email],
    ["نوع الحساب", account.account_type], ["حالة الحساب", account.status],
    ["التوثيق", account.is_verified ? "موثّق" : "غير موثّق"],
  ];
  return (
    <section dir="rtl" className="mx-auto max-w-5xl space-y-6 p-4 sm:p-8">
      <Link className="btn btn-line" href="/admin?section=users">المستخدمون</Link>
      <h1 className="text-3xl font-extrabold">{account.display_name}</h1>
      <dl className="grid gap-3 rounded-2xl border border-line bg-surface p-4 sm:grid-cols-3">
        {facts.map(([label, value]) => <div key={label}><dt className="text-muted">{label}</dt><dd dir="auto" className="break-words font-semibold">{value ?? "—"}</dd></div>)}
      </dl>
      <AdminHistory title="الإعلانات" items={listings.map((row) => ({
        ...row, title: row.title, detail: [row.status, row.price_kwd == null ? null : row.price_kwd + " د.ك"].filter(Boolean).join(" · "),
        href: "https://alsoor.shop/listings/" + row.id,
      }))} />
      <AdminHistory title="المدفوعات" items={payments.map((row) => ({
        ...row, title: row.listing_title, detail: row.provider + " · " + row.days + " أيام", href: "/admin/payments/" + row.id,
      }))} />
      <AdminHistory title="البلاغات التي قدّمها" items={reports.map((row) => ({
        ...row, title: row.reason, detail: [row.target, row.status, row.details].filter(Boolean).join(" · "),
      }))} />
    </section>
  );
}
