/// Password recovery still returns through the app deep link.
/// New signups use a 6-digit email code. [confirmationUrl] remains for a
/// confirmation link that was already sent.
enum AuthLinkKind { ignored, verification, recovery, failed }

abstract final class AuthLinks {
  static const String scheme = 'forsale';
  static const String host = 'auth';
  static const String callbackPath = '/callback';
  static const String redirectUrl = '$scheme://$host$callbackPath';
  static const String confirmationUrl = 'https://alsoor.shop/auth/confirm';

  static const Set<String> _payloadKeys = {
    'access_token',
    'code',
    'error',
    'error_code',
    'error_description',
    'token_hash',
  };

  /// Query and fragment parameters, with the query winning on duplicate keys.
  static Map<String, String> parameters(Uri uri) {
    return {...Uri.splitQueryString(uri.fragment), ...uri.queryParameters};
  }

  static String normalizePath(String path) {
    if (path.length > 1 && path.endsWith('/')) {
      return path.substring(0, path.length - 1);
    }
    return path.isEmpty ? '/' : path;
  }

  /// True when [uri] is `forsale://auth/callback`, ignoring auth payload.
  static bool matches(Uri uri) {
    return uri.scheme.toLowerCase() == scheme &&
        uri.host.toLowerCase() == host &&
        normalizePath(uri.path) == callbackPath;
  }

  static bool hasAuthPayload(Uri uri) {
    final params = parameters(uri);
    return _payloadKeys.any(params.containsKey);
  }

  /// Predicate for `FlutterAuthClientOptions.detectSessionInUriPredicate`.
  ///
  /// Only this callback, and only when it actually carries an auth result,
  /// is exchanged for a session.
  static bool isAuthCallback(Uri uri) => matches(uri) && hasAuthPayload(uri);

  /// Signup confirmation, password recovery, or a link Supabase rejected.
  static AuthLinkKind kind(Uri uri) {
    if (!isAuthCallback(uri)) return AuthLinkKind.ignored;
    if (parameters(uri).containsKey('error') ||
        parameters(uri).containsKey('error_code') ||
        parameters(uri).containsKey('error_description')) {
      return AuthLinkKind.failed;
    }
    final type = parameters(uri)['type']?.toLowerCase();
    if (type == 'recovery') return AuthLinkKind.recovery;
    return AuthLinkKind.verification;
  }

  /// In-app location that preserves the parameters from an incoming link.
  static String callbackLocation(Uri uri) {
    return Uri(
      path: '/auth/callback',
      queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
      fragment: uri.fragment.isEmpty ? null : uri.fragment,
    ).toString();
  }
}
