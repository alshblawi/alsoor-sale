import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const fullscreenAdBucket = 'fullscreen-ads';
const _dailyKey = 'fullscreen_ad.daily';

/// Campaigns this visitor should not be offered again right now.
List<String> excludedFullscreenAds({
  required Set<String> seenThisSession,
  required Map<String, String> dailySeenOn,
  required String today,
}) {
  return {
    ...seenThisSession,
    for (final entry in dailySeenOn.entries)
      if (entry.value == today) entry.key,
  }.toList();
}

class FullscreenCreative {
  const FullscreenCreative({
    required this.id,
    required this.bytes,
    required this.destinationUrl,
    required this.frequency,
  });

  final String id;
  final Uint8List bytes;
  final String? destinationUrl;
  final String frequency;
}

/// Loads at most one campaign during startup. A slow or failed read is
/// dropped so the homepage is never held back.
class FullscreenAdSession {
  FullscreenAdSession._();

  static SupabaseClient? _client;
  static FullscreenCreative? _ready;
  static var _closed = false;
  static final Set<String> _session = {};

  static Future<void> prepare(SupabaseClient? client) async {
    _client = client;
    if (client == null || kIsWeb || _closed) return;
    try {
      final excluded = await _excluded();
      final raw = await client
          .rpc('next_fullscreen_ad', params: {'p_exclude': excluded})
          .timeout(const Duration(seconds: 2));
      final row = raw is List && raw.isNotEmpty
          ? raw.first
          : raw is Map
          ? raw
          : null;
      if (row is! Map || _closed) return;
      final id = row['id']?.toString() ?? '';
      final path = row['image_path']?.toString() ?? '';
      if (id.isEmpty || path.isEmpty || path.contains('..')) return;
      final url = client.storage.from(fullscreenAdBucket).getPublicUrl(path);
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 2));
      if (_closed || response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return;
      }
      if (!await _decodes(response.bodyBytes) || _closed) return;
      final destination = row['destination_url']?.toString();
      if (_closed) return;
      _ready = FullscreenCreative(
        id: id,
        bytes: response.bodyBytes,
        destinationUrl:
            destination != null && destination.startsWith('https://')
            ? destination
            : null,
        frequency: row['frequency']?.toString() == 'daily'
            ? 'daily'
            : 'session',
      );
    } catch (_) {
      _ready = null;
    }
  }

  /// The ad that is ready at the moment the splash ends. A later download
  /// is ignored.
  static FullscreenCreative? claim() {
    _closed = true;
    final ad = _ready;
    _ready = null;
    if (ad != null) _session.add(ad.id);
    return ad;
  }

  static Future<void> remember(FullscreenCreative ad) async {
    _session.add(ad.id);
    if (ad.frequency != 'daily') return;
    final preferences = await SharedPreferences.getInstance();
    final daily = _readDaily(preferences.getString(_dailyKey));
    daily[ad.id] = _today();
    final kept = daily.entries.where((entry) => entry.value == _today());
    await preferences.setString(
      _dailyKey,
      kept.map((entry) => '${entry.key}|${entry.value}').join(','),
    );
  }

  static Future<void> record(String id, String event) async {
    final client = _client;
    if (client == null || id.isEmpty) return;
    try {
      await client.rpc(
        'record_fullscreen_ad_event',
        params: {'p_ad_id': id, 'p_event': event},
      );
    } catch (_) {}
  }

  /// A portrait creative is kept only when it can be decoded. The decoded
  /// frame is released so the overlay can decode once, at screen size.
  static Future<bool> _decodes(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 8);
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      codec.dispose();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<String>> _excluded() async {
    final preferences = await SharedPreferences.getInstance();
    return excludedFullscreenAds(
      seenThisSession: _session,
      dailySeenOn: _readDaily(preferences.getString(_dailyKey)),
      today: _today(),
    );
  }

  static Map<String, String> _readDaily(String? raw) {
    final daily = <String, String>{};
    for (final part in (raw ?? '').split(',')) {
      final pieces = part.split('|');
      if (pieces.length == 2 && pieces[0].isNotEmpty) {
        daily[pieces[0]] = pieces[1];
      }
    }
    return daily;
  }

  static String _today() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }
}
