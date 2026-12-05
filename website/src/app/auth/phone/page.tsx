import { notFound } from "next/navigation";
import { requestPreferences } from "@/lib/preferences";
import { PhoneAuthForm } from "./phone-auth-form";

export default async function PhoneAuthPage({ searchParams }: {
  searchParams: Promise<{ next?: string; mode?: string }>;
}) {
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH !== "true") notFound();
  const [{ locale }, { next, mode }] = await Promise.all([requestPreferences(), searchParams]);
  return (
    <div className="panel mx-auto max-w-md space-y-4 p-5">
      <PhoneAuthForm locale={locale} next={next} initialMode={mode === "register" || mode === "recover" ? mode : "sign-in"} />
    </div>
  );
}
