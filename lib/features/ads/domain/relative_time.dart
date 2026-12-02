/// Relative publication time from a real `created_at` instant.
///
/// Arabic uses singular, dual, and plural forms. Both languages compare UTC
/// instants, so the viewer's time zone does not change the elapsed time.
String relativePublicationTime({
  required DateTime publishedAt,
  required DateTime now,
  required String languageCode,
}) {
  var elapsed = now.toUtc().difference(publishedAt.toUtc());
  if (elapsed.isNegative) elapsed = Duration.zero;
  final arabic = languageCode.toLowerCase().startsWith('ar');

  if (elapsed < const Duration(seconds: 45)) {
    return arabic ? 'الآن' : 'just now';
  }
  if (elapsed < const Duration(hours: 1)) {
    final minutes = _atLeastOne(elapsed.inMinutes);
    return arabic
        ? _arabicBefore(minutes, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')
        : _englishAgo(minutes, 'minute');
  }
  if (elapsed < const Duration(days: 1)) {
    final hours = _atLeastOne(elapsed.inHours);
    return arabic
        ? _arabicBefore(hours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')
        : _englishAgo(hours, 'hour');
  }
  if (elapsed < const Duration(days: 7)) {
    final days = _atLeastOne(elapsed.inDays);
    return arabic
        ? _arabicBefore(days, 'يوم', 'يومين', 'أيام', 'يوماً')
        : _englishAgo(days, 'day');
  }
  if (elapsed < const Duration(days: 30)) {
    final weeks = _atLeastOne(elapsed.inDays ~/ 7);
    return arabic
        ? _arabicBefore(weeks, 'أسبوع', 'أسبوعين', 'أسابيع', 'أسبوعاً')
        : _englishAgo(weeks, 'week');
  }
  if (elapsed < const Duration(days: 365)) {
    final months = _atLeastOne(elapsed.inDays ~/ 30);
    return arabic
        ? _arabicBefore(months, 'شهر', 'شهرين', 'أشهر', 'شهراً')
        : _englishAgo(months, 'month');
  }
  final years = _atLeastOne(elapsed.inDays ~/ 365);
  return arabic
      ? _arabicBefore(years, 'سنة', 'سنتين', 'سنوات', 'سنة')
      : _englishAgo(years, 'year');
}

int _atLeastOne(int value) => value < 1 ? 1 : value;

String listingNumberLabel(int number, String languageCode) {
  final arabic = languageCode.toLowerCase().startsWith('ar');
  return arabic ? 'رقم الإعلان $number' : 'Listing number $number';
}

String listingViewLabel(int count, String languageCode) {
  final arabic = languageCode.toLowerCase().startsWith('ar');
  if (!arabic) return count == 1 ? '1 view' : '$count views';
  if (count == 0) return 'لا توجد مشاهدات';
  if (count == 1) return 'مشاهدة واحدة';
  if (count == 2) return 'مشاهدتان';
  if (count >= 3 && count <= 10) return '$count مشاهدات';
  return '$count مشاهدة';
}

String _englishAgo(int count, String unit) {
  final label = count == 1 ? unit : '${unit}s';
  return '$count $label ago';
}

/// 1 uses the singular, 2 the dual, 3–10 the plural, and 11+ the singular.
String _arabicBefore(
  int count,
  String one,
  String two,
  String few,
  String many,
) {
  if (count == 1) return 'قبل $one';
  if (count == 2) return 'قبل $two';
  final form = count >= 3 && count <= 10 ? few : many;
  return 'قبل $count $form';
}
