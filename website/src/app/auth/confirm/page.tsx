import Link from "next/link";
import { confirmAccount } from "@/app/actions";
import { ResendConfirmation, ResetPasswordForm } from "@/components/auth-forms";
import { requestPreferences } from "@/lib/preferences";

export const dynamic = "force-dynamic";

export default async function ConfirmAccountPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}) {
  const query = await searchParams;
  const value = (key: string) => {
    const item = query[key];
    return typeof item === "string" ? item : "";
  };
  const { locale } = await requestPreferences();
  const copyReady = locale === "ar";
  const tokenHash = value("token_hash");
  const type = value("type").toLowerCase();
  const errorCode = value("error_code") || value("error");
  const recovery = type === "recovery";
  const ready = Boolean(tokenHash) && (type === "signup" || type === "email") && !errorCode;

  return (
    <section className="panel mx-auto w-full max-w-md space-y-6 p-8 text-center">
      {recovery && tokenHash ? (
        <>
          <div className="space-y-2">
            <h1 className="text-2xl font-semibold">{copyReady ? "كلمة مرور جديدة" : "Choose a new password"}</h1>
            <p className="text-muted">{copyReady ? "أدخل كلمة المرور الجديدة مرة واحدة. يُستخدم الرابط عند الحفظ." : "Enter a new password once. The link is used when you save."}</p>
          </div>
          <ResetPasswordForm locale={locale} tokenHash={tokenHash} />
        </>
      ) : ready ? (
        <>
          <div className="space-y-2">
            <h1 className="text-2xl font-semibold">تأكيد الحساب</h1>
            <p className="text-muted">اضغط الزر مرة واحدة. لن يُستخدم الرابط قبل ذلك.</p>
          </div>
          <div className="space-y-2">
            <h2 className="text-xl font-semibold">Confirm account</h2>
            <p className="text-muted">Press the button once. The link is not used before that.</p>
          </div>
          <form action={confirmAccount}>
            <input type="hidden" name="token_hash" value={tokenHash} />
            <input type="hidden" name="type" value={type} />
            <button className="btn btn-primary w-full" type="submit">
              تأكيد الحساب · Confirm account
            </button>
          </form>
        </>
      ) : (
        <>
          <div className="space-y-2">
            <h1 className="text-2xl font-semibold">الرابط غير صالح</h1>
            <p className="text-muted">اطلب رسالة تأكيد جديدة أو سجّل الدخول إذا كان الحساب مؤكدًا.</p>
          </div>
          <div className="space-y-2">
            <h2 className="text-xl font-semibold">This link is not valid</h2>
            <p className="text-muted">Request a new confirmation email, or sign in if the account is already confirmed.</p>
          </div>
          <ResendConfirmation locale={locale} />
        </>
      )}
      {ready ? (
        <Link href="/auth/sign-in" className="font-semibold">
          تسجيل الدخول · Sign in
        </Link>
      ) : (
        <Link href="/auth/sign-in" className="btn btn-primary w-full">
          تسجيل الدخول · Sign in
        </Link>
      )}
    </section>
  );
}
