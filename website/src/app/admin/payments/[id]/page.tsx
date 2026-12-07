import Link from "next/link";
import { notFound } from "next/navigation";
import { requireAdmin } from "../../access";
import { adminDate } from "../../history";

export default async function PaymentDetailPage({ params }: { params: Promise<{ id: string }> }) {
  const { client } = await requireAdmin();
  const { id } = await params;
  if (!/^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(id)) notFound();
  const { data, error } = await client.rpc("admin_web_payments", { p_id: id });
  if (error) throw new Error("Could not load payment details");
  const row = data?.records?.[0];
  if (!row) notFound();
  const facts = [
    ["مرجع العملية", row.transaction_id], ["التاريخ", adminDate(row.created_at)],
    ["الدافع", row.display_name], ["رقم المستخدم", row.user_number], ["الهاتف", row.phone], ["البريد الإلكتروني", row.email],
    ["الإعلان", row.listing_title], ["مدة التثبيت", row.days + " أيام"], ["رمز المنتج", row.product_id],
    ["مزود الدفع", row.provider], ["بيئة الدفع", row.environment], ["المبلغ", "غير مسجّل في العملية"],
  ];
  return (
    <section dir="rtl" className="mx-auto max-w-4xl space-y-5 p-4 sm:p-8">
      <Link className="btn btn-line" href="/admin?section=payments">المدفوعات</Link>
      <h1 className="text-3xl font-extrabold">تفاصيل عملية الدفع</h1>
      <dl className="grid gap-4 rounded-2xl border border-line bg-surface p-5 sm:grid-cols-2">
        {facts.map(([label, value]) => <div key={label}><dt className="text-muted">{label}</dt><dd dir="auto" className="break-words font-semibold">{value ?? "—"}</dd></div>)}
      </dl>
      {row.display_name ? <Link className="btn btn-line" href={"/admin/users/" + row.owner_id}>ملف الدافع</Link> : null}
    </section>
  );
}
