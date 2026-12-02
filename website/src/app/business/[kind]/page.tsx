import Link from "next/link";
import { openLiveSupport } from "@/app/actions";
import { registrationCopy, registrationWhatsAppHref, type RegistrationKind } from "@/lib/business-registration";
import { requestPreferences } from "@/lib/preferences";
import { createClient } from "@/lib/supabase/server";
import { notFound } from "next/navigation";

export const dynamic = "force-dynamic";

export default async function BusinessRegistrationPage({
  params,
  searchParams,
}: {
  params: Promise<{ kind: string }>;
  searchParams: Promise<{ error?: string }>;
}) {
  const { kind: raw } = await params;
  const query = await searchParams;
  if (raw !== "dealership" && raw !== "agency" && raw !== "rental") notFound();
  const kind = raw as RegistrationKind;
  const { locale } = await requestPreferences();
  const arabic = locale !== "en";
  const copy = registrationCopy(kind, arabic ? "ar" : "en");
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  const profile = user
    ? await supabase.from("profiles").select("user_number").eq("id", user.id).maybeSingle()
    : null;
  const userNumber = profile?.data?.user_number;
  const whatsApp = registrationWhatsAppHref(copy.request, user ? userNumber ?? null : null);
  return (
    <article className="mx-auto max-w-2xl space-y-5">
      <h1 className="text-2xl font-extrabold">{copy.title}</h1>
      <p className="leading-7">{copy.description}</p>
      <h2 className="text-lg font-extrabold">{copy.stepsTitle}</h2>
      <ol className="list-decimal space-y-2 ps-5 leading-7">
        {copy.steps.map((step) => (
          <li key={step}>{step}</li>
        ))}
      </ol>
      {user ? null : (
        <p>{arabic
          ? "سجّل حساباً في تطبيق السور أولاً، ثم انسخ رقم المستخدم الظاهر في ملفك الشخصي."
          : "Register an ALSOOR account first, then copy the user number shown on your profile."}</p>
      )}
      {query.error ? (
        <p role="alert" className="text-sm font-semibold text-[var(--danger)]">
          {arabic ? "تعذر فتح الدعم المباشر. حاول مرة أخرى." : "Live support could not be opened. Try again."}
        </p>
      ) : null}
      <div className="grid gap-3">
        {user ? (
          <form action={openLiveSupport}>
            <input type="hidden" name="next" value={`/business/${kind}`} />
            <button className="btn btn-primary w-full" type="submit">
              {arabic ? "تواصل عبر الدعم المباشر" : "Contact live support"}
            </button>
          </form>
        ) : (
          <Link href={`/auth/register?next=/business/${kind}`} className="btn btn-primary w-full text-center">
            {arabic ? "تواصل عبر الدعم المباشر" : "Contact live support"}
          </Link>
        )}
        <a className="btn btn-line w-full text-center" href={whatsApp} target="_blank" rel="noreferrer">
          {arabic ? "تواصل عبر واتساب" : "Contact on WhatsApp"}
        </a>
      </div>
    </article>
  );
}
