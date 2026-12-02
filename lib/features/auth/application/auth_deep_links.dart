import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../routing/app_routes.dart';
import '../../ads/domain/listing_share.dart';
import '../../../routing/auth_redirect.dart';
import '../domain/auth_links.dart';
import '../domain/auth_models.dart';
import '../domain/signup_verification.dart';
import 'auth_controller.dart';

/// Opens the success or reset screen when an email link reaches the app.
///
/// Supabase exchanges `forsale://auth/callback` for a session. A signup
/// confirmation is signed out so registration does not enter the app.
/// Password recovery keeps that session and opens the reset screen.
class AuthDeepLinks {
  AuthDeepLinks({required this.auth, required this.go});

  final AuthController auth;
  final void Function(String location) go;

  StreamSubscription<Uri>? _subscription;
  var _closed = false;

  Future<void> start() async {
    try {
      final links = AppLinks();
      final initial = await links.getInitialLink();
      if (initial != null) await handle(initial);
      _subscription = links.uriLinkStream.listen((uri) {
        unawaited(handle(uri));
      });
    } catch (error) {
      debugPrint('Auth deep links unavailable: $error');
    }
  }

  Future<void> handle(Uri uri) async {
    if (_closed) return;
    final listing = listingLocationFromShareUri(uri);
    if (listing != null) {
      go(listing);
      return;
    }
    if (AuthLinks.kind(uri) == AuthLinkKind.ignored) return;
    if (AuthLinks.kind(uri) == AuthLinkKind.recovery) {
      go(AppRoutes.resetPassword);
      return;
    }
    if (AuthLinks.kind(uri) == AuthLinkKind.failed) {
      final location = destinationForAuthLink(uri);
      if (location != null) go(location);
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    final kept =
        auth.keepOtpSession || SignupVerificationStore.hasOtpSession(preferences);
    await _waitForExchange();
    if (_closed) return;
    if (auth.phase == AuthPhase.recoveringPassword) {
      go(AppRoutes.resetPassword);
      return;
    }
    if (kept && auth.isSignedIn) return;
    if (auth.isSignedIn) {
      await auth.signOut();
    }
    final cleared = await SharedPreferences.getInstance();
    await SignupVerificationStore.clear(cleared);
    if (!_closed) go(AppRoutes.emailVerified);
  }

  Future<void> _waitForExchange() async {
    if (auth.isSignedIn || auth.phase == AuthPhase.recoveringPassword) return;
    final completer = Completer<void>();
    void listener() {
      if (auth.isSignedIn ||
          auth.phase == AuthPhase.recoveringPassword ||
          auth.lastFailure != null) {
        auth.removeListener(listener);
        if (!completer.isCompleted) completer.complete();
      }
    }

    auth.addListener(listener);
    try {
      await completer.future.timeout(const Duration(seconds: 4));
    } on TimeoutException {
      auth.removeListener(listener);
    }
  }

  void dispose() {
    _closed = true;
    unawaited(_subscription?.cancel());
  }
}
