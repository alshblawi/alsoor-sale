import { RegisterForm } from "@/components/auth-forms";
import { requestPreferences } from "@/lib/preferences";

export default async function RegisterPage({
  searchParams,
}: {
  searchParams: Promise<{ email?: string }>;
}) {
  const { email } = await searchParams;
  const { locale } = await requestPreferences();
  return <RegisterForm locale={locale} email={typeof email === "string" ? email : ""} />;
}
