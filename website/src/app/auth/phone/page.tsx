import { notFound, redirect } from "next/navigation";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";
import { PhoneAuthForm } from "./phone-auth-form";

export default async function PhoneAuthPage({ searchParams }: {
  searchParams: Promise<{ next?: string; mode?: string }>;
}) {
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH !== "true") notFound();
  const [{ locale }, { next, mode }] = await Promise.all([requestPreferences(), searchParams]);
  if (mode === "link") {
    const { data: { user } } = await (await createClient()).auth.getUser();
    if (!user) redirect("/auth/sign-in?next=%2Fauth%2Fphone%3Fmode%3Dlink");
    if (user.phone_confirmed_at) redirect("/settings");
  }
  return (
    <div className="panel mx-auto max-w-md space-y-4 p-5">
      <PhoneAuthForm locale={locale} next={next} initialMode={mode === "register" || mode === "recover" || mode === "link" ? mode : "sign-in"} />
    </div>
  );
}
