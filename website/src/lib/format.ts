import { formatGroupedInteger, toEnglishDigits } from "./digits.ts";
import type { Locale } from "./i18n";

export function numericPrice(value: unknown): number | null {
  if (typeof value === "number") return Number.isFinite(value) ? value : null;
  if (typeof value === "string" && value.trim() !== "") {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}

export function kuwaitListingTime(value: Date, locale: Locale) {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: "Asia/Kuwait",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(value);
  const hour24 = Number(parts.find((part) => part.type === "hour")?.value ?? "0") % 24;
  const minute = (parts.find((part) => part.type === "minute")?.value ?? "00").padStart(2, "0");
  const afternoon = hour24 >= 12;
  const hour12 = hour24 % 12 === 0 ? 12 : hour24 % 12;
  const hour = String(hour12).padStart(2, "0");
  const suffix = locale === "ar" ? (afternoon ? "م" : "ص") : afternoon ? "PM" : "AM";
  return `${hour}:${minute} ${suffix}`;
}

export function formatPrice(price: number) {
  const fils = Math.round(price * 1000);
  const negative = fils < 0;
  const absolute = Math.abs(fils);
  const dinars = Math.trunc(absolute / 1000);
  const remainder = absolute % 1000;
  const grouped = new Intl.NumberFormat("en", {
    maximumFractionDigits: 0,
  }).format(dinars);
  const body =
    remainder === 0 ? grouped : `${grouped}.${String(remainder).padStart(3, "0")}`;
  return negative ? `-${body}` : body;
}

export function vehicleCardYear(attributes: unknown) {
  const raw = attributeRecord(attributes).year;
  if (typeof raw !== "number" && typeof raw !== "string") return null;
  const text = toEnglishDigits(String(raw)).trim();
  return /^\d{4}$/.test(text) ? text : null;
}

export function vehicleCardMileage(attributes: unknown) {
  const values = attributeRecord(attributes);
  const raw = values.mileage_value ?? values.mileage_km;
  if (raw == null || String(raw).trim() === "") return null;
  const grouped = formatGroupedInteger(String(raw));
  if (!grouped) return null;
  const unit = values.mileage_unit === "mi" ? "mi" : "km";
  return `${toEnglishDigits(grouped)} ${unit}`;
}

function attributeRecord(value: unknown) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return {} as Record<string, unknown>;
  return value as Record<string, unknown>;
}

export function relativePublicationTime(value: string, locale: Locale, now = Date.now()) {
  const published = Date.parse(value);
  if (!Number.isFinite(published)) return "";
  let elapsed = now - published;
  if (elapsed < 0) elapsed = 0;
  const arabic = locale === "ar";
  if (elapsed < 45_000) return arabic ? "الآن" : "just now";
  const minute = 60_000;
  const hour = 60 * minute;
  const day = 24 * hour;
  if (elapsed < hour) return ago(Math.max(1, Math.floor(elapsed / minute)), "minute", "دقيقة", "دقيقتين", "دقائق", "دقيقة", arabic);
  if (elapsed < day) return ago(Math.max(1, Math.floor(elapsed / hour)), "hour", "ساعة", "ساعتين", "ساعات", "ساعة", arabic);
  if (elapsed < 7 * day) return ago(Math.max(1, Math.floor(elapsed / day)), "day", "يوم", "يومين", "أيام", "يوماً", arabic);
  if (elapsed < 30 * day) return ago(Math.max(1, Math.floor(elapsed / day / 7)), "week", "أسبوع", "أسبوعين", "أسابيع", "أسبوعاً", arabic);
  if (elapsed < 365 * day) return ago(Math.max(1, Math.floor(elapsed / day / 30)), "month", "شهر", "شهرين", "أشهر", "شهراً", arabic);
  return ago(Math.max(1, Math.floor(elapsed / day / 365)), "year", "سنة", "سنتين", "سنوات", "سنة", arabic);
}

function ago(count: number, unit: string, one: string, two: string, few: string, many: string, arabic: boolean) {
  const digits = String(count);
  if (!arabic) return `${digits} ${count === 1 ? unit : `${unit}s`} ago`;
  if (count === 1) return `قبل ${one}`;
  if (count === 2) return `قبل ${two}`;
  return `قبل ${digits} ${count >= 3 && count <= 10 ? few : many}`;
}

export function formatWhen(value: string, locale: Locale) {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return new Intl.DateTimeFormat(locale === "ar" ? "ar-KW" : "en-GB", {
    dateStyle: "medium",
    timeStyle: "short",
  }).format(date);
}
