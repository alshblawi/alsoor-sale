import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_models.dart';

/// Supabase Auth operations. Implementations must not report a session
/// unless Auth actually created one.
abstract class AuthRepository {
  AuthSnapshot get current;

  Stream<AuthSnapshot> get snapshots;

  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
    required String languageCode,
    required bool acceptedLegal,
    required String countryId,
    String accountType = 'personal',
  });

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> sendPasswordReset({required String email});

  Future<void> resendSignupConfirmation({required String email});

  /// Confirms a signup with the 6-digit email code and opens a session.
  Future<void> verifySignupCode({required String email, required String token});

  Future<void> updatePassword({required String password});

  Future<UserProfile?> fetchOwnProfile();

  Future<void> updatePreferredLanguage({required String languageCode});

  /// Writes `profiles.country_id` for the signed-in account.
  Future<void> updateCountry({required String countryId});

  /// Updates display name, bio, and an optional avatar in the `avatars` bucket.
  Future<void> updateOwnProfile({
    required String displayName,
    required String bio,
    Uint8List? avatarBytes,
    String? avatarMimeType,
    bool clearAvatar = false,
  });

  /// Confirms [password], then permanently deletes the signed-in account.
  Future<void> deleteAccount({required String password});
}

/// Used when the app starts without a valid Supabase client configuration.
/// Every mutating call fails. Nothing is treated as a successful sign-in.
class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  static const AuthFailure _failure = AuthFailure(
    AuthFailureKind.notConfigured,
  );

  @override
  AuthSnapshot get current =>
      const AuthSnapshot.signedOut(event: AuthChangeEvent.initialSession);

  @override
  Stream<AuthSnapshot> get snapshots => const Stream.empty();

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
    if (countryId.trim().isEmpty) {
      return Future<RegistrationResult>.error(
        const AuthFailure(AuthFailureKind.unknown),
      );
    }
    return Future<RegistrationResult>.error(_failure);
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      Future<void>.error(_failure);

  @override
  Future<void> signOut() => Future<void>.error(_failure);

  @override
  Future<void> sendPasswordReset({required String email}) =>
      Future<void>.error(_failure);

  @override
  Future<void> resendSignupConfirmation({required String email}) =>
      Future<void>.error(_failure);

  @override
  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) => Future<void>.error(_failure);

  @override
  Future<void> updatePassword({required String password}) =>
      Future<void>.error(_failure);

  @override
  Future<UserProfile?> fetchOwnProfile() =>
      Future<UserProfile?>.error(_failure);

  @override
  Future<void> updatePreferredLanguage({required String languageCode}) =>
      Future<void>.error(_failure);

  @override
  Future<void> updateCountry({required String countryId}) =>
      Future<void>.error(_failure);

  @override
  Future<void> updateOwnProfile({
    required String displayName,
    required String bio,
    Uint8List? avatarBytes,
    String? avatarMimeType,
    bool clearAvatar = false,
  }) => Future<void>.error(_failure);

  @override
  Future<void> deleteAccount({required String password}) =>
      Future<void>.error(_failure);
}
