import { ForgotPasswordForm } from "@/components/auth-forms";
import { redirect } from "next/navigation";
import { requestPreferences } from "@/lib/preferences";

export default async function ForgotPasswordPage({ searchParams }: {
  searchParams: Promise<{ method?: string }>;
}) {
  const { method } = await searchParams;
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && method !== "email") redirect("/auth/phone?mode=recover");
  const { locale } = await requestPreferences();
  return <ForgotPasswordForm locale={locale} />;
}
