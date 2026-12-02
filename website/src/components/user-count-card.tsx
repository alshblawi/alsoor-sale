"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";

export function UserCountCard({
  locale,
  displayed,
  flutterVerified,
  error,
}: {
  locale: "ar" | "en";
  displayed: number | null;
  flutterVerified: number;
  error: string | null;
}) {
  const router = useRouter();
  const [shown, setShown] = useState(displayed);
  const [added, setAdded] = useState(flutterVerified);
  const [failed, setFailed] = useState(error != null && displayed == null);

  useEffect(() => {
    if (typeof displayed === "number") {
      setShown(displayed);
      setAdded(flutterVerified);
      setFailed(false);
    } else if (error) {
      setFailed(true);
    }
  }, [displayed, flutterVerified, error]);

  useEffect(() => {
    const refresh = () => {
      if (document.visibilityState === "visible") router.refresh();
    };
    document.addEventListener("visibilitychange", refresh);
    return () => document.removeEventListener("visibilitychange", refresh);
  }, [router]);

  const title = locale === "ar" ? "عدد المستخدمين" : "User Count";
  const caption = locale === "ar"
    ? "هذا الرقم الابتدائي خط أساس إداري، وليس عدد الحسابات الموثّقة."
    : "This starting figure is an administrative baseline, not a verified user count.";
  const addedLabel = locale === "ar"
    ? `أُضيف ${added} بعد التحقق من التطبيق`
    : `${added} Flutter accounts added after verification`;
  const retry = locale === "ar" ? "إعادة المحاولة" : "Try again";
  const unavailable = locale === "ar" ? "العداد غير متاح بعد." : "The counter is not available yet.";

  return (
    <section className="rounded-2xl border border-line px-4 py-3">
      <p className="text-sm font-bold">{title}</p>
      {typeof shown === "number" ? (
        <>
          <p className="text-3xl font-extrabold">{shown.toLocaleString("en-US")}</p>
          <p className="text-xs text-muted">{addedLabel}</p>
        </>
      ) : failed ? (
        <p className="text-sm text-[var(--danger)]">{unavailable}</p>
      ) : (
        <p className="text-sm text-muted">…</p>
      )}
      {failed ? (
        <button className="btn mt-2" type="button" onClick={() => router.refresh()}>
          {retry}
        </button>
      ) : null}
      <p className="mt-1 text-xs text-muted">{caption}</p>
    </section>
  );
}
