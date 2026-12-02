const arabicIndic = "٠١٢٣٤٥٦٧٨٩";
const persian = "۰۱۲۳۴۵۶۷۸۹";

export function toEnglishDigits(value: string) {
  let result = "";
  for (const character of value) {
    const arabic = arabicIndic.indexOf(character);
    if (arabic >= 0) {
      result += String(arabic);
      continue;
    }
    const eastern = persian.indexOf(character);
    if (eastern >= 0) {
      result += String(eastern);
      continue;
    }
    result += character;
  }
  return result;
}

export function digitsOnly(value: string) {
  return toEnglishDigits(value).replace(/[^0-9]/g, "");
}

export function formatGroupedInteger(value: string) {
  let digits = digitsOnly(value);
  if (!digits) return "";
  if (digits.length > 7) digits = digits.slice(0, 7);
  digits = digits.replace(/^0+(?=.)/, "");
  let grouped = "";
  for (let index = 0; index < digits.length; index += 1) {
    const remaining = digits.length - index;
    if (index > 0 && remaining % 3 === 0) grouped += ",";
    grouped += digits[index];
  }
  return grouped;
}

export function caretAfterDigits(formatted: string, digitsBefore: number) {
  if (digitsBefore <= 0) return 0;
  let seen = 0;
  for (let index = 0; index < formatted.length; index += 1) {
    if (formatted[index] === ",") continue;
    seen += 1;
    if (seen >= digitsBefore) return index + 1;
  }
  return formatted.length;
}
