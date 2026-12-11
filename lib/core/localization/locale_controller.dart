import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/push_service.dart';
import 'generated/app_localizations.dart';

/// Holds the user's selected locale and persists it.
///
/// Fresh installs (no saved preference) use Arabic. A stored preference under
/// [storageKey] or a known legacy key is always authoritative and is never
/// overwritten by the device language.
class LocaleController extends ChangeNotifier {
  LocaleController(this._preferences) : _locale = _readSaved(_preferences) {
    // Missing preference → Arabic product default (not the device language).
    _locale ??= defaultLocale;
    final code = _locale!.languageCode;
    if (code == 'ar' || code == 'en') {
      PushService.preferredLanguage = code;
    }
    // Promote a legacy key into the canonical key without changing language.
    final canonical = _preferences.getString(storageKey)?.trim().toLowerCase();
    if (canonical != code) {
      final fromLegacy = legacyStorageKeys.any((key) {
        final value = _preferences.getString(key)?.trim().toLowerCase();
        return value == code;
      });
      if (fromLegacy && (canonical == null || canonical.isEmpty)) {
        _preferences.setString(storageKey, code);
      }
    }
  }

  static const String storageKey = 'app.locale';

  /// Older builds may have written one of these. Reading them preserves the
  /// user's choice; new writes always go to [storageKey].
  static const List<String> legacyStorageKeys = <String>[
    'locale',
    'app.language',
    'language',
  ];

  static const Locale defaultLocale = Locale('ar');

  static const List<Locale> supportedLocales =
      AppLocalizations.supportedLocales;

  final SharedPreferences _preferences;
  Locale? _locale;

  Locale? get locale => _locale;

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
    await _preferences.setString(storageKey, locale.languageCode);
    await PushService.rememberLanguage(locale.languageCode);
  }

  /// Used when MaterialApp has no explicit locale. Always Arabic — never the
  /// device language — so a fresh install stays RTL Arabic on English phones.
  static Locale resolve(List<Locale>? deviceLocales) {
    return defaultLocale;
  }

  static Locale? _readSaved(SharedPreferences preferences) {
    for (final key in <String>[storageKey, ...legacyStorageKeys]) {
      final locale = _read(preferences.getString(key));
      if (locale != null) return locale;
    }
    return null;
  }

  static Locale? _read(String? code) {
    if (code == null) return null;
    final normalized = code.trim().toLowerCase();
    for (final supported in supportedLocales) {
      if (supported.languageCode == normalized) return supported;
    }
    return null;
  }
}
