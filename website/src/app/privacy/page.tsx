import type { Metadata } from "next";
import Link from "next/link";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "خصوصية السور",
  description: "سياسة خصوصية السور ALSOOR. الإصدار 2026-11-07.",
  path: "/privacy",
});

export default async function PrivacyPage() {
  const { locale } = await requestPreferences();
  return (
    <article className="prose-alsoor">
      <h1>{locale === "ar" ? "خصوصية السور" : "ALSOOR Privacy Policy"}</h1>
      <p>2026-11-07</p>
      <section>
        <h2>{locale === "ar" ? "ما يُحفظ" : "What is stored"}</h2>
        <p>
          {locale === "ar"
            ? "يحفظ التسجيل الاسم والبريد واللغة المختارة. يحفظ الإعلان العنوان والوصف والسعر والقسم والمكان الذي تختاره. يظهر رقم الهاتف في الإعلان فقط إذا نشرته. تُحفظ الرسائل مع المحادثة."
            : "Registration stores your name, email address, and chosen language. Listings store the title, description, price, category, and place you choose. A phone number is shown on a listing only if you publish it. Messages are stored with the conversation."}
        </p>
      </section>
      <section>
        <h2>{locale === "ar" ? "ما لا يُفهرس" : "What is not indexed"}</h2>
        <p>
          {locale === "ar"
            ? "صفحات الحساب والرسائل والتنبيهات غير مفهرسة. لا يبيع السور معلوماتك كمنتج لهذه الخدمة. لا يُنشر بريد منفصل للخصوصية ولا عنوان بريدي."
            : "Private account pages, messages, and notifications are not indexed. ALSOOR does not sell your information as a product of this service. No separate privacy email address or postal address is published."}
        </p>
      </section>
      <section>
        <h2>{locale === "ar" ? "أسئلة الخصوصية" : "Privacy questions"}</h2>
        <p>
          {locale === "ar"
            ? "أسئلة الخصوصية تُرسل من صفحة الدعم بعد تسجيل الدخول، أو من الدعم داخل التطبيق."
            : "Privacy questions go through the Support page after you sign in, or through support inside the app."}{" "}
          <Link href="/support">{locale === "ar" ? "الدعم" : "Support"}</Link>
        </p>
      </section>
    </article>
  );
}
