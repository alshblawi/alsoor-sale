import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Disk cache for public listing and banner images.
///
/// Keys ignore the query string and only accept public Supabase object URLs.
/// Signed URLs are refused here so a token is never stored as a cache name.
class PublicImageStore {
  PublicImageStore._();

  static Directory? debugDirectory;
  static Future<Uint8List?> Function(Uri uri)? debugFetch;
  static final Map<String, File> _memory = {};
  static final Map<String, Future<File?>> _inflight = {};
  static final Map<String, Future<File?>> _storyInflight = {};

  static bool cacheable(String url) => cacheKey(url) != null;

  static String? cacheKey(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https') return null;
    if (!uri.path.contains('/storage/v1/object/public/')) return null;
    if (uri.queryParameters.containsKey('token')) return null;
    return _fnv('${uri.host}${uri.path}');
  }

  static File? peek(String url) {
    final key = cacheKey(url);
    if (key == null) return null;
    return _memory[key];
  }

  static Future<void> warm(Iterable<String> urls) async {
    for (final url in urls) {
      final key = cacheKey(url);
      if (key == null || _memory.containsKey(key)) continue;
      try {
        final file = await _file(key);
        if (await file.exists() && await file.length() > 0) {
          _memory[key] = file;
        }
      } catch (_) {}
    }
  }

  static Future<File?> ensure(String url) {
    final key = cacheKey(url);
    if (key == null) return Future<File?>.value();
    final known = _memory[key];
    if (known != null) return Future<File?>.value(known);
    return _inflight.putIfAbsent(key, () async {
      try {
        final file = await _file(key);
        if (await file.exists() && await file.length() > 0) {
          _memory[key] = file;
          return file;
        }
        final uri = Uri.parse(url);
        final bytes = await _download(uri);
        if (bytes == null || bytes.isEmpty) return null;
        final saved = await _write(file, bytes);
        _memory[key] = saved;
        return saved;
      } catch (_) {
        return null;
      } finally {
        _inflight.remove(key);
      }
    });
  }

  /// Caches one official story image by its id. The signed URL is used once
  /// and is not used as the file name.
  static Future<File?> ensureStory(String storyId, String signedUrl) async {
    if (!_storyId(storyId)) return null;
    final uri = Uri.tryParse(signedUrl.trim());
    if (uri == null || !uri.path.contains('/official-stories/')) return null;
    final key = 'story-$storyId';
    final known = _memory[key];
    if (known != null) return known;
    return _storyInflight.putIfAbsent(key, () async {
      try {
        final file = await _file(key);
        if (await file.exists() && await file.length() > 0) {
          _memory[key] = file;
          return file;
        }
        final bytes = await _download(uri);
        if (bytes == null || bytes.isEmpty) return null;
        final saved = await _write(file, bytes);
        _memory[key] = saved;
        return saved;
      } catch (_) {
        return null;
      } finally {
        _storyInflight.remove(key);
      }
    });
  }

  static File? peekStory(String storyId) => _memory['story-$storyId'];

  /// Remembers a story image that is already on disk. Tests use this to
  /// open the viewer without a second download.
  static void adoptStory(String storyId, File file) {
    if (!_storyId(storyId)) return;
    _memory['story-$storyId'] = file;
  }

  static Future<void> forget(String url) async {
    final key = cacheKey(url);
    if (key == null) return;
    _memory.remove(key);
    try {
      final file = await _file(key);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static Future<Directory> directory() => _root();

  static Future<Directory> _root() async {
    final override = debugDirectory;
    if (override != null) {
      if (!await override.exists()) await override.create(recursive: true);
      return override;
    }
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/alsoor-public-images');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<File> _file(String key) async {
    final root = await _root();
    return File('${root.path}/$key.img');
  }

  static Future<Uint8List?> _download(Uri uri) async {
    final fetch = debugFetch;
    if (fetch != null) return fetch(uri);
    final client = http.Client();
    try {
      final response = await client
          .get(uri)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final type = response.headers['content-type'] ?? '';
      if (type.contains('json') || type.startsWith('text/')) return null;
      if (response.bodyBytes.length > 12 * 1024 * 1024) return null;
      return response.bodyBytes;
    } finally {
      client.close();
    }
  }

  static Future<File> _write(File file, Uint8List bytes) async {
    final temp = File('${file.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    return temp.rename(file.path);
  }

  static bool _storyId(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }

  // 64-bit FNV-1a using the same signed wrap as the Dart VM. The original
  // literals do not fit in a JavaScript number, so the steps stay in BigInt.
  static final BigInt _fnvOffset = BigInt.parse(
    'cbf29ce484222325',
    radix: 16,
  ).toSigned(64);
  static final BigInt _fnvPrime = BigInt.parse('100000001b3', radix: 16);

  static String _fnv(String value) {
    var hash = _fnvOffset;
    for (final unit in value.codeUnits) {
      hash = (hash ^ BigInt.from(unit)).toSigned(64);
      hash = (hash * _fnvPrime).toSigned(64);
    }
    return hash.toRadixString(16);
  }
}
