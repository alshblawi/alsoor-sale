import 'package:shared_preferences/shared_preferences.dart';

/// Decides whether the first-launch introduction should appear.
///
/// Completion is stored on the device. An update must not show the
/// introduction to someone who already used ALSOOR, so any preference
/// written by an earlier session counts as an existing install.
abstract final class OnboardingGate {
  static const completedKey = 'app.onboarding.completed';

  /// Written only after a person has used the app. A brand-new install
  /// does not have these until after the introduction finishes.
  static const priorUsageKeys = <String>[
    'app.locale',
    'app.theme',
    'browse.country.code',
    'browse.country.id',
    'browse.location.asked',
  ];

  static bool shouldShow(SharedPreferences preferences) {
    if (preferences.getBool(completedKey) == true) return false;
    if (priorUsageKeys.any(preferences.containsKey)) return false;
    if (preferences.getKeys().any(_isPersistedSession)) return false;
    return true;
  }

  /// Supabase stores a restored sign-in under `sb-<project>-auth-token`.
  static bool _isPersistedSession(String key) {
    final normalized = key.toLowerCase();
    return normalized.contains('supabase') ||
        normalized.startsWith('sb-') ||
        normalized.endsWith('-auth-token');
  }
}
