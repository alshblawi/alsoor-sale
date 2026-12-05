import '../../../core/format/english_digits.dart';

String? kuwaitMobile(String input) {
  final number = toEnglishDigits(
    input,
  ).trim().replaceAll(RegExp(r'[ ()-]'), '');
  final local = number.replaceFirst(
    RegExp(r'^(?:\+965|00965|965)(?=\d{8}$)'),
    '',
  );
  return RegExp(r'^(?:41\d{6}|[569]\d{7})$').hasMatch(local)
      ? '+965$local'
      : null;
}
