import { CompanyForm } from "@/components/company-form";
import { labelFrom, t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";

export default async function CompanyPage({
  searchParams,
}: {
  searchParams: Promise<{ notice?: string }>;
}) {
  const { notice } = await searchParams;
  const { locale } = await requestPreferences();
  const copy = t(locale);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const { data: company } = await supabase
    .from("companies")
    .select("id, name_ar, name_en, status, is_verified")
    .eq("owner_id", user?.id ?? "")
    .limit(1)
    .maybeSingle();
  const status = company?.status ? labelFrom({ pending: locale === "ar" ? "قيد المراجعة" : "Pending review", approved: locale === "ar" ? "مقبولة" : "Approved", rejected: locale === "ar" ? "مرفوضة" : "Rejected", suspended: locale === "ar" ? "موقوفة" : "Suspended" }, String(company.status)) : "";
  return (
    <section className="mx-auto max-w-xl space-y-4">
      <header className="space-y-2">
        <h1 className="text-3xl font-extrabold tracking-tight">{copy.company}</h1>
        <p className="text-sm leading-7 text-muted">{copy.companyLead}</p>
      </header>
      {notice === "saved" ? <p className="rounded-xl bg-[var(--media)] px-4 py-3 text-sm">{copy.companySaved}</p> : null}
      {company ? (
        <p className="panel px-4 py-3 text-sm">
          <span className="font-semibold">{locale === "ar" ? company.name_ar : company.name_en}</span>
          {status ? <span className="text-muted"> · {copy.companyStatus}: {status}</span> : null}
        </p>
      ) : null}
      {company ? <CompanyForm locale={locale} /> : null}
    </section>
  );
}
