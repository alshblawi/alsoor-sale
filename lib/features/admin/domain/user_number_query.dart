import '../../../core/format/english_digits.dart';

/// The largest user number Postgres `bigint` can store.
const int maxUserNumber = 9223372036854775807;

/// Parses an exact user number.
///
/// The stored value is a positive integer, so leading zeros are not part of
/// the number: `001042` is user `1042`. Anything that is not a whole number
/// is not a user number.
int? exactUserNumber(String raw) {
  final text = toEnglishDigits(raw).trim();
  if (text.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(text)) return null;
  if (text.length > 19) return null;
  final normalized = text.replaceFirst(RegExp(r'^0+'), '');
  if (normalized.isEmpty) return null;
  final value = int.tryParse(normalized);
  if (value == null || value <= 0 || value > maxUserNumber) return null;
  return value;
}
