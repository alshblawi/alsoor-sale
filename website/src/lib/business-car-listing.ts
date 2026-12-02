export const businessCarSaleTitle = "سيارة للبيع";
export const businessCarRentalTitle = "سيارة للإيجار";
export const maxBusinessCarPhotos = 5;
export const maxBusinessCarPhotoBytes = 8 * 1024 * 1024;

const imageTypes = new Set(["image/jpeg", "image/png", "image/webp", "image/heic"]);

/** Existing public category for a business car. No vehicle specification is implied. */
export function businessCarCategorySlug(kind: string) {
  if (kind === "rental") return "vehicles-rentals";
  if (kind === "agency") return "vehicles-new-cars";
  return "vehicles-used-cars";
}

export function businessCarTitle(kind: string) {
  return kind === "rental" ? businessCarRentalTitle : businessCarSaleTitle;
}

export function businessCarPrice(price: string): number | null | "invalid" {
  const text = englishDigits(price).trim();
  if (!text) return null;
  if (!/^\d+(\.\d{1,3})?$/.test(text)) return "invalid";
  const value = Number(text);
  if (!Number.isFinite(value) || value < 0 || value > 999999999.999) return "invalid";
  return value;
}

export function businessCarContact(phone: string | null | undefined) {
  const value = phone?.trim() ?? "";
  return /^\+(965\d{8}|966\d{9}|971\d{9}|974\d{8}|973\d{8}|968\d{8})$/.test(value) ? value : null;
}

/** Photos, price, and description may all be empty. */
export function businessCarDraftIssue(input: {
  price: string;
  description: string;
  existingPhotoCount: number;
  addedPhotoCount: number;
}) {
  if (businessCarPrice(input.price) === "invalid") return "price_invalid";
  if ([...input.description.trim()].length > 5000) return "description_invalid";
  if (
    input.existingPhotoCount < 0 ||
    input.addedPhotoCount < 0 ||
    input.addedPhotoCount > maxBusinessCarPhotos ||
    (input.addedPhotoCount > 0 && input.existingPhotoCount + input.addedPhotoCount > maxBusinessCarPhotos)
  ) {
    return "too_many_photos";
  }
  return null;
}

export function businessCarImageIssue(file: { size: number; type: string; name: string }) {
  if (file.size <= 0) return "image_invalid";
  if (file.size > maxBusinessCarPhotoBytes) return "image_too_large";
  const type = file.type === "image/jpg" ? "image/jpeg" : file.type.toLowerCase();
  if (imageTypes.has(type)) return null;
  const name = file.name.toLowerCase();
  if (name.endsWith(".jpg") || name.endsWith(".jpeg") || name.endsWith(".png") || name.endsWith(".webp") || name.endsWith(".heic")) {
    return null;
  }
  return "image_invalid";
}

export function businessCarInsert(input: {
  ownerId: string;
  businessId: string;
  kind: string;
  categoryId: string;
  description: string;
  price: string;
  contactPhone?: string | null;
}) {
  if (!input.ownerId) throw new Error("sign_in_required");
  const phone = businessCarContact(input.contactPhone);
  const price = businessCarPrice(input.price);
  return {
    car_business_id: input.businessId,
    category_id: input.categoryId,
    title: businessCarTitle(input.kind),
    description: input.description.trim(),
    price_kwd: price === "invalid" ? null : price,
    attributes: {},
    ...(phone ? { contact_phone: phone, contact_phone_published: true } : {}),
  };
}

export function businessCarUpdate(input: { description: string; price: string }) {
  const price = businessCarPrice(input.price);
  return {
    description: input.description.trim(),
    price_kwd: price === "invalid" ? null : price,
  };
}

export function keptBusinessCarPhotoIds(existingIds: string[], removedIds: string[]) {
  const removed = new Set(removedIds);
  return existingIds.filter((id) => !removed.has(id));
}

export function businessCarErrorText(code: string, arabic: boolean) {
  if (code === "price_invalid") return arabic ? "أدخل سعراً صحيحاً." : "Enter a valid price.";
  if (code === "description_invalid") return arabic ? "الوصف أطول من الحد المسموح." : "The description is too long.";
  if (code === "too_many_photos") return arabic ? "يمكن إضافة 5 صور كحد أقصى." : "A car can have at most 5 photos.";
  if (code === "image_too_large") return arabic ? "إحدى الصور أكبر من 8 ميغابايت." : "A photo is larger than 8 MB.";
  if (code === "image_invalid") return arabic ? "استخدم صورة JPEG أو PNG أو WebP أو HEIC." : "Use a JPEG, PNG, WebP, or HEIC photo.";
  if (code === "duplicate_listing") return arabic ? "لديك إعلان سيارة بنفس الوصف." : "You already have a car with the same description.";
  if (code === "image_required") return arabic ? "النشر بدون صورة يحتاج تحديث قاعدة البيانات." : "Publishing without a photo needs the latest database update.";
  if (code === "category_unavailable") return arabic ? "تصنيف السيارة غير متاح." : "This vehicle category is not available.";
  if (code === "forbidden") return arabic ? "تعذر فتح هذه السيارة." : "This car could not be opened.";
  if (code.startsWith("diagnostic:")) {
    const detail = code.slice("diagnostic:".length);
    return arabic ? `تعذر حفظ الإعلان. ${detail}` : `The advertisement could not be saved. ${detail}`;
  }
  return arabic ? "تعذر حفظ الإعلان." : "The advertisement could not be saved.";
}

export function businessCarFailureCode(message: string) {
  if (message.includes("duplicate_listing")) return "duplicate_listing";
  if (message.includes("listing_image_required")) return "image_required";
  if (message.includes("listing_image_limit")) return "too_many_photos";
  if (message.includes("car_business_forbidden")) return "forbidden";
  if (message.includes("car_business_category") || message.includes("category_not_available")) {
    return "category_unavailable";
  }
  const detail = message.replace(/\s+/g, " ").trim().slice(0, 180);
  return detail ? `diagnostic:${detail}` : "save_failed";
}

function englishDigits(value: string) {
  return value
    .replace(/[٠-٩]/g, (digit) => String("٠١٢٣٤٥٦٧٨٩".indexOf(digit)))
    .replace(/[۰-۹]/g, (digit) => String("۰۱۲۳۴۵۶۷۸۹".indexOf(digit)));
}
