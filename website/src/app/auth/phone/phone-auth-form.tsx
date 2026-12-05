"use client";

import Link from "next/link";
import { useActionState, useState } from "react";
import { phoneAuthAction } from "./actions";

type Mode = "sign-in" | "register" | "recover" | "link";

export function PhoneAuthForm({ locale, next, initialMode }: { locale: "ar" | "en"; next?: string; initialMode: Mode }) {
  const [mode, setMode] = useState(initialMode);
  const [revision, setRevision] = useState(0);
  return <Form key={revision} mode={mode} locale={locale} next={next} choose={(value) => {
    setMode(value);
    setRevision(revision + 1);
  }} />;
}

function Form({ mode, locale, next, choose }: {
  mode: Mode; locale: "ar" | "en"; next?: string; choose: (value: Mode) => void;
}) {
  const [state, action, pending] = useActionState(phoneAuthAction, {});
  const stage = state.stage ?? mode;
  const text = (ar: string, en: string) => locale === "ar" ? ar : en;
  const verify = stage === "verify-registration" || stage === "verify-recovery" || stage === "verify-link";
  const reset = stage === "new-password";
  const register = stage === "register";
  const titles = {
    "sign-in": text("الدخول برقم الهاتف", "Sign in with phone"),
    register: text("إنشاء حساب", "Create an account"),
    recover: text("استرجاع كلمة المرور", "Reset password"),
    "verify-registration": text("أدخل رمز التحقق", "Enter verification code"),
    "verify-recovery": text("أدخل رمز التحقق", "Enter verification code"),
    "new-password": text("تعيين كلمة مرور جديدة", "Choose a new password"),
    link: text("ربط رقم الهاتف بحسابك", "Link your phone number"),
    "verify-link": text("أدخل رمز التحقق", "Enter verification code"),
  };
  return (
    <form action={action} className="space-y-4" key={stage}>
      <h1 className="text-2xl font-extrabold">{titles[stage]}</h1>
      <input type="hidden" name="stage" value={stage} />
      <input type="hidden" name="next" value={next ?? ""} />
      <input type="hidden" name="locale" value={locale} />
      {verify || reset ? <input type="hidden" name="phone" value={state.phone} /> : (
        <label className="grid gap-1">{text("رقم الهاتف الكويتي (+965)", "Kuwait mobile number (+965)")}
          <input required name="phone" type="tel" autoComplete="tel" dir="ltr" defaultValue={state.phone} className="field" />
        </label>
      )}
      {register && <label className="grid gap-1">{text("الاسم", "Name")}
        <input required name="name" autoComplete="name" maxLength={120} className="field" />
      </label>}
      {verify && <label className="grid gap-1">{text("الرمز المكوّن من ٦ أرقام", "Six-digit code")}
        <input required name="token" inputMode="numeric" autoComplete="one-time-code" maxLength={6} dir="ltr" className="field" />
      </label>}
      {(register || reset || stage === "sign-in") && <label className="grid gap-1">{text("كلمة المرور", "Password")}
        <input required name="password" type="password" autoComplete={stage === "sign-in" ? "current-password" : "new-password"} inputMode={register || reset ? "numeric" : undefined} pattern={register || reset ? "[0-9]{8}" : undefined} className="field" />
        {(register || reset) && <span className="text-sm">{text("٨ أرقام فقط (0–9)", "Exactly 8 digits (0–9)")}</span>}
      </label>}
      {register && <label className="flex items-start gap-2">
        <input required type="checkbox" name="legal" className="mt-1" />
        <span>{text("أوافق على ", "I accept the ")}<Link href="/terms" target="_blank">{text("الشروط", "terms")}</Link>{text(" و", " and ")}<Link href="/privacy" target="_blank">{text("سياسة الخصوصية", "privacy policy")}</Link></span>
      </label>}
      {state.error && <p role="alert" className="text-sm text-red-600">{text("تعذّر إكمال الطلب. تأكد من البيانات وحاول مرة ثانية.", "Could not complete the request. Check the details and try again.")}</p>}
      {state.resent && <p role="status" className="text-sm">{text("تم إرسال رمز جديد.", "A new code was sent.")}</p>}
      <button type="submit" disabled={pending} className="btn btn-primary w-full">
        {pending ? "…" : verify ? text("تحقق", "Verify") : reset ? text("حفظ ودخول", "Save and sign in")
          : stage === "sign-in" ? text("دخول", "Sign in") : text("إرسال الرمز", "Send code")}
      </button>
      {verify && <button type="submit" formNoValidate name="intent" value="resend" disabled={pending} className="btn btn-line w-full">
        {text("إعادة إرسال الرمز", "Resend code")}
      </button>}
      <div className="flex flex-wrap gap-3 text-sm font-semibold">
        {stage === "sign-in" ? <>
          <Link href={`/auth/sign-in?method=email&next=${encodeURIComponent(next ?? "")}`}>{text("الدخول بالإيميل", "Sign in with email")}</Link>
          <button type="button" disabled={pending} onClick={() => choose("register")}>{text("إنشاء حساب", "Create an account")}</button>
          <button type="button" disabled={pending} onClick={() => choose("recover")}>{text("نسيت كلمة المرور", "Forgot password")}</button>
        </> : mode === "link" ? <Link href="/settings">{text("الرجوع للإعدادات", "Back to settings")}</Link>
          : <button type="button" disabled={pending} onClick={() => choose("sign-in")}>{text("الرجوع للدخول", "Back to sign in")}</button>}
      </div>
    </form>
  );
}
