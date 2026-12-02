import '../../../core/format/english_digits.dart';
import 'listing_models.dart';

enum ListingFieldIssue {
  categoryRequired,
  titleInvalid,
  descriptionInvalid,
  priceInvalid,
  countryRequired,
  locationRequired,
  imageRequired,
  imageTooLarge,
  imageType,
  imageUnavailable,
  tooManyPhotos,
  videoTooLarge,
  videoType,
  videoTooLong,
  videoUnavailable,
  permissionDenied,
  attributeRequired,
  attributeInvalid,
  phoneInvalid,
  phoneConsent,
  originMismatch,
}

/// Client-side checks that mirror the listing column constraints.
abstract final class ListingInput {
  static final RegExp _price = RegExp(r'^(?:0|[1-9]\d{0,8})(?:\.\d{1,3})?$');
  static final RegExp _integer = RegExp(r'^-?\d+$');
  static final RegExp _number = RegExp(r'^-?(?:0|[1-9]\d*)(?:\.\d+)?$');
  static final RegExp _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static ListingFieldIssue? titleIssue(String value) {
    final length = value.trim().runes.length;
    if (length < 3 || length > 120) return ListingFieldIssue.titleInvalid;
    return null;
  }

  static ListingFieldIssue? descriptionIssue(String value) {
    final length = value.trim().runes.length;
    if (length > 5000) return ListingFieldIssue.descriptionInvalid;
    return null;
  }

  static ListingFieldIssue? priceIssue(String value) {
    final text = toEnglishDigits(value).trim();
    if (!_price.hasMatch(text)) return ListingFieldIssue.priceInvalid;
    final parsed = num.parse(text);
    if (parsed < 0 || parsed > 999999999.999) {
      return ListingFieldIssue.priceInvalid;
    }
    return null;
  }

  static num parsePrice(String value) =>
      num.parse(toEnglishDigits(value).trim());

  static ListingFieldIssue? imageIssue({
    required int? byteLength,
    required String? mimeType,
  }) {
    if (byteLength == null || mimeType == null) {
      return mimeType == null && byteLength != null
          ? ListingFieldIssue.imageType
          : ListingFieldIssue.imageRequired;
    }
    if (!ListingImage.allowedMimeTypes.contains(mimeType)) {
      return ListingFieldIssue.imageType;
    }
    if (byteLength <= 0) return ListingFieldIssue.imageRequired;
    if (byteLength > ListingImage.maxBytes) {
      return ListingFieldIssue.imageTooLarge;
    }
    return null;
  }

  static ListingFieldIssue? photosIssue(List<ListingImage> photos) {
    if (photos.isEmpty) return ListingFieldIssue.imageRequired;
    if (photos.length > ListingImage.maxCount) {
      return ListingFieldIssue.tooManyPhotos;
    }
    for (final photo in photos) {
      final issue = imageIssue(
        byteLength: photo.bytes.length,
        mimeType: photo.mimeType,
      );
      if (issue != null) return issue;
    }
    return null;
  }

  /// Existing photos and newly selected photos are counted together.
  ///
  /// A stored set that is already above 5 can stay. Adding any photo that
  /// would make the listing contain more than 5 is rejected.
  static ListingFieldIssue? addedPhotosIssue({
    required int existingCount,
    required int addedCount,
  }) {
    if (existingCount < 0 ||
        addedCount < 0 ||
        addedCount > ListingImage.maxCount) {
      return ListingFieldIssue.tooManyPhotos;
    }
    if (addedCount == 0) return null;
    if (existingCount + addedCount > ListingImage.maxCount) {
      return ListingFieldIssue.tooManyPhotos;
    }
    return null;
  }

  /// Null [byteLength] and [mimeType] means the ad has no video.
  static ListingFieldIssue? videoIssue({
    int? byteLength,
    String? mimeType,
    double? durationSeconds,
  }) {
    if (byteLength == null && mimeType == null) return null;
    if (mimeType == null || !ListingVideo.allowedMimeTypes.contains(mimeType)) {
      return ListingFieldIssue.videoType;
    }
    if (byteLength == null || byteLength <= 0) {
      return ListingFieldIssue.videoUnavailable;
    }
    if (byteLength > ListingVideo.maxBytes) {
      return ListingFieldIssue.videoTooLarge;
    }
    if (durationSeconds == null ||
        durationSeconds > ListingVideo.maxDurationSeconds) {
      return ListingFieldIssue.videoTooLong;
    }
    if (durationSeconds <= 0) {
      return ListingFieldIssue.videoUnavailable;
    }
    return null;
  }

  static ListingFieldIssue? attributeIssue(
    ListingAttribute attribute,
    String raw,
  ) {
    final text = toEnglishDigits(raw).trim();
    if (text.isEmpty && !attribute.isRequired) {
      if (attribute.type == ListingAttributeType.boolean) {
        return null;
      }
      return null;
    }
    switch (attribute.type) {
      case ListingAttributeType.text:
        if (text.isEmpty) return ListingFieldIssue.attributeRequired;
        if (text.runes.length > 200) return ListingFieldIssue.attributeInvalid;
        return null;
      case ListingAttributeType.integer:
        if (text.isEmpty) return ListingFieldIssue.attributeRequired;
        if (!_integer.hasMatch(text)) return ListingFieldIssue.attributeInvalid;
        final parsed = int.parse(text);
        if (!_inRange(parsed, attribute)) {
          return ListingFieldIssue.attributeInvalid;
        }
        return null;
      case ListingAttributeType.number:
        if (text.isEmpty) return ListingFieldIssue.attributeRequired;
        if (!_number.hasMatch(text)) return ListingFieldIssue.attributeInvalid;
        final parsed = num.parse(text);
        if (!_inRange(parsed, attribute)) {
          return ListingFieldIssue.attributeInvalid;
        }
        return null;
      case ListingAttributeType.boolean:
        if (text != 'true' && text != 'false') {
          return ListingFieldIssue.attributeRequired;
        }
        return null;
      case ListingAttributeType.select:
        if (text.isEmpty) return ListingFieldIssue.attributeRequired;
        final known = attribute.options.any((option) => option.value == text);
        return known ? null : ListingFieldIssue.attributeInvalid;
      case ListingAttributeType.date:
        if (text.isEmpty) return ListingFieldIssue.attributeRequired;
        if (!_date.hasMatch(text) || DateTime.tryParse(text) == null) {
          return ListingFieldIssue.attributeInvalid;
        }
        return null;
      case ListingAttributeType.multiSelect:
        return ListingFieldIssue.attributeInvalid;
    }
  }

  /// JSON value stored in `listings.attributes`. Null when [raw] is not valid.
  static Object? encodeAttribute(ListingAttribute attribute, String raw) {
    if (attributeIssue(attribute, raw) != null) return null;
    final text = raw.trim();
    if (text.isEmpty) return null;
    return switch (attribute.type) {
      ListingAttributeType.text || ListingAttributeType.date => text,
      ListingAttributeType.integer => int.parse(text),
      ListingAttributeType.number => num.parse(text),
      ListingAttributeType.boolean => text == 'true',
      ListingAttributeType.select => text,
      ListingAttributeType.multiSelect => null,
    };
  }

  static bool _inRange(num value, ListingAttribute attribute) {
    final min = attribute.min;
    final max = attribute.max;
    if (min != null && value < min) return false;
    if (max != null && value > max) return false;
    return true;
  }
}

/// Prefers a reported image MIME type, then the file extension.
String? mimeTypeForName(String name, {String? reported}) {
  const aliases = {'image/jpg': 'image/jpeg', 'image/heif': 'image/heic'};
  final reportedMime = reported?.toLowerCase();
  final normalized = aliases[reportedMime] ?? reportedMime;
  if (normalized != null &&
      ListingImage.allowedMimeTypes.contains(normalized)) {
    return normalized;
  }
  final lower = name.toLowerCase();
  if (lower.endsWith('.jpeg') || lower.endsWith('.jpg')) return 'image/jpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
  return null;
}

/// MIME type from the file signature. The iOS picker often renames HEIC to `.jpg`.
String? mimeTypeForBytes(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  if (bytes.length >= 12 &&
      bytes[4] == 0x66 &&
      bytes[5] == 0x74 &&
      bytes[6] == 0x79 &&
      bytes[7] == 0x70) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    const heicBrands = {
      'heic',
      'heix',
      'hevc',
      'hevx',
      'heim',
      'heis',
      'avci',
      'mif1',
      'msf1',
      'heif',
    };
    if (heicBrands.contains(brand)) return 'image/heic';
    if (brand == 'avif' || brand == 'avis') return 'image/avif';
  }
  if (bytes.length >= 6) {
    final gif = String.fromCharCodes(bytes.sublist(0, 6));
    if (gif == 'GIF87a' || gif == 'GIF89a') return 'image/gif';
  }
  if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
    return 'image/bmp';
  }
  if (bytes.length >= 4 &&
      ((bytes[0] == 0x49 &&
              bytes[1] == 0x49 &&
              bytes[2] == 0x2A &&
              bytes[3] == 0x00) ||
          (bytes[0] == 0x4D &&
              bytes[1] == 0x4D &&
              bytes[2] == 0x00 &&
              bytes[3] == 0x2A))) {
    return 'image/tiff';
  }
  if (bytes.length >= 4 &&
      bytes[0] == 0x00 &&
      bytes[1] == 0x00 &&
      bytes[2] == 0x01 &&
      bytes[3] == 0x00) {
    return 'image/x-icon';
  }
  return null;
}

/// Prefers the byte signature over the filename. iOS may report HEIC bytes as `.jpg`.
String? imageMime(List<int> bytes, {required String name, String? reported}) {
  return mimeTypeForBytes(bytes) ?? mimeTypeForName(name, reported: reported);
}

/// Prefers the byte signature over the filename for MP4 and MOV.
///
/// A supported video keeps its real container even when the picker renamed
/// the file. A known image or unsupported container is never accepted just
/// because the name ends in `.mp4` or `.mov`.
String? videoMime(List<int> bytes, {required String name, String? reported}) {
  final fromBytes = mimeTypeForVideoBytes(bytes);
  if (fromBytes != null) return fromBytes;
  if (mimeTypeForBytes(bytes) != null || isUnsupportedMediaContainer(bytes)) {
    return null;
  }
  return mimeTypeForVideo(name, reported: reported);
}

/// ISO BMFF brands used by MP4 and QuickTime. HEIC brands are not videos.
String? mimeTypeForVideoBytes(List<int> bytes) {
  if (bytes.length >= 12 &&
      bytes[4] == 0x66 &&
      bytes[5] == 0x74 &&
      bytes[6] == 0x79 &&
      bytes[7] == 0x70) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    const quickTime = {'qt  ', 'mov '};
    const mp4 = {
      'isom',
      'iso2',
      'iso4',
      'iso5',
      'iso6',
      'mp41',
      'mp42',
      'mp71',
      'avc1',
      'av01',
      'hvc1',
      'hev1',
      'dvh1',
      'M4V ',
      'M4VH',
      'M4VP',
      'F4V ',
      'f4v ',
      'mmp4',
      'dash',
      'msdh',
      'ndsc',
      'MSNV',
      'ndas',
      'ndss',
      'nvos',
    };
    if (quickTime.contains(brand)) return 'video/quicktime';
    if (mp4.contains(brand)) return 'video/mp4';
    return null;
  }
  if (bytes.length >= 8) {
    final atom = String.fromCharCodes(bytes.sublist(4, 8));
    if (atom == 'moov' || atom == 'mdat' || atom == 'wide' || atom == 'free') {
      return 'video/quicktime';
    }
  }
  return null;
}

/// True for containers the listing buckets cannot store as-is.
///
/// 3GP, WebM, Matroska, AVI, and Ogg are recognized so a `.mp4` filename
/// cannot relabel them. Images are handled by [mimeTypeForBytes].
bool isUnsupportedMediaContainer(List<int> bytes) {
  if (bytes.length >= 4 &&
      bytes[0] == 0x1A &&
      bytes[1] == 0x45 &&
      bytes[2] == 0xDF &&
      bytes[3] == 0xA3) {
    return true;
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x41 &&
      bytes[9] == 0x56 &&
      bytes[10] == 0x49 &&
      bytes[11] == 0x20) {
    return true;
  }
  if (bytes.length >= 4 &&
      bytes[0] == 0x4F &&
      bytes[1] == 0x67 &&
      bytes[2] == 0x67 &&
      bytes[3] == 0x53) {
    return true;
  }
  if (bytes.length >= 12 &&
      bytes[4] == 0x66 &&
      bytes[5] == 0x74 &&
      bytes[6] == 0x79 &&
      bytes[7] == 0x70) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    const foreign = {'3gp4', '3gp5', '3gp6', '3g2a', '3g2b', '3g2c'};
    if (foreign.contains(brand)) return true;
  }
  return false;
}

/// GCC mobile numbers stored as E.164. Lengths are the national number
/// without the trunk prefix: Kuwait, Qatar, Bahrain, and Oman use 8 digits;
/// Saudi Arabia and the UAE use 9.
abstract final class GccPhone {
  static const Map<String, int> lengths = {
    '+965': 8,
    '+966': 9,
    '+971': 9,
    '+974': 8,
    '+973': 8,
    '+968': 8,
  };

  static final RegExp _e164 = RegExp(
    r'^\+(965\d{8}|966\d{9}|971\d{9}|974\d{8}|973\d{8}|968\d{8})$',
  );

  static String digits(String value) =>
      toEnglishDigits(value).replaceAll(RegExp(r'\D'), '');

  static ListingFieldIssue? nationalIssue(String dialCode, String national) {
    final expected = lengths[dialCode];
    final number = digits(national);
    if (expected == null || number.length != expected) {
      return ListingFieldIssue.phoneInvalid;
    }
    return null;
  }

  static ListingFieldIssue? consentIssue(bool consent) {
    return consent ? null : ListingFieldIssue.phoneConsent;
  }

  /// Blank numbers are allowed. A typed number must match the country and
  /// have publishing consent.
  static ListingFieldIssue? phoneFormIssue({
    required String dialCode,
    required String national,
    required bool consent,
  }) {
    if (national.trim().isEmpty) return null;
    final format = nationalIssue(dialCode, national);
    if (format != null) return format;
    return consentIssue(consent);
  }

  /// E.164 when the number can be published, otherwise the trimmed text so a
  /// caller can reject it. Blank text stays blank.
  static String listingContactPhone({
    required String dialCode,
    required String national,
    required bool consent,
  }) {
    if (national.trim().isEmpty) return '';
    if (phoneFormIssue(
          dialCode: dialCode,
          national: national,
          consent: consent,
        ) !=
        null) {
      return national.trim();
    }
    return e164(dialCode, national) ?? national.trim();
  }

  static String? e164(String dialCode, String national) {
    if (nationalIssue(dialCode, national) != null) return null;
    return '$dialCode${digits(national)}';
  }

  static bool isE164(String value) => _e164.hasMatch(value);

  static ({String dial, String national})? split(String value) {
    for (final entry in lengths.entries) {
      if (value.startsWith(entry.key) &&
          value.length == entry.key.length + entry.value) {
        return (dial: entry.key, national: value.substring(entry.key.length));
      }
    }
    return null;
  }
}

/// Prefers a reported video MIME type, then the file extension.
String? mimeTypeForVideo(String name, {String? reported}) {
  const aliases = {
    'video/mov': 'video/quicktime',
    'video/x-quicktime': 'video/quicktime',
  };
  final reportedMime = reported?.toLowerCase();
  final normalized = aliases[reportedMime] ?? reportedMime;
  if (normalized != null &&
      ListingVideo.allowedMimeTypes.contains(normalized)) {
    return normalized;
  }
  final lower = name.toLowerCase();
  if (lower.endsWith('.mp4') || lower.endsWith('.m4v')) return 'video/mp4';
  if (lower.endsWith('.mov')) return 'video/quicktime';
  return null;
}
