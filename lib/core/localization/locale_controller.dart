import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/push_service.dart';
import 'generated/app_localizations.dart';

/// Holds the user's manually selected locale and persists it.
///
/// A `null` [locale] means "follow the device language".
class LocaleController extends ChangeNotifier {
  LocaleController(this._preferences)
    : _locale = _read(_preferences.getString(_storageKey)) {
    final code = _locale?.languageCode;
    if (code == 'ar' || code == 'en') {
      PushService.preferredLanguage = code;
    }
  }

  static const String _storageKey = 'app.locale';

  static const List<Locale> supportedLocales =
      AppLocalizations.supportedLocales;

  final SharedPreferences _preferences;
  Locale? _locale;

  Locale? get locale => _locale;

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
    await _preferences.setString(_storageKey, locale.languageCode);
    await PushService.rememberLanguage(locale.languageCode);
  }

  /// Picks a supported locale from the device preferences, defaulting to
  /// English when none match.
  static Locale resolve(List<Locale>? deviceLocales) {
    for (final device in deviceLocales ?? const <Locale>[]) {
      for (final supported in supportedLocales) {
        if (supported.languageCode == device.languageCode) return supported;
      }
    }
    return const Locale('en');
  }

  static Locale? _read(String? code) {
    if (code == null) return null;
    for (final supported in supportedLocales) {
      if (supported.languageCode == code) return supported;
    }
    return null;
  }
}
