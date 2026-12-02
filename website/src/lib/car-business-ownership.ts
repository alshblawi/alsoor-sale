export const unfinishedCarBusinessName = "setup-pending";

/** National lengths from the Flutter GccPhone catalog. Kuwait is the default only when no calling code is present. */
const gccNationalLengths: Record<string, number> = {
  "965": 8,
  "966": 9,
  "971": 9,
  "974": 8,
  "973": 8,
  "968": 8,
};

const e164Phone = /^\+[1-9]\d{6,14}$/;

function toEnglishDigits(value: string) {
  return value
    .replace(/[٠-٩]/g, (digit) => String("٠١٢٣٤٥٦٧٨٩".indexOf(digit)))
    .replace(/[۰-۹]/g, (digit) => String("۰۱۲۳۴۵۶۷۸۹".indexOf(digit)));
}

function gccSplit(value: string) {
  for (const [code, length] of Object.entries(gccNationalLengths)) {
    const dial = `+${code}`;
    if (value.startsWith(dial) && value.length === dial.length + length) {
      return { code, national: value.slice(dial.length) };
    }
  }
  return null;
}

function compactPhone(value: string | null | undefined) {
  const compact = toEnglishDigits(String(value ?? "")).replace(/[\s().-]/g, "");
  if (!compact) return null;
  if (compact.startsWith("00")) return `+${compact.slice(2)}`;
  return compact;
}

function internationalPhone(compact: string) {
  const candidate = `+${compact.replace(/\D/g, "")}`;
  if (!e164Phone.test(candidate)) throw new Error("phone_invalid");
  const startsGcc = Object.keys(gccNationalLengths).some((code) => candidate.startsWith(`+${code}`));
  if (startsGcc && !gccSplit(candidate)) throw new Error("phone_invalid");
  return candidate;
}

export function normalizeBusinessPhone(value: string | null | undefined, existing?: string | null) {
  const compact = compactPhone(value);
  if (!compact) return null;
  if (compact.startsWith("+")) return internationalPhone(compact);
  const digits = compact.replace(/\D/g, "");
  if (!digits) throw new Error("phone_invalid");
  const coded = gccSplit(`+${digits}`);
  if (coded && digits.length === coded.code.length + coded.national.length) return `+${digits}`;
  const prior = compactPhone(existing);
  let priorSplit: { code: string; national: string } | null = null;
  if (prior?.startsWith("+")) {
    try {
      priorSplit = gccSplit(internationalPhone(prior));
    } catch {
      priorSplit = null;
    }
  }
  if (priorSplit && digits.length === priorSplit.national.length) return `+${priorSplit.code}${digits}`;
  if (digits.length === gccNationalLengths["965"]) return `+965${digits}`;
  throw new Error("phone_invalid");
}

export function dialBusinessPhone(value: string | null | undefined) {
  try {
    return normalizeBusinessPhone(value);
  } catch {
    return null;
  }
}

export function localBusinessPhone(value: string | null | undefined) {
  const dial = dialBusinessPhone(value);
  if (!dial) return null;
  return gccSplit(dial)?.national ?? dial;
}

export function whatsAppBusinessPhone(value: string | null | undefined) {
  const dial = dialBusinessPhone(value);
  if (!dial) return null;
  return dial.replace(/^\+/, "");
}

export function carBusinessIsPublic(input: { status: string; kind: string; approval: string; deletedAt?: string | null }) {
  return input.deletedAt == null && input.status === "active" && (input.kind === "dealership" || input.kind === "rental" || input.approval === "approved");
}

export function carBusinessPublicName(kind: string, name: string, locale: "ar" | "en") {
  const trimmed = name.trim();
  if (trimmed && trimmed !== unfinishedCarBusinessName) return trimmed;
  const english = locale === "en";
  if (kind === "agency") return english ? "Official car agency" : "وكالة سيارات";
  if (kind === "rental") return english ? "Car rental office" : "مكتب تأجير سيارات";
  return english ? "Car dealership" : "مكتب سيارات";
}

export function carBusinessMatchesQuery(kind: string, name: string, query: string) {
  const needle = query.trim().toLowerCase();
  if (!needle) return true;
  return [name, carBusinessPublicName(kind, name, "ar"), carBusinessPublicName(kind, name, "en")]
    .join("\n")
    .toLowerCase()
    .includes(needle);
}

export function carBusinessPlaceholder(kind: string) {
  if (kind === "agency") return "/categories/vehicles-agencies.png";
  if (kind === "rental") return "/categories/vehicles-rentals.png";
  return "/categories/vehicles-dealerships.png";
}

export type CarBusinessEditInput = {
  name: string;
  description: string;
  phone: string;
  location: string;
  removeLogo?: boolean;
  replaceLogo?: boolean;
};

export type CarBusinessEditPatch = {
  name?: string;
  description?: string;
  phone?: string;
  location?: string;
  clearDescription?: boolean;
  clearPhone?: boolean;
  clearLocation?: boolean;
  removeLogo?: boolean;
  replaceLogo?: boolean;
};

/// Empty optional text clears a field only when the loaded form showed a value.
/// The business name is required and is omitted when it is unchanged.
export function carBusinessEditPatch(loaded: CarBusinessEditInput, edited: CarBusinessEditInput): CarBusinessEditPatch {
  const name = edited.name.trim();
  if (name.length < 2 || name.length > 80 || name === unfinishedCarBusinessName) {
    throw new Error("name_invalid");
  }
  const description = edited.description.trim();
  if (description.length > 2000) throw new Error("description_invalid");
  const loadedDescription = loaded.description.trim();
  const phone = edited.phone.trim();
  const loadedPhone = loaded.phone.trim();
  const location = edited.location.trim();
  if ([...location].length > 160) throw new Error("location_invalid");
  const loadedLocation = loaded.location.trim();
  const patch: CarBusinessEditPatch = {};
  if (name !== loaded.name.trim()) patch.name = name;
  if (description !== loadedDescription) {
    if (description) patch.description = description;
    else if (loadedDescription) patch.clearDescription = true;
  }
  if (phone !== loadedPhone) {
    if (phone) patch.phone = phone;
    else if (loadedPhone) patch.clearPhone = true;
  }
  if (location !== loadedLocation) {
    if (location) patch.location = location;
    else if (loadedLocation) patch.clearLocation = true;
  }
  if (edited.replaceLogo) patch.replaceLogo = true;
  else if (edited.removeLogo) patch.removeLogo = true;
  return patch;
}

export function carBusinessEditDirty(loaded: CarBusinessEditInput, edited: CarBusinessEditInput) {
  try {
    const patch = carBusinessEditPatch(loaded, edited);
    return Boolean(
      patch.name ||
        patch.description ||
        patch.phone ||
        patch.location ||
        patch.clearDescription ||
        patch.clearPhone ||
        patch.clearLocation ||
        patch.removeLogo ||
        patch.replaceLogo,
    );
  } catch {
    return true;
  }
}

export const duplicateCarBusinessOwnerAr = "هذا المستخدم لديه مكتب أو وكالة مسجلة بالفعل";
export const duplicateCarBusinessOwnerEn =
  "This user already has a registered dealership, agency, or rental office.";

export function duplicateCarBusinessOwnerMessage(locale: "ar" | "en") {
  return locale === "en" ? duplicateCarBusinessOwnerEn : duplicateCarBusinessOwnerAr;
}

export function isDuplicateCarBusinessError(message: string) {
  return /owner_has_business|car_business_exists|car_businesses_owner_id_key|23505|duplicate key/i.test(message);
}

/** A person may own any number of dealerships, agencies, and rental offices. */
export function blocksAnotherCarBusiness(ownedBusinessId?: string | null, editingBusinessId?: string | null) {
  void ownedBusinessId;
  void editingBusinessId;
  return false;
}

export function createdCarBusinessMessage(kind: string, locale: "ar" | "en") {
  const english = locale === "en";
  if (kind === "rental") {
    return english
      ? "The car rental office was created successfully."
      : "تم إنشاء مكتب تأجير السيارات بنجاح";
  }
  if (kind === "agency") {
    return english
      ? "The official car agency was created successfully."
      : "تم إنشاء وكالة السيارات بنجاح";
  }
  return english
    ? "The car dealership was created successfully."
    : "تم إنشاء مكتب السيارات بنجاح";
}

/** Maps a PostgREST or constraint failure onto a stable code. */
export function carBusinessDatabaseError(message: string) {
  if (isDuplicateCarBusinessError(message)) return "save_rejected";
  if (/car_businesses_phone_check/i.test(message)) return "phone_invalid";
  if (/car_businesses_location_check/i.test(message)) return "location_invalid";
  if (/admin_required/i.test(message)) return "admin_required";
  if (/row-level security|permission denied|42501/i.test(message)) return "save_rejected";
  if (message === "save_failed") return "save_rejected";
  return message;
}

export function carBusinessErrorText(message: string, locale: "ar" | "en") {
  const code = carBusinessDatabaseError(message);
  if (isDuplicateCarBusinessError(code)) return duplicateCarBusinessOwnerMessage(locale);
  const english = locale === "en";
  message = code;
  if (message === "phone_invalid") {
    return english
      ? "Enter a local number such as 12345678, or a full international number."
      : "أدخل الرقم المحلي مثل 12345678، أو الرقم الدولي كاملاً.";
  }
  if (message === "agency_pending") {
    return english
      ? "The agency was created and still needs approval before it appears publicly."
      : "تم إنشاء الوكالة، وتحتاج إلى موافقة قبل ظهورها للعموم.";
  }
  if (message === "owner_not_found") {
    return english ? "That profile number was not found." : "رقم المستخدم غير موجود.";
  }
  if (message === "admin_required") {
    return english ? "Only an administrator can create a car business." : "إنشاء النشاط متاح للمسؤول فقط.";
  }
  if (message === "location_invalid") {
    return english ? "The location must be 160 characters or fewer." : "الموقع يجب ألا يزيد عن 160 حرفاً.";
  }
  if (message === "delete_failed") {
    return english
      ? "The business could not be deleted. Please try again."
      : "تعذر حذف النشاط، يرجى المحاولة مرة أخرى.";
  }
  if (message === "save_rejected") {
    return english
      ? "This account is not allowed to update that business."
      : "تعذر حفظ النشاط. هذا الحساب غير مسموح له بتعديل هذا السجل.";
  }
  if (message === "invalid") {
    return english ? "Check the business name and description." : "تحقق من اسم النشاط والنبذة.";
  }
  if (message === "save_failed") {
    return english ? "The business could not be saved." : "تعذر حفظ النشاط.";
  }
  if (message === "logo_failed" || message === "logo_too_large" || message === "logo_type") {
    return english
      ? "The business was saved, but the logo could not be uploaded."
      : "تم حفظ النشاط، وتعذر رفع الشعار.";
  }
  return message;
}
