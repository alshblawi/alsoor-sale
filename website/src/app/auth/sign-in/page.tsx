import { SignInForm } from "@/components/auth-forms";
import { requestPreferences } from "@/lib/preferences";
import { postLoginPath } from "@/lib/site";

export default async function SignInPage({
  searchParams,
}: {
  searchParams: Promise<{ next?: string; notice?: string }>;
}) {
  const { next, notice } = await searchParams;
  const { locale } = await requestPreferences();
  const safeNotice = notice === "confirm" || notice === "created" || notice === "confirmed" || notice === "reset" ? notice : undefined;
  return <SignInForm next={postLoginPath(next)} locale={locale} notice={safeNotice} />;
}
