import 'package:intl/intl.dart';

/// Display form for a stored KWD amount.
///
/// Whole dinars drop the fils. Any nonzero fils stays as three digits, so
/// 450.250 remains 450.250 and 1,200.000 becomes 1,200. The stored value is
/// not changed.
String formatKwdAmount(num value) {
  final fils = (value * 1000).round();
  final negative = fils < 0;
  final absolute = fils.abs();
  final dinars = absolute ~/ 1000;
  final remainder = absolute % 1000;
  final grouped = NumberFormat.decimalPattern('en').format(dinars);
  final body = remainder == 0
      ? grouped
      : '$grouped.${remainder.toString().padLeft(3, '0')}';
  return negative ? '-$body' : body;
}
