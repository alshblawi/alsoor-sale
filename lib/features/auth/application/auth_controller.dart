import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_models.dart';
import '../domain/signup_verification.dart';

/// Holds the Supabase session and the signed-in user's profile row.
///
/// Sessions are persisted by `supabase_flutter` (`persistSession: true`).
/// This controller follows `onAuthStateChange`, including the initial
/// restored session and `passwordRecovery` from `forsale://auth/callback`.
class AuthController extends ChangeNotifier {
  AuthController(this._repository) : _snapshot = _repository.current {
    _subscription = _repository.snapshots.listen(
      _onSnapshot,
      onError: _onError,
    );
    if (_snapshot.account != null) {
      unawaited(_loadProfile());
    }
  }

  final AuthRepository _repository;
  late final StreamSubscription<AuthSnapshot> _subscription;

  AuthSnapshot _snapshot;
  UserProfile? _profile;
  bool _profileLoading = false;
  bool _companyVerified = false;
  AuthFailure? _lastFailure;
  var _profileLoad = 0;
  var _disposed = false;

  AuthPhase get phase => _snapshot.phase;

  AuthAccount? get account => _snapshot.account;

  UserProfile? get profile => _profile;

  bool get profileLoading => _profileLoading;

  AuthFailure? get lastFailure => _lastFailure;

  bool get isSignedIn =>
      _snapshot.phase == AuthPhase.signedIn && _snapshot.account != null;

  bool get profileMissing => isSignedIn && !_profileLoading && _profile == null;

  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
    required String languageCode,
    required bool acceptedLegal,
    required String countryId,
    String accountType = 'personal',
  }) {
    if (!acceptedLegal) {
      return Future<RegistrationResult>.error(
        const AuthFailure(AuthFailureKind.legalConsentRequired),
      );
    }
    return _repository.register(
      fullName: fullName,
      email: email,
      password: password,
      languageCode: languageCode,
      acceptedLegal: true,
      countryId: countryId,
      accountType: accountType,
    );
  }

  Future<void> signIn({required String email, required String password}) {
    return _repository.signIn(email: email, password: password);
  }

  bool keepOtpSession = false;

  Future<void> signOut() async {
    keepOtpSession = false;
    final preferences = await SharedPreferences.getInstance();
    await SignupVerificationStore.clearOtpSession(preferences);
    await _repository.signOut();
  }

  Future<void> deleteAccount({required String password}) {
    return _repository.deleteAccount(password: password);
  }

  Future<void> sendPasswordReset({required String email}) {
    return _repository.sendPasswordReset(email: email);
  }

  Future<void> resendSignupConfirmation({required String email}) {
    return _repository.resendSignupConfirmation(email: email);
  }

  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) async {
    await _repository.verifySignupCode(email: email, token: token);
    keepOtpSession = true;
    final preferences = await SharedPreferences.getInstance();
    await SignupVerificationStore.keepOtpSession(preferences);
  }

  Future<void> updatePassword({required String password}) async {
    await _repository.updatePassword(password: password);
    if (_snapshot.phase == AuthPhase.recoveringPassword) {
      _snapshot = _snapshot.copyWith(
        phase: AuthPhase.signedIn,
        event: AuthChangeEvent.userUpdated,
      );
      _notify();
    }
  }

  Future<void> refreshProfile() => _loadProfile();

  bool get companyVerified => _companyVerified;

  /// Applies a server verification change without waiting for a manual reload.
  void applyVerification(bool verified) {
    final profile = _profile;
    if (profile == null || profile.isVerified == verified) return;
    _profile = profile.copyWith(isVerified: verified);
    _notify();
  }

  void applyCompanyVerification(bool verified) {
    if (_companyVerified == verified) return;
    _companyVerified = verified;
    _notify();
  }

  /// Writes display name, bio, and an optional new avatar, then reloads the row.
  Future<void> updateOwnProfile({
    required String displayName,
    required String bio,
    Uint8List? avatarBytes,
    String? avatarMimeType,
    bool clearAvatar = false,
  }) async {
    await _repository.updateOwnProfile(
      displayName: displayName,
      bio: bio,
      avatarBytes: avatarBytes,
      avatarMimeType: avatarMimeType,
      clearAvatar: clearAvatar,
    );
    await _loadProfile();
  }

  /// Persists `profiles.country_id` and keeps the loaded profile in sync.
  Future<void> updateCountry({required String countryId}) async {
    await _repository.updateCountry(countryId: countryId);
    final profile = _profile;
    if (profile == null || _disposed) return;
    _profile = profile.copyWith(countryId: countryId);
    _notify();
  }

  /// Persists `profiles.preferred_language` after the in-app language changes.
  /// Failures leave the local locale as the user selected it.
  Future<void> syncPreferredLanguage(String languageCode) async {
    if (!isSignedIn) return;
    if (languageCode != 'ar' && languageCode != 'en') return;
    if (_profile?.preferredLanguage == languageCode) return;
    try {
      await _repository.updatePreferredLanguage(languageCode: languageCode);
      final profile = _profile;
      if (profile != null && !_disposed) {
        // Keep the language on the profile without refreshing the router.
        // A router refresh restarts the current page and looks like a jitter.
        _profile = profile.copyWith(preferredLanguage: languageCode);
      }
    } on AuthFailure {
      // The locale switch already succeeded locally.
    }
  }

  void _onSnapshot(AuthSnapshot next) {
    final previous = _snapshot;
    final keepRecovery =
        previous.phase == AuthPhase.recoveringPassword &&
        next.phase == AuthPhase.signedIn &&
        next.event != AuthChangeEvent.userUpdated &&
        next.event != AuthChangeEvent.signedOut;
    final resolved = keepRecovery
        ? next.copyWith(phase: AuthPhase.recoveringPassword)
        : next;

    final phaseChanged = resolved.phase != previous.phase;
    final accountChanged = resolved.account != previous.account;
    _snapshot = resolved;

    if (resolved.phase != AuthPhase.signedOut) {
      _lastFailure = null;
    }

    if (resolved.account == null) {
      _profileLoad += 1;
      _profile = null;
      _profileLoading = false;
    } else if (phaseChanged || resolved.account?.id != previous.account?.id) {
      unawaited(_loadProfile());
    }

    if (phaseChanged || accountChanged) _notify();
  }

  void _onError(Object error, StackTrace stackTrace) {
    _lastFailure = AuthFailure.from(error);
    _notify();
  }

  Future<void> _loadProfile() async {
    if (_snapshot.account == null) return;
    final token = ++_profileLoad;
    _profileLoading = true;
    _notify();
    try {
      final profile = await _repository.fetchOwnProfile();
      if (token != _profileLoad || _disposed) return;
      _profile = profile;
    } on AuthFailure {
      if (token != _profileLoad || _disposed) return;
      _profile = null;
    } finally {
      if (token == _profileLoad && !_disposed) {
        _profileLoading = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
