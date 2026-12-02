import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The appearance choice stored on device.
enum AppThemeSetting { light, dark, system }

/// Remembers Light, Dark, or System across launches.
class ThemeController extends ChangeNotifier {
  ThemeController(this._preferences)
    : _setting = _read(_preferences.getString(_storageKey)) {
    final stored = _preferences.getString(_storageKey);
    if (stored != _setting.name) {
      _preferences.setString(_storageKey, _setting.name);
    }
  }

  static const String _storageKey = 'app.theme';

  final SharedPreferences _preferences;
  AppThemeSetting _setting;

  AppThemeSetting get setting => _setting;

  ThemeMode get themeMode => switch (_setting) {
    AppThemeSetting.light => ThemeMode.light,
    AppThemeSetting.dark => ThemeMode.dark,
    AppThemeSetting.system => ThemeMode.system,
  };

  Future<void> setSetting(AppThemeSetting setting) async {
    if (_setting == setting) return;
    _setting = setting;
    notifyListeners();
    await _preferences.setString(_storageKey, setting.name);
  }

  /// System stays selected. A device appearance change only redraws the app.
  void didChangePlatformBrightness() {
    if (_setting == AppThemeSetting.system) notifyListeners();
  }

  static AppThemeSetting _read(String? value) {
    if (value == AppThemeSetting.dark.name) return AppThemeSetting.dark;
    if (value == AppThemeSetting.system.name) return AppThemeSetting.system;
    return AppThemeSetting.light;
  }
}
