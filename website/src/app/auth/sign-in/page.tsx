import { signInToAdmin } from "./admin-actions";
import { SignInForm } from "@/components/auth-forms";
import Link from "next/link";
import { redirect } from "next/navigation";
import { requestPreferences } from "@/lib/preferences";
import { postLoginPath } from "@/lib/site";

export default async function SignInPage({
  searchParams,
}: {
  searchParams: Promise<{ next?: string; notice?: string; method?: string; error?: string }>;
}) {
  const { next, notice, method, error } = await searchParams;
  if (process.env.ALSOOR_ADMIN_ONLY === "true") {
    return (
      <section className="mx-auto max-w-md px-5 py-14" dir="rtl">
        <h1 className="mb-6 text-2xl font-bold">دخول إدارة السور سيل</h1>
        {error === "credentials" && (
          <p role="alert" className="mb-4">تعذّر تسجيل الدخول. تأكد من اسم المستخدم وكلمة السر.</p>
        )}
        <form action={signInToAdmin} className="grid gap-4">
          <label className="grid gap-1">
            اسم المستخدم
            <input name="username" className="field" dir="ltr" autoComplete="username" autoCapitalize="none" maxLength={64} required />
          </label>
          <label className="grid gap-1">
            كلمة السر
            <input name="password" type="password" className="field" dir="ltr" autoComplete="current-password" maxLength={1024} required />
          </label>
          <button className="btn btn-primary" type="submit">تسجيل الدخول</button>
        </form>
      </section>
    );
  }
  const { locale } = await requestPreferences();
  const safeNotice = notice === "confirm" || notice === "created" || notice === "confirmed" || notice === "reset" ? notice : undefined;
  const destination = postLoginPath(next);
  const phonePath = `/auth/phone?next=${encodeURIComponent(destination)}`;
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && method !== "email" && !notice) redirect(phonePath);
  return <>
    <SignInForm next={destination} locale={locale} notice={safeNotice} />
    {process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && (
      <Link href={phonePath} className="btn btn-line mx-auto mt-3 flex max-w-md">
        {locale === "ar" ? "الدخول برقم الهاتف" : "Sign in with phone"}
      </Link>
    )}
  </>;
}
