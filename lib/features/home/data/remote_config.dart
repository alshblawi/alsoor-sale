import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Remote content and switches. This is data, not application code.
///
/// A missing row or a failed read uses [RemoteConfig.fallback]: every feature
/// stays available and maintenance stays off. Native behavior still requires
/// an App Store release.
class RemoteConfig {
  const RemoteConfig({
    this.maintenance = false,
    this.maintenanceEn = '',
    this.maintenanceAr = '',
    this.announcementEn = '',
    this.announcementAr = '',
    this.promoTitleEn = '',
    this.promoTitleAr = '',
    this.promoBodyEn = '',
    this.promoBodyAr = '',
    this.hiddenCategorySlugs = const {},
    this.hiddenSections = const {},
    this.disabledFeatures = const {},
    this.iosDisabledFeatures = const {},
    this.androidDisabledFeatures = const {},
  });

  static const fallback = RemoteConfig();

  /// Remote feature that hides the homepage slogan when it is disabled.
  static const homeSloganFeature = 'home_slogan';

  static const sloganPreferenceKey = 'app.home_slogan';

  final bool maintenance;
  final String maintenanceEn;
  final String maintenanceAr;
  final String announcementEn;
  final String announcementAr;
  final String promoTitleEn;
  final String promoTitleAr;
  final String promoBodyEn;
  final String promoBodyAr;
  final Set<String> hiddenCategorySlugs;
  final Set<String> hiddenSections;
  final Set<String> disabledFeatures;
  final Set<String> iosDisabledFeatures;
  final Set<String> androidDisabledFeatures;

  bool categoryVisible(String slug) => !hiddenCategorySlugs.contains(slug);

  /// The homepage slogan stays visible unless an administrator turns it off.
  bool get homeSloganVisible =>
      !disabledFeatures.contains(homeSloganFeature) &&
      !hiddenSections.contains(homeSloganFeature);

  RemoteConfig withHomeSlogan(bool visible) {
    final features = {...disabledFeatures};
    if (visible) {
      features.remove(homeSloganFeature);
    } else {
      features.add(homeSloganFeature);
    }
    return RemoteConfig(
      maintenance: maintenance,
      maintenanceEn: maintenanceEn,
      maintenanceAr: maintenanceAr,
      announcementEn: announcementEn,
      announcementAr: announcementAr,
      promoTitleEn: promoTitleEn,
      promoTitleAr: promoTitleAr,
      promoBodyEn: promoBodyEn,
      promoBodyAr: promoBodyAr,
      hiddenCategorySlugs: hiddenCategorySlugs,
      hiddenSections: hiddenSections,
      disabledFeatures: features,
      iosDisabledFeatures: iosDisabledFeatures,
      androidDisabledFeatures: androidDisabledFeatures,
    );
  }

  /// Features the installed app already knows how to show or hide.
  bool featureEnabled(String feature, TargetPlatform platform) {
    if (disabledFeatures.contains(feature) || hiddenSections.contains(feature)) {
      return false;
    }
    if (platform == TargetPlatform.iOS) {
      return !iosDisabledFeatures.contains(feature);
    }
    if (platform == TargetPlatform.android) {
      return !androidDisabledFeatures.contains(feature);
    }
    return true;
  }

  String maintenanceText(String languageCode) {
    final remote = languageCode == 'ar' ? maintenanceAr : maintenanceEn;
    if (remote.trim().isNotEmpty) return remote.trim();
    return languageCode == 'ar' ? maintenanceAr : maintenanceEn;
  }

  String? announcement(String languageCode) {
    final text = languageCode == 'ar' ? announcementAr : announcementEn;
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? promoTitle(String languageCode) {
    final text = languageCode == 'ar' ? promoTitleAr : promoTitleEn;
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? promoBody(String languageCode) {
    final text = languageCode == 'ar' ? promoBodyAr : promoBodyEn;
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  factory RemoteConfig.fromRow(Map<String, dynamic> row) {
    return RemoteConfig(
      maintenance: row['maintenance'] == true,
      maintenanceEn: _text(row['maintenance_message_en']),
      maintenanceAr: _text(row['maintenance_message_ar']),
      announcementEn: _text(row['announcement_en']),
      announcementAr: _text(row['announcement_ar']),
      promoTitleEn: _text(row['promo_title_en']),
      promoTitleAr: _text(row['promo_title_ar']),
      promoBodyEn: _text(row['promo_body_en']),
      promoBodyAr: _text(row['promo_body_ar']),
      hiddenCategorySlugs: _set(row['hidden_category_slugs']),
      hiddenSections: _set(row['hidden_sections']),
      disabledFeatures: _set(row['disabled_features']),
      iosDisabledFeatures: _set(row['ios_disabled_features']),
      androidDisabledFeatures: _set(row['android_disabled_features']),
    );
  }
}

abstract interface class RemoteConfigRepository {
  Future<RemoteConfig?> fetch();

  Future<void> save(RemoteConfig config);
}

class UnavailableRemoteConfigRepository implements RemoteConfigRepository {
  const UnavailableRemoteConfigRepository();

  @override
  Future<RemoteConfig?> fetch() async => null;

  @override
  Future<void> save(RemoteConfig config) async {}
}

class SupabaseRemoteConfigRepository implements RemoteConfigRepository {
  const SupabaseRemoteConfigRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<RemoteConfig?> fetch() async {
    final row = await _client
        .from('app_remote_config')
        .select()
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return RemoteConfig.fromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> save(RemoteConfig config) async {
    await _client.rpc(
      'admin_set_remote_config',
      params: {
        'p_maintenance': config.maintenance,
        'p_maintenance_en': config.maintenanceEn,
        'p_maintenance_ar': config.maintenanceAr,
        'p_announcement_en': config.announcementEn,
        'p_announcement_ar': config.announcementAr,
        'p_promo_title_en': config.promoTitleEn,
        'p_promo_title_ar': config.promoTitleAr,
        'p_promo_body_en': config.promoBodyEn,
        'p_promo_body_ar': config.promoBodyAr,
        'p_hidden_category_slugs': config.hiddenCategorySlugs.toList(),
        'p_hidden_sections': config.hiddenSections.toList(),
        'p_disabled_features': config.disabledFeatures.toList(),
        'p_ios_disabled_features': config.iosDisabledFeatures.toList(),
        'p_android_disabled_features': config.androidDisabledFeatures.toList(),
      },
    );
  }
}

/// Last remote document this process has applied. A failed refresh returns
/// the app to [RemoteConfig.fallback] so an outage does not leave maintenance
/// on or hide categories by accident.
class RemoteConfigController extends ChangeNotifier {
  RemoteConfigController({RemoteConfigRepository? repository})
    : _repository = repository;

  final RemoteConfigRepository? _repository;
  RemoteConfig config = RemoteConfig.fallback;
  RemoteConfig? _lastGood;
  var _applySerial = 0;

  /// Changes only the homepage slogan and leaves every other switch as it
  /// was on the server.
  Future<void> setHomeSlogan(bool visible) async {
    final repository = _repository;
    if (repository == null) throw StateError('remote-config-unavailable');
    final serial = ++_applySerial;
    final fetched = await repository.fetch();
    final base = fetched ?? _lastGood;
    if (base == null) throw StateError('remote-config-unavailable');
    final next = base.withHomeSlogan(visible);
    await repository.save(next);
    if (serial != _applySerial) return;
    config = next;
    _lastGood = next;
    await _rememberSlogan(visible);
    notifyListeners();
  }

  Future<void> save(RemoteConfig next) async {
    final repository = _repository;
    if (repository == null) return;
    await repository.save(next);
    config = next;
    _lastGood = next;
    await _rememberSlogan(next.homeSloganVisible);
    notifyListeners();
  }

  Future<void> refresh() async {
    final repository = _repository;
    final serial = ++_applySerial;
    if (repository == null) {
      config = await _withRememberedSlogan(RemoteConfig.fallback);
      if (serial != _applySerial) return;
      notifyListeners();
      return;
    }
    RemoteConfig next;
    try {
      final fetched = await repository.fetch();
      if (fetched == null) {
        next = _lastGood ?? await _withRememberedSlogan(RemoteConfig.fallback);
      } else {
        next = fetched;
        _lastGood = fetched;
        await _rememberSlogan(fetched.homeSloganVisible);
      }
    } catch (_) {
      next = _lastGood ?? await _withRememberedSlogan(RemoteConfig.fallback);
    }
    if (serial != _applySerial) return;
    config = next;
    notifyListeners();
  }
}

Future<void> _rememberSlogan(bool visible) async {
  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(RemoteConfig.sloganPreferenceKey, visible);
  } catch (_) {}
}

Future<RemoteConfig> _withRememberedSlogan(RemoteConfig config) async {
  try {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getBool(RemoteConfig.sloganPreferenceKey);
    if (saved == null) return config;
    return config.withHomeSlogan(saved);
  } catch (_) {
    return config;
  }
}

String _text(Object? value) => value is String ? value : '';

Set<String> _set(Object? value) {
  if (value is! List) return const {};
  return {
    for (final item in value)
      if (item is String && item.trim().isNotEmpty) item.trim(),
  };
}
