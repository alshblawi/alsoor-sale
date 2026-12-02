import 'package:shared_preferences/shared_preferences.dart';

import '../domain/onboarding_gate.dart';

/// Launch decision for the introduction, plus the write that hides it later.
class OnboardingController {
  OnboardingController(this._preferences)
    : shouldShow = OnboardingGate.shouldShow(_preferences);

  final SharedPreferences _preferences;

  /// Captured at launch. Later writes do not change this value.
  final bool shouldShow;

  Future<void> complete() {
    return _preferences.setBool(OnboardingGate.completedKey, true);
  }

  /// Records an install that already used ALSOOR, so a later launch does
  /// not have to re-read the older preference keys.
  Future<void> acknowledgeExistingInstall() async {
    if (shouldShow) return;
    if (_preferences.getBool(OnboardingGate.completedKey) == true) return;
    await complete();
  }
}
