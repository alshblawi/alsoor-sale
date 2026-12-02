import 'dart:math';
import 'dart:typed_data';

/// Shared checks for a category image. The database repeats them.
const categoryImageMaxBytes = 5 * 1024 * 1024;

const categoryImageMimes = {'image/jpeg', 'image/png', 'image/webp'};

/// Null when the bytes and type are acceptable.
String? categoryImageIssue({required int bytes, required String mime}) {
  final type = mime.trim().toLowerCase();
  if (!categoryImageMimes.contains(type)) return 'type';
  if (bytes <= 0 || bytes > categoryImageMaxBytes) return 'size';
  return null;
}

/// Null when the file name is not a JPG, PNG, or WEBP.
String? categoryImageMimeForName(String name) {
  final lower = name.trim().toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  return null;
}

String categoryImageExtension(String mime) {
  switch (mime.trim().toLowerCase()) {
    case 'image/png':
      return 'png';
    case 'image/webp':
      return 'webp';
    default:
      return 'jpg';
  }
}

/// `{categoryId}/{newId}.ext` so a replacement is a new cache key.
final categoryImagePathPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/'
  r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
  r'\.(jpg|jpeg|png|webp)$',
);

bool categoryImagePathAllowed(String categoryId, String path) {
  final value = path.trim().toLowerCase();
  if (value.contains('..') || !categoryImagePathPattern.hasMatch(value)) {
    return false;
  }
  return value.startsWith('${categoryId.trim().toLowerCase()}/');
}

String randomCategoryObjectId() {
  final random = Random.secure();
  final bytes = Uint8List(16);
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = random.nextInt(256);
  }
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int start, int length) => bytes
      .sublist(start, start + length)
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 2)}-${hex(6, 2)}-${hex(8, 2)}-${hex(10, 6)}';
}
