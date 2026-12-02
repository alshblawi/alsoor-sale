import Link from "next/link";
import { ResendConfirmation } from "@/components/auth-forms";
import { requestPreferences } from "@/lib/preferences";

const failures = {
  expired: {
    arTitle: "انتهت صلاحية الرابط",
    arBody: "اطلب رسالة تأكيد جديدة، ثم سجّل الدخول.",
    enTitle: "This link has expired",
    enBody: "Request a new confirmation email, then sign in.",
  },
  reused: {
    arTitle: "سبق استخدام هذا الرابط",
    arBody: "إذا كان البريد مؤكدًا، سجّل الدخول. وإلا اطلب رسالة جديدة.",
    enTitle: "This link was already used",
    enBody: "Sign in if your email is already confirmed. Otherwise request a new email.",
  },
  invalid: {
    arTitle: "تعذر تأكيد البريد",
    arBody: "الرابط غير صالح. اطلب رسالة جديدة ثم سجّل الدخول.",
    enTitle: "This link could not be confirmed",
    enBody: "The link is not valid. Request a new email, then sign in.",
  },
} as const;

export default async function EmailVerifiedPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string }>;
}) {
  const { status } = await searchParams;
  const { locale } = await requestPreferences();
  const failure = status === "expired" || status === "reused" || status === "invalid" || status === "error"
    ? failures[status === "error" ? "invalid" : status]
    : null;
  const recovery = status === "recovery";

  return (
    <section className="panel mx-auto w-full max-w-md space-y-6 p-8 text-center">
      <p className="text-4xl" aria-hidden="true">{failure || recovery ? "!" : "✓"}</p>
      {recovery ? (
        <>
          <div className="space-y-2">
            <h1 className="text-2xl font-semibold">هذا رابط إعادة تعيين كلمة المرور</h1>
            <p className="text-muted">افتح رسالة إعادة التعيين من التطبيق لإكمالها. تأكيد الحساب يتم من زر التأكيد فقط.</p>
          </div>
          <div className="space-y-2">
            <h2 className="text-xl font-semibold">This is a password reset link</h2>
            <p className="text-muted">Open the reset email in the app to finish. Account confirmation only happens from the Confirm account button.</p>
          </div>
        </>
      ) : failure ? (
        <>
          <div className="space-y-2">
            <h1 className="text-2xl font-semibold">{failure.arTitle}</h1>
            <p className="text-muted">{failure.arBody}</p>
          </div>
          <div className="space-y-2">
            <h2 className="text-xl font-semibold">{failure.enTitle}</h2>
            <p className="text-muted">{failure.enBody}</p>
          </div>
          <ResendConfirmation locale={locale} />
        </>
      ) : (
        <>
          <div className="space-y-2">
            <h1 className="text-2xl font-semibold">تم تأكيد بريدك</h1>
            <p className="text-muted">يمكنك الآن تسجيل الدخول من الموقع أو من التطبيق.</p>
          </div>
          <div className="space-y-2">
            <h2 className="text-xl font-semibold">Your email is confirmed</h2>
            <p className="text-muted">You can now sign in on the website or in the app.</p>
          </div>
        </>
      )}
      <Link href="/auth/sign-in" className="btn btn-primary w-full">
        تسجيل الدخول · Sign in
      </Link>
    </section>
  );
}
