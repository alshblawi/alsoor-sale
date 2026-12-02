import type { Metadata } from "next";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "شروط السور",
  description: "شروط استخدام سوق الإعلانات المبوبة السور ALSOOR. الإصدار 2026-11-07.",
  path: "/terms",
});

export default async function TermsPage() {
  const { locale } = await requestPreferences();
  return (
    <article className="prose-alsoor">
      <h1>{locale === "ar" ? "شروط السور" : "ALSOOR Terms of Service"}</h1>
      <p>2026-11-07</p>
      <section>
        <h2>{locale === "ar" ? "النطاق" : "Scope"}</h2>
        <p>
          {locale === "ar"
            ? "تنطبق هذه الشروط على السور ALSOOR. ليست تسجيلًا لشركة ولا تعد بنتيجة قانونية محددة. لا يُذكر رقم سجل تجاري أو عنوان مسجل أو محكمة، لأن ذلك غير منشور."
            : "These terms apply to ALSOOR. They are not a company registration and they do not promise a particular legal result. No commercial registration number, registered office, or court is stated, because none is published."}
        </p>
      </section>
      <section>
        <h2>{locale === "ar" ? "الحساب والإعلان" : "Accounts and listings"}</h2>
        <p>
          {locale === "ar"
            ? "يلزم حساب للنشر أو المتابعة أو المراسلة. يبقى الإعلان المنشور نشطًا إلى أن يحذفه صاحبه أو يعلّمه مباعًا أو تراجعه الإدارة، ولا ينتهي بسبب عمره. يتعامل المشتري مع البائع مباشرة. لا يضمن السور دقة الإعلان ولا إتمام البيع."
            : "An account is required to publish, follow, or message. A published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age. Buyers deal with sellers directly. ALSOOR does not guarantee that a listing is accurate or that a sale will be completed."}
        </p>
      </section>
      <section>
        <h2>{locale === "ar" ? "الممنوع" : "Not allowed"}</h2>
        <p>
          {locale === "ar"
            ? "لا تنشر ما هو مخالف للنظام أو مسروق أو غير آمن أو مضلل."
            : "Do not list anything illegal, stolen, unsafe, or misleading."}
        </p>
      </section>
    </article>
  );
}
