import { ForgotPasswordForm } from "@/components/auth-forms";
import { requestPreferences } from "@/lib/preferences";

export default async function ForgotPasswordPage() {
  const { locale } = await requestPreferences();
  return <ForgotPasswordForm locale={locale} />;
}