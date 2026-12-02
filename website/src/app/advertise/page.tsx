import type { Metadata } from "next";
import { publicMetadata } from "@/lib/metadata";
import { requestPreferences } from "@/lib/preferences";

export const metadata: Metadata = publicMetadata({
  title: "الإعلان في السور",
  description: "للإعلان داخل موقع وتطبيق السور ALSOOR، اتصل على 69663320.",
  path: "/advertise",
});

export default async function AdvertisePage() {
  const { locale } = await requestPreferences();
  return (
    <article className="prose-alsoor">
      <h1>{locale === "ar" ? "الإعلان في السور" : "Advertise on ALSOOR"}</h1>
      <p>
        {locale === "ar"
          ? "للمساحة الإعلانية داخل موقع وتطبيق ALSOOR، اتصل على الرقم المنشور:"
          : "For advertising space on the ALSOOR website and app, call the published number:"}
      </p>
      <p>
        <a className="text-3xl font-extrabold" dir="ltr" href="tel:69663320">69663320</a>
      </p>
    </article>
  );
}
