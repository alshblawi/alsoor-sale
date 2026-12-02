import 'english_digits.dart';

/// Kuwait is UTC+3 all year. The returned value is marked UTC so formatters
/// read these wall-clock fields directly and do not shift them again.
DateTime kuwaitWallClock(DateTime instant) {
  return instant.toUtc().add(const Duration(hours: 3));
}

/// `08:30 AM` / `08:30 PM`, or `08:30 ص` / `08:30 م`, with English digits.
String kuwaitListingTime(DateTime instant, {required bool arabic}) {
  final wall = kuwaitWallClock(instant);
  final hour24 = wall.hour;
  final afternoon = hour24 >= 12;
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final hour = hour12.toString().padLeft(2, '0');
  final minute = wall.minute.toString().padLeft(2, '0');
  final suffix = arabic
      ? (afternoon ? 'م' : 'ص')
      : (afternoon ? 'PM' : 'AM');
  return toEnglishDigits('$hour:$minute $suffix');
}
