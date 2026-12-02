import 'package:intl/intl.dart';

import '../../listings/domain/vehicle_listing.dart';

const _hiddenTechnicalValues = {
  'not_applicable',
  'null',
  'undefined',
  'unknown',
};

const _displayablePhotoMimes = {
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
  'image/heic',
  'image/heif',
};

/// Whole dinars use grouping and no decimals. A stored fractional amount
/// keeps only the digits that are not trailing zeros. The stored price is
/// not changed.
String? formatBusinessCarPrice(num? value) {
  if (value == null || value.isNaN || value.isInfinite) return null;
  final scaled = (value * 1000).round();
  final negative = scaled < 0;
  final absolute = scaled.abs();
  final dinars = absolute ~/ 1000;
  final remainder = absolute % 1000;
  final grouped = NumberFormat.decimalPattern('en').format(dinars);
  if (remainder == 0) return negative ? '-$grouped' : grouped;
  final fraction = remainder
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  final body = '$grouped.$fraction';
  return negative ? '-$body' : body;
}

/// Drops internal placeholders. A real condition such as used or new stays.
String? publicBusinessCarCondition(String? value, String languageCode) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty || _hiddenTechnicalValues.contains(raw.toLowerCase())) {
    return null;
  }
  final labels = vehicleConditionLabels(raw);
  if (labels == null) return null;
  return languageCode == 'ar' ? labels.$2 : labels.$1;
}

/// Blank and technical placeholders are not shown as a description.
String publicBusinessCarText(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty || _hiddenTechnicalValues.contains(text.toLowerCase())) {
    return '';
  }
  return text;
}

num? businessCarStoredPrice(Object? value) {
  if (value is num) return value.isNaN || value.isInfinite ? null : value;
  if (value is String && value.trim().isNotEmpty) return num.tryParse(value);
  return null;
}

bool businessCarPhotoIsDisplayable(String path, String mimeType) {
  final clean = path.trim();
  if (clean.isEmpty || clean.contains('..')) return false;
  if (clean.startsWith('car-businesses/')) return false;
  final mime = mimeType.trim().toLowerCase();
  if (mime.isEmpty) return true;
  return _displayablePhotoMimes.contains(mime);
}

/// First uploaded vehicle photo. A business logo path is never selected.
String? firstBusinessCarPhotoPath(Object? media) {
  final images = <Map<String, dynamic>>[];
  void add(Object? item) {
    if (item is! Map) return;
    final row = Map<String, dynamic>.from(item);
    if (row['media_type'] != 'image') return;
    final path = row['storage_path'];
    final mime = row['mime_type'];
    if (path is! String) return;
    if (!businessCarPhotoIsDisplayable(path, mime is String ? mime : '')) {
      return;
    }
    images.add(row);
  }

  if (media is List) {
    for (final item in media) {
      add(item);
    }
  } else {
    add(media);
  }
  images.sort((a, b) {
    final left = a['position'];
    final right = b['position'];
    return (left is num ? left : 0).compareTo(right is num ? right : 0);
  });
  if (images.isEmpty) return null;
  final path = images.first['storage_path'];
  return path is String && path.trim().isNotEmpty ? path.trim() : null;
}
