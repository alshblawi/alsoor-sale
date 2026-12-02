import 'package:flutter/services.dart';

const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const _persian = '۰۱۲۳۴۵۶۷۸۹';

/// Keeps Western digits and converts Eastern Arabic or Persian digits to them.
class EnglishDigitFormatter extends TextInputFormatter {
  const EnglishDigitFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = toEnglishDigits(newValue.text);
    if (text == newValue.text) return newValue;
    return TextEditingValue(
      text: text,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}

/// Eastern Arabic and Persian digits become ASCII 0–9. Other characters stay.
String toEnglishDigits(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final character = String.fromCharCode(rune);
    final arabic = _arabicIndic.indexOf(character);
    if (arabic >= 0) {
      buffer.write(arabic);
      continue;
    }
    final persian = _persian.indexOf(character);
    if (persian >= 0) {
      buffer.write(persian);
      continue;
    }
    buffer.write(character);
  }
  return buffer.toString();
}

/// ASCII digits only, after converting Eastern Arabic and Persian digits.
String digitsOnly(String value) {
  return toEnglishDigits(value).replaceAll(RegExp('[^0-9]'), '');
}

/// `100000` becomes `100,000`. Leading zeros collapse. At most seven digits.
String formatGroupedInteger(String value) {
  var digits = digitsOnly(value);
  if (digits.isEmpty) return '';
  if (digits.length > 7) digits = digits.substring(0, 7);
  digits = digits.replaceFirst(RegExp(r'^0+(?=.)'), '');
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    final remaining = digits.length - index;
    if (index > 0 && remaining % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

int _cursorAfterDigits(String formatted, int digitsBefore) {
  if (digitsBefore <= 0) return 0;
  var seen = 0;
  for (var index = 0; index < formatted.length; index++) {
    if (formatted[index] == ',') continue;
    seen++;
    if (seen >= digitsBefore) return index + 1;
  }
  return formatted.length;
}

/// Formats a mileage field as a grouped integer and keeps the caret on the
/// same digit after commas and digit conversion.
TextEditingValue formatMileageEditingValue(TextEditingValue value) {
  final raw = value.text;
  final extent = value.selection.isValid
      ? value.selection.extentOffset.clamp(0, raw.length)
      : raw.length;
  final digitsBefore = digitsOnly(raw.substring(0, extent)).length;
  final formatted = formatGroupedInteger(raw);
  final cappedBefore = digitsBefore > 7 ? 7 : digitsBefore;
  return TextEditingValue(
    text: formatted,
    selection: TextSelection.collapsed(
      offset: _cursorAfterDigits(formatted, cappedBefore),
    ),
  );
}
