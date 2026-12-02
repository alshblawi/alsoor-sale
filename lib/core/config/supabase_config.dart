import 'dart:convert';

/// Why a [SupabaseConfig] cannot be used.
enum SupabaseConfigIssue {
  /// No key was provided for the default project (or nothing at all).
  notProvided,
  missingUrl,
  invalidUrl,
  missingKey,

  /// A secret / service_role key was supplied. These bypass Row Level
  /// Security and must never ship inside a client app.
  forbiddenSecretKey,
}

/// Supabase client configuration supplied at build time, either directly:
///
/// ```sh
/// flutter run --dart-define=SUPABASE_ANON_KEY=<anon-or-publishable-key>
/// ```
///
/// or from the gitignored local file (see `config/supabase.example.json`):
///
/// ```sh
/// flutter run --dart-define-from-file=config/supabase.json
/// ```
///
/// iOS release builds read that same file in the Xcode build phase, because
/// a device archive does not receive the defines unless they are passed there.
///
/// `SUPABASE_URL` defaults to the 4SALE PRO project and may be overridden.
/// `SUPABASE_PUBLISHABLE_KEY` is accepted as an alternative key name. Only
/// public client keys are allowed.
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.publishableKey});

  static const String defaultUrl = 'https://dzbdaizfljhzjcsywcmm.supabase.co';

  factory SupabaseConfig.fromEnvironment() {
    const url = String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: defaultUrl,
    );
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    return SupabaseConfig(
      url: url.trim(),
      publishableKey: (anonKey.isNotEmpty ? anonKey : publishableKey).trim(),
    );
  }

  final String url;
  final String publishableKey;

  bool get isValid => issue == null;

  SupabaseConfigIssue? get issue {
    if (publishableKey.isEmpty && (url.isEmpty || url == defaultUrl)) {
      return SupabaseConfigIssue.notProvided;
    }
    if (url.isEmpty) return SupabaseConfigIssue.missingUrl;
    if (!_isValidUrl(url)) return SupabaseConfigIssue.invalidUrl;
    if (publishableKey.isEmpty) return SupabaseConfigIssue.missingKey;
    if (_isSecretKey(publishableKey)) {
      return SupabaseConfigIssue.forbiddenSecretKey;
    }
    return null;
  }

  static const _localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

  /// Requires HTTPS, except for local development hosts.
  static bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return false;
    if (uri.scheme == 'https') return true;
    return uri.scheme == 'http' && _localHosts.contains(uri.host);
  }

  static bool _isSecretKey(String key) {
    if (key.startsWith('sb_secret_')) return true;
    return _jwtRole(key) == 'service_role';
  }

  /// Reads the `role` claim of a legacy JWT key without verifying it.
  static String? _jwtRole(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final claims = jsonDecode(payload);
      final role = claims is Map<String, dynamic> ? claims['role'] : null;
      return role is String ? role : null;
    } on FormatException {
      return null;
    }
  }

  /// Safe to log: never includes the key.
  @override
  String toString() => 'SupabaseConfig(url: $url, issue: ${issue?.name})';
}
