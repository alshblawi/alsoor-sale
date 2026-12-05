import { SignInForm } from "@/components/auth-forms";
import Link from "next/link";
import { redirect } from "next/navigation";
import { requestPreferences } from "@/lib/preferences";
import { postLoginPath } from "@/lib/site";

export default async function SignInPage({
  searchParams,
}: {
  searchParams: Promise<{ next?: string; notice?: string; method?: string }>;
}) {
  const { next, notice, method } = await searchParams;
  const { locale } = await requestPreferences();
  const safeNotice = notice === "confirm" || notice === "created" || notice === "confirmed" || notice === "reset" ? notice : undefined;
  const destination = postLoginPath(next);
  const phonePath = `/auth/phone?next=${encodeURIComponent(destination)}`;
  if (process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && method !== "email" && !notice) redirect(phonePath);
  return <>
    <SignInForm next={destination} locale={locale} notice={safeNotice} />
    {process.env.NEXT_PUBLIC_KUWAIT_PHONE_AUTH === "true" && (
      <Link href={phonePath} className="btn btn-line mx-auto mt-3 flex max-w-md">
        {locale === "ar" ? "الدخول برقم الهاتف" : "Sign in with phone"}
      </Link>
    )}
  </>;
}
