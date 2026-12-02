export function storeSaveNotice(locale: "ar" | "en", created: boolean) {
  if (created) {
    return locale === "ar" ? "تم إنشاء المتجر" : "Store created successfully";
  }
  return locale === "ar" ? "تم تحديث المتجر" : "Store updated successfully";
}
