import type { Metadata } from "next";
import Link from "next/link";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "عن السور | ALSOOR",
  description: "السور ALSOOR سوق إعلانات مبوبة. مع السور، إعلانك أسهل.",
  path: "/about",
});

const arabic = [
  {
    title: "عن السور",
    body: "السور ALSOOR سوق إعلانات مبوبة للأفراد والشركات. يعرض الناس ما لديهم، ويتصفح المشترون الإعلانات المنشورة، ويتواصل الطرفان مباشرة. مع السور، إعلانك أسهل. تُعرض الإعلانات العامة داخل السوق.",
  },
  {
    title: "كيف يعمل",
    body: "يتصفح المشتري ما هو معروض، ويصف البائع ما لديه. توفّر السور الإعلان والمحادثة والحساب. هي لا تشتري السلعة ولا تبيعها، ولا تحتفظ بثمنها. هذا الموقع والتطبيق يستخدمان الحسابات والإعلانات والصور والرسائل نفسها.",
  },
  {
    title: "إعلانات مجانية",
    body: "نشر الإعلان لا يفرض رسوم نشر. النشر غير مقيّد بعدد الإعلانات النشطة. إعلان الشركة يبقى مشروطًا باعتماد الشركة.",
  },
  {
    title: "مدة الإعلان",
    body: "يبقى الإعلان المنشور نشطًا إلى أن يحذفه صاحبه أو يعلّمه مباعًا أو تراجعه الإدارة. لا ينتهي الإعلان بسبب عمره.",
  },
  {
    title: "الأقسام",
    body: "ينتمي كل إعلان إلى قسم واحد من ستة عشر قسمًا: المركبات، العقارات، الإلكترونيات، المقاولات، الخدمات، التخييم، الرياضة، الحيوانات، الأزياء، ألعاب الأطفال، الزراعة والمشاتل والحدائق، الهدايا، الأثاث، الوظائف، التعليم، أو متنوع.",
  },
  {
    title: "التواصل",
    body: "يمكن للمستخدم المسجّل مراسلة مستخدم مسجّل آخر من الإعلان أو من صفحته. المتابعة ليست شرطًا. يمكن استخدام رقم الهاتف المنشور للاتصال أو لفتح واتساب. يستطيع الزائر التصفح. أما النشر والمتابعة والمراسلة فتحتاج إلى حساب.",
  },
  {
    title: "السلامة والمراجعة",
    body: "يبقى الإعلان عامًا فقط ما دام نشطًا. يمكن للسور إخفاء إعلان أو إيقاف حساب يخالف الشروط، بما في ذلك المحتوى الاحتيالي أو الممنوع. تبقى المفضلة والمتابعات والرسائل مع الحساب الذي أنشأها.",
  },
  {
    title: "الدعم والخصوصية",
    body: "تُرسل الأسئلة وطلبات الخصوصية ومساعدة الحساب إلى الدعم الفني. لم تنشر السور رقم سجل تجاري أو عنوانًا بريديًا هنا، ولا تنشر أرقام إنجازات أو شراكات.",
  },
];

const english = [
  {
    title: "About ALSOOR",
    body: "ALSOOR is a classifieds marketplace for people and businesses. People publish what they are offering, buyers look through public listings, and the two sides contact each other directly. With ALSOOR, Your Ad Is Easier! Public listings are shown in the marketplace.",
  },
  {
    title: "How it works",
    body: "Buyers look through what is offered. Sellers describe what they have. ALSOOR provides the listing, the conversation, and the account. It does not buy or sell the item, and it does not hold the payment. This website and the app use the same accounts, listings, photos, and messages.",
  },
  {
    title: "Free listings",
    body: "Publishing a listing does not charge a listing fee. Publishing is not limited by the number of active listings. A company listing still requires an approved company.",
  },
  {
    title: "Listing duration",
    body: "A published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age.",
  },
  {
    title: "Categories",
    body: "Every listing belongs to one of sixteen categories: Vehicles, Real Estate, Electronics, Contracting, Services, Camping, Sports, Animals, Fashion, Children's Toys, Agriculture, Nurseries & Gardens, Gifts, Furniture, Jobs, Education, or Miscellaneous.",
  },
  {
    title: "Communication",
    body: "A signed-in user can message another signed-in user from a listing or from that person's profile. Following is not required. A published phone number can be used to call or open WhatsApp. Guests can browse. Posting, following, and messaging require an account.",
  },
  {
    title: "Safety and moderation",
    body: "A listing is public only while it is active. ALSOOR can hide a listing or suspend an account that breaks the terms, including fraudulent or prohibited content. Favorites, follows, and messages stay with the account that created them.",
  },
  {
    title: "Support and privacy",
    body: "Questions, privacy requests, and account help go to Technical support. ALSOOR has not published a company registration number or a postal address here, and it does not publish achievement figures or partnerships.",
  },
];

export default async function AboutPage() {
  const { locale } = await requestPreferences();
  const sections = locale === "ar" ? arabic : english;
  const year = new Date().getFullYear();
  return (
    <article className="prose-alsoor px-1">
      <h1>{locale === "ar" ? "عن السور" : "About ALSOOR"}</h1>
      {sections.map((section) => (
        <section key={section.title}>
          <h2>{section.title}</h2>
          <p>{section.body}</p>
        </section>
      ))}
      <p className="mt-8">
        <Link href="/terms" className="font-semibold">{locale === "ar" ? "الشروط" : "Terms"}</Link>
        <span className="text-muted"> · </span>
        <Link href="/privacy" className="font-semibold">{locale === "ar" ? "الخصوصية" : "Privacy"}</Link>
      </p>
      <p className="copyright-line text-sm text-muted" dir={locale === "ar" ? "rtl" : "ltr"}>
        {locale === "ar"
          ? `© ${year} السور | ALSOOR. جميع الحقوق محفوظة.`
          : `© ${year} ALSOOR. All rights reserved.`}
      </p>
    </article>
  );
}
