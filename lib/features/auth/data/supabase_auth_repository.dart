import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/notifications/push_service.dart';
import '../../account/domain/legal_documents.dart';
import 'app_attest.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_links.dart';
import '../domain/auth_models.dart';
import 'auth_repository.dart';

/// Avatar object that this user owns and can delete after the profile
/// no longer points at it. Shared or foreign paths are left in place.
String? removableAvatarPath(String? path, String userId) {
  if (userId.isEmpty || path == null) return null;
  if (path.contains('..') || path.contains('\\')) return null;
  final prefix = '$userId/';
  if (!path.startsWith(prefix) || path.length == prefix.length) return null;
  return path;
}

/// Real Supabase Auth client.
///
/// Profile rows are not inserted here. `private.handle_new_auth_user()`
/// (migration `20261101000300_profiles.sql`) creates `profiles`,
/// `user_contact_settings`, `user_privacy_settings`, and `user_presence`
/// from `display_name` / `full_name` and `preferred_language` in
/// `raw_user_meta_data`. App registration also sends the legal-consent
/// versions. The trigger records them with the database clock and refuses
/// the account when consent is missing. The `authenticated` role has no INSERT grant on
/// `profiles`. Profile writes update granted columns only:
/// `preferred_language`, `display_name`, `bio`, and `avatar_path`.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  AuthSnapshot get current {
    final session = _client.auth.currentSession;
    if (session == null) {
      return const AuthSnapshot.signedOut(
        event: AuthChangeEvent.initialSession,
      );
    }
    return AuthSnapshot(
      phase: AuthPhase.signedIn,
      account: AuthAccount.fromUser(session.user),
      event: AuthChangeEvent.initialSession,
    );
  }

  @override
  Stream<AuthSnapshot> get snapshots {
    return _client.auth.onAuthStateChange.map(AuthSnapshot.fromAuthState);
  }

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
    return _guard(() async {
      final trimmedEmail = email.trim();
      final trimmedName = fullName.trim();
      if (accountType == 'company') {
        // Company signup is closed. The stored account is always personal.
      }
      final trimmedCountry = countryId.trim();
      if (_client.auth.currentSession != null) {
        await _client.auth.signOut();
      }
      final response = await _client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {
          'display_name': trimmedName,
          'full_name': trimmedName,
          'preferred_language': _language(languageCode),
          'account_type': 'personal',
          'country_id': trimmedCountry,
          'registration_source': 'alsoor_app',
          'legal_consent': true,
          'legal_terms_version': LegalDocuments.termsVersion,
          'legal_privacy_version': LegalDocuments.privacyVersion,
        },
      );

      final user = response.user;
      if (user == null && response.session == null) {
        throw const AuthFailure(AuthFailureKind.unknown);
      }

      // Confirmations enabled: an existing email comes back as a user with
      // an empty identities list and no error. That is not a new account.
      final identities = user?.identities;
      if (response.session == null &&
          identities != null &&
          identities.isEmpty) {
        throw const AuthFailure(AuthFailureKind.emailAlreadyInUse);
      }

      if (response.session != null &&
          user != null &&
          trimmedCountry.isNotEmpty) {
        await _client
            .from('profiles')
            .update(ProfileUpdate.country(trimmedCountry))
            .eq('id', user.id);
      }

      final confirmationRequired = response.session == null;
      if (response.session != null) {
        await _client.auth.signOut();
      }

      return RegistrationResult(
        email: trimmedEmail,
        confirmationRequired: confirmationRequired,
      );
    });
  }

  @override
  Future<void> signIn({required String email, required String password}) {
    return _guard(() async {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  @override
  Future<void> signOut() {
    return _guard(() async {
      await PushService.unregister();
      await _client.auth.signOut();
    });
  }

  @override
  Future<void> sendPasswordReset({required String email}) {
    return _guard(() async {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AuthLinks.redirectUrl,
      );
    });
  }

  @override
  Future<void> resendSignupConfirmation({required String email}) {
    return _guard(() async {
      await _client.auth.resend(type: OtpType.signup, email: email.trim());
    });
  }

  @override
  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) {
    return _guard(() async {
      final code = token.replaceAll(RegExp(r'\D'), '');
      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        throw const AuthFailure(AuthFailureKind.otpInvalid);
      }
      try {
        await _client.auth.verifyOTP(
          email: email.trim(),
          token: code,
          type: OtpType.signup,
        );
      } on AuthException catch (error) {
        throw signupOtpFailure(error);
      }
      await AppAttest.recordVerifiedSignup(_client);
    });
  }

  @override
  Future<void> updatePassword({required String password}) {
    return _guard(() async {
      await _client.auth.updateUser(UserAttributes(password: password));
    });
  }

  @override
  Future<UserProfile?> fetchOwnProfile() {
    return _guard(() async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const AuthFailure(AuthFailureKind.sessionMissing);
      }
      await _expireDueVerifications();
      final row = await _profileRow(userId);
      if (row == null) return null;
      final profile = UserProfile.fromJson(Map<String, dynamic>.from(row));
      final path = profile.avatarPath;
      if (path == null) return profile;
      return profile.copyWith(
        avatarUrl: _client.storage.from('avatars').getPublicUrl(path),
      );
    });
  }

  static var _expireAvailable = true;

  Future<void> _expireDueVerifications() async {
    if (!_expireAvailable) return;
    try {
      await _client.rpc('expire_due_verifications');
    } on PostgrestException catch (error) {
      final blob = '${error.code} ${error.message}'.toLowerCase();
      if (error.code == 'PGRST202' ||
          blob.contains('could not find the function')) {
        _expireAvailable = false;
        return;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> _profileRow(String userId) async {
    try {
      return await _client
          .from('profiles')
          .select('${ProfileUpdate.selectList}, user_number')
          .eq('id', userId)
          .maybeSingle();
    } on PostgrestException catch (error) {
      final missing =
          error.code == '42703' ||
          error.code == 'PGRST204' ||
          error.message.contains('user_number');
      if (!missing) rethrow;
      return _client
          .from('profiles')
          .select(ProfileUpdate.selectList)
          .eq('id', userId)
          .maybeSingle();
    }
  }

  @override
  Future<void> updateOwnProfile({
    required String displayName,
    required String bio,
    Uint8List? avatarBytes,
    String? avatarMimeType,
    bool clearAvatar = false,
  }) {
    return _guard(() async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const AuthFailure(AuthFailureKind.sessionMissing);
      }
      final trimmedBio = bio.trim();
      String? avatarPath;
      String? previousAvatar;
      if (clearAvatar) {
        final current = await _client
            .from('profiles')
            .select('avatar_path')
            .eq('id', userId)
            .maybeSingle();
        final path = current?['avatar_path'];
        previousAvatar = removableAvatarPath(
          path is String ? path : null,
          userId,
        );
      } else if (avatarBytes != null) {
        final mime = _avatarMime(avatarMimeType);
        final extension = mime == 'image/png'
            ? 'png'
            : mime == 'image/webp'
            ? 'webp'
            : 'jpg';
        avatarPath =
            '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
        await _client.storage
            .from('avatars')
            .uploadBinary(
              avatarPath,
              avatarBytes,
              fileOptions: FileOptions(contentType: mime),
            );
      }
      try {
        final payload = ProfileUpdate.details(
          displayName: displayName,
          bio: trimmedBio.isEmpty ? null : trimmedBio,
          avatarPath: avatarPath,
          clearAvatar: clearAvatar,
        );
        await _client.from('profiles').update(payload).eq('id', userId);
        if (previousAvatar != null) {
          await _client.storage.from('avatars').remove([previousAvatar]);
        }
      } catch (error) {
        if (avatarPath != null) {
          try {
            await _client.storage.from('avatars').remove([avatarPath]);
          } catch (_) {}
        }
        rethrow;
      }
    });
  }

  String _avatarMime(String? mime) {
    final value = mime?.toLowerCase() ?? '';
    if (value == 'image/png' ||
        value == 'image/webp' ||
        value == 'image/jpeg') {
      return value;
    }
    return 'image/jpeg';
  }

  @override
  Future<void> deleteAccount({required String password}) {
    return _guard(() async {
      if (_client.auth.currentUser == null) {
        throw const AuthFailure(AuthFailureKind.sessionMissing);
      }
      // The database function checks the password. Signing in again rotates
      // the session and was failing before the delete ran.
      try {
        await _client.rpc(
          'delete_own_account',
          params: {'p_password': password},
        );
      } catch (error) {
        final text = '$error';
        if (text.contains('owns_company')) {
          throw const AuthFailure(
            AuthFailureKind.unknown,
            message: 'owns_company',
          );
        }
        if (text.contains('account_is_admin')) {
          throw const AuthFailure(
            AuthFailureKind.unknown,
            message: 'account_is_admin',
          );
        }
        if (text.contains('invalid_credentials')) {
          throw const AuthFailure(
            AuthFailureKind.invalidCredentials,
            message: 'invalid_credentials',
          );
        }
        rethrow;
      }
      try {
        await _client.auth.signOut();
      } catch (_) {
        try {
          await _client.auth.signOut(scope: SignOutScope.local);
        } catch (_) {}
      }
    });
  }

  @override
  Future<void> updateCountry({required String countryId}) {
    return _guard(() async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const AuthFailure(AuthFailureKind.sessionMissing);
      }
      await _client
          .from('profiles')
          .update(ProfileUpdate.country(countryId))
          .eq('id', userId);
    });
  }

  @override
  Future<void> updatePreferredLanguage({required String languageCode}) {
    return _guard(() async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const AuthFailure(AuthFailureKind.sessionMissing);
      }
      final payload = ProfileUpdate.preferredLanguage(languageCode);
      await _client.from('profiles').update(payload).eq('id', userId);
    });
  }

  String _language(String languageCode) {
    return languageCode == 'en' ? 'en' : 'ar';
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure.from(error);
    }
  }
}
