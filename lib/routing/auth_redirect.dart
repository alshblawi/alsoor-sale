import '../features/auth/domain/auth_links.dart';
import '../features/auth/domain/auth_models.dart';
import 'app_routes.dart';

/// Where [uri] should go given the current auth [phase].
///
/// Guests stay on browse routes. Password recovery always lands on the
/// reset screen. Email links on `forsale://auth/callback` are normalized
/// onto [AppRoutes.authCallback] without dropping their parameters.
String? resolveAuthRedirect({required AuthPhase phase, required Uri uri}) {
  final path = uri.path.isEmpty ? '/' : uri.path;

  if (phase == AuthPhase.recoveringPassword) {
    return path == AppRoutes.resetPassword ? null : AppRoutes.resetPassword;
  }

  if (path == AppRoutes.resetPassword) {
    return phase == AuthPhase.signedIn ? AppRoutes.home : AppRoutes.signIn;
  }

  if (_isExternalCallback(uri) && path != AppRoutes.authCallback) {
    return AuthLinks.callbackLocation(uri);
  }

  if (phase == AuthPhase.signedIn && path == AppRoutes.verifyEmail) {
    return AppRoutes.home;
  }

  if (phase == AuthPhase.signedIn &&
      (path == AppRoutes.signIn ||
          path == AppRoutes.register ||
          path == AppRoutes.forgotPassword)) {
    if (path == AppRoutes.signIn) {
      return AppRoutes.authReturnPath(uri) ?? AppRoutes.home;
    }
    return AppRoutes.home;
  }

  if (path == AppRoutes.companySetup && phase != AuthPhase.signedIn) {
    return AppRoutes.signIn;
  }

  return null;
}

/// Screen for an email deep link. Verification does not keep the session.
String? destinationForAuthLink(Uri uri) {
  switch (AuthLinks.kind(uri)) {
    case AuthLinkKind.ignored:
      return null;
    case AuthLinkKind.failed:
      return AuthLinks.callbackLocation(uri);
    case AuthLinkKind.recovery:
      return AppRoutes.resetPassword;
    case AuthLinkKind.verification:
      return AppRoutes.emailVerified;
  }
}

bool _isExternalCallback(Uri uri) {
  if (AuthLinks.matches(uri)) return true;
  final path = AuthLinks.normalizePath(uri.path);
  if (path != AuthLinks.callbackPath) return false;
  return uri.host.isEmpty || uri.host.toLowerCase() == AuthLinks.host;
}
