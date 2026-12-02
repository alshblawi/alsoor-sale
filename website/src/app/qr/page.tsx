import { AlsoorQrCard } from "@/components/alsoor-qr-card";
import { t } from "@/lib/i18n";
import { requestPreferences } from "@/lib/preferences";

export default async function QrPage() {
  const { locale } = await requestPreferences();
  const copy = t(locale);
  return (
    <AlsoorQrCard
      title={copy.websiteQr}
      saveLabel={locale === "ar" ? "حفظ الرمز" : "Save QR"}
      shareLabel={locale === "ar" ? "مشاركة الرمز" : "Share QR"}
      savedLabel={locale === "ar" ? "تم تنزيل الرمز." : "QR downloaded."}
      sharedLabel={locale === "ar" ? "تمت المشاركة." : "Shared."}
      failedLabel={locale === "ar" ? "تعذر حفظ الرمز أو مشاركته." : "The QR could not be saved or shared."}
    />
  );
}
