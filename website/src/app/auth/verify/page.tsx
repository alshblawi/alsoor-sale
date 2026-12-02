import type { Metadata } from "next";
import { OtpForm } from "@/components/otp-form";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "تأكيد البريد",
  description: "أكّد حساب السور من رسالة البريد: رمز من 6 أرقام أو رابط التأكيد.",
  path: "/auth/verify",
});

export default async function VerifyEmailPage({
  searchParams,
}: {
  searchParams: Promise<{ email?: string; sent?: string }>;
}) {
  const { email, sent } = await searchParams;
  const { locale } = await requestPreferences();
  const address = typeof email === "string" ? email.trim() : "";
  return <OtpForm locale={locale} email={address} sent={sent === "1"} />;
}
