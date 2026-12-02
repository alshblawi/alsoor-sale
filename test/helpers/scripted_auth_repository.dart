import 'dart:async';
import 'dart:typed_data';

import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_failure.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Test double that never completes a sign-in, registration, or password
/// reset. It can only replay auth events the real client would emit, such
/// as a session restored from storage.
class ScriptedAuthRepository implements AuthRepository {
  ScriptedAuthRepository({AuthSnapshot? current})
    : _current =
          current ??
          const AuthSnapshot.signedOut(event: AuthChangeEvent.initialSession);

  AuthSnapshot _current;
  final _updates = StreamController<AuthSnapshot>.broadcast();
  var signOutCount = 0;
  ({String displayName, String bio, bool avatar, bool clearAvatar})?
  lastProfileUpdate;
  final deletedPasswords = <String>[];
  Object? deleteAccountFailure;

  void emit(AuthSnapshot snapshot) {
    _current = snapshot;
    _updates.add(snapshot);
  }

  @override
  AuthSnapshot get current => _current;

  @override
  Stream<AuthSnapshot> get snapshots => _updates.stream;

  @override
  Future<UserProfile?> fetchOwnProfile() async => null;

  @override
  Future<void> signOut() async {
    signOutCount += 1;
    emit(const AuthSnapshot.signedOut(event: AuthChangeEvent.signedOut));
  }

  String? savedCountryId;

  @override
  Future<void> updateCountry({required String countryId}) async {
    savedCountryId = countryId;
  }

  @override
  Future<void> updatePreferredLanguage({required String languageCode}) async {}

  @override
  Future<void> updateOwnProfile({
    required String displayName,
    required String bio,
    Uint8List? avatarBytes,
    String? avatarMimeType,
    bool clearAvatar = false,
  }) async {
    lastProfileUpdate = (
      displayName: displayName,
      bio: bio,
      avatar: avatarBytes != null,
      clearAvatar: clearAvatar,
    );
  }

  String? registeredCountryId;

  @override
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
    registeredCountryId = countryId;
    return _refuse();
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _refuse();

  @override
  Future<void> sendPasswordReset({required String email}) => _refuse();

  @override
  Future<void> resendSignupConfirmation({required String email}) => _refuse();

  @override
  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) => _refuse();

  @override
  Future<void> updatePassword({required String password}) => _refuse();

  @override
  Future<void> deleteAccount({required String password}) async {
    final failure = deleteAccountFailure;
    if (failure != null) throw failure;
    deletedPasswords.add(password);
    await signOut();
  }

  Future<T> _refuse<T>() {
    return Future<T>.error(StateError('Authentication is not simulated.'));
  }

  void dispose() {
    unawaited(_updates.close());
  }
}

/// A session already present when the controller is created.
///
/// This is the persistent-session case. [signIn] still refuses.
class RestoredSessionRepository extends ScriptedAuthRepository {
  RestoredSessionRepository({
    required this.profile,
    this.email = 'ada@example.com',
    this.emailConfirmed = true,
  }) : super(
         current: AuthSnapshot(
           phase: AuthPhase.signedIn,
           account: AuthAccount(
             id: profile.id,
             email: email,
             emailConfirmed: emailConfirmed,
             displayName: profile.displayName,
           ),
           event: AuthChangeEvent.initialSession,
         ),
       );

  final UserProfile profile;
  final String email;
  final bool emailConfirmed;
  late UserProfile currentProfile = profile;

  @override
  Future<UserProfile?> fetchOwnProfile() async => currentProfile;

  @override
  Future<void> updateOwnProfile({
    required String displayName,
    required String bio,
    Uint8List? avatarBytes,
    String? avatarMimeType,
    bool clearAvatar = false,
  }) async {
    await super.updateOwnProfile(
      displayName: displayName,
      bio: bio,
      avatarBytes: avatarBytes,
      avatarMimeType: avatarMimeType,
      clearAvatar: clearAvatar,
    );
    if (clearAvatar) {
      currentProfile = currentProfile.copyWith(clearAvatar: true);
    }
  }
}
