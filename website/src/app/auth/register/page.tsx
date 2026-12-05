import { RegisterForm } from "@/components/auth-forms";
import { redirect } from "next/navigation";
import { requestPreferences } from "@/lib/preferences";

export default async function RegisterPage({
  searchParams,
}: {
  searchParams: Promise<{ email?: string; method?: string }>;
}) {
  const { email, method } = await searchParams;
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && method !== "email" && !email) redirect("/auth/phone?mode=register");
  const { locale } = await requestPreferences();
  return <RegisterForm locale={locale} email={typeof email === "string" ? email : ""} />;
}
