import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/cache/recent_value.dart';
import 'listing_quota.dart';

/// One live home banner. Empty results mean the advertising placeholder.
class HomeBanner {
  const HomeBanner({
    required this.id,
    required this.imageUrl,
    required this.linkType,
    this.linkValue,
    this.title = '',
    this.intervalSeconds = 6,
  });

  final String id;
  final String imageUrl;
  final String linkType;
  final String? linkValue;
  final String title;
  final int intervalSeconds;
}

abstract class BannerRepository {
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  });

  /// Emits after a public banner is saved, replaced, reordered, disabled, or
  /// deleted, and again when the realtime connection comes back.
  Stream<void> watchHome();

  Future<void> recordClick(String id);
}

/// Website address stored on a banner, or null when it is not http(s).
Uri? bannerWebsiteUri(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || !uri.hasScheme) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (uri.host.isEmpty) return null;
  return uri;
}

/// True when the whole banner should respond to a tap.
bool bannerAcceptsTap(HomeBanner banner) {
  if (banner.linkType == 'listing') {
    return banner.linkValue?.trim().isNotEmpty ?? false;
  }
  if (banner.linkType == 'url') {
    return banner.linkValue?.trim().isNotEmpty ?? false;
  }
  return false;
}

/// Adds the row's update time so a replaced file at the same path is fetched
/// again instead of the image Flutter already cached.
String versionedBannerUrl(String url, String version) {
  final stamp = version.trim();
  if (stamp.isEmpty) return url;
  final uri = Uri.parse(url);
  return uri
      .replace(queryParameters: {...uri.queryParameters, 'v': stamp})
      .toString();
}

class EmptyBannerRepository implements BannerRepository {
  const EmptyBannerRepository();

  @override
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  }) async => const [];

  @override
  Stream<void> watchHome() => const Stream.empty();

  @override
  Future<void> recordClick(String id) async {}
}

class SupabaseBannerRepository implements BannerRepository {
  SupabaseBannerRepository(this._client);

  final SupabaseClient _client;
  final RecentValue<List<HomeBanner>> _home = RecentValue();
  String? _homeKey;

  @override
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  }) {
    final placement = onCategories ? 'categories_top' : 'home_inline';
    if (onCategories) {
      return _fetchHome(
        languageCode: languageCode,
        countryId: countryId,
        placement: placement,
      );
    }
    final key = '${languageCode ?? ''}|${countryId ?? ''}';
    if (_homeKey != key) {
      _home.forget();
      _homeKey = key;
    }
    return _home.remember(
      () => _fetchHome(
        languageCode: languageCode,
        countryId: countryId,
        placement: placement,
      ),
    );
  }

  Future<List<HomeBanner>> _fetchHome({
    String? languageCode,
    String? countryId,
    required String placement,
  }) async {
    final country = _uuidOrNull(countryId);
    final raw = await _client.rpc(
      'get_banners',
      params: {
        'p_placement': placement,
        'p_country_id': country,
        'p_category_id': null,
        'p_language': languageCode,
      },
    );
    if (raw is! List) return const [];
    final banners = <HomeBanner>[];
    for (final row in raw) {
      if (row is! Map) continue;
      final english = row['image_path_en']?.toString() ?? '';
      final arabic = row['image_path_ar']?.toString() ?? '';
      final path = languageCode == 'ar' && arabic.isNotEmpty ? arabic : english;
      if (path.isEmpty || path.contains('..')) continue;
      final interval = row['rotation_interval_seconds'];
      final version = row['updated_at']?.toString() ?? '';
      banners.add(
        HomeBanner(
          id: row['id']?.toString() ?? '',
          imageUrl: versionedBannerUrl(
            _client.storage.from('banner-images').getPublicUrl(path),
            version,
          ),
          linkType: row['link_type']?.toString() ?? 'none',
          linkValue: row['link_value']?.toString(),
          title: row['title']?.toString() ?? '',
          intervalSeconds: interval is int ? interval : 6,
        ),
      );
    }
    return banners
        .where((banner) => banner.id.isNotEmpty && banner.imageUrl.isNotEmpty)
        .take(10)
        .toList();
  }

  static final RegExp _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// A country code is not a banner target id. Omitting it still returns
  /// banners that are not limited to one country.
  static String? _uuidOrNull(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty || !_uuid.hasMatch(text)) return null;
    return text;
  }

  @override
  Stream<void> watchHome() {
    if (ListingRealtime.paused) return const Stream.empty();
    final controller = StreamController<void>();
    var connected = false;
    final channel = _client.channel('home-banners');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'banner_changes',
          callback: (_) {
            if (!controller.isClosed) controller.add(null);
          },
        )
        .subscribe((status, error) {
          if (isListingQuotaError(error)) {
            ListingRealtime.pauseIfQuota(error);
            _client.removeChannel(channel);
            return;
          }
          if (status == RealtimeSubscribeStatus.subscribed) {
            if (connected && !controller.isClosed) controller.add(null);
            connected = true;
            return;
          }
        });
    controller.onCancel = () {
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Future<void> recordClick(String id) async {
    try {
      await _client.rpc(
        'record_banner_event',
        params: {'p_banner_id': id, 'p_event': 'click'},
      );
    } catch (error, stack) {
      debugPrint('Banner click was not recorded: $error\n$stack');
    }
  }
}
