import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/domain/auth_failure.dart';
import 'package:foursale_pro/features/auth/domain/auth_input.dart';
import 'package:foursale_pro/features/auth/domain/auth_links.dart';
import 'package:foursale_pro/features/auth/data/supabase_auth_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/routing/auth_redirect.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/scripted_auth_repository.dart';

void main() {
  group('AuthLinks', () {
    test('accepts only the forsale auth callback when it carries a result', () {
      expect(
        AuthLinks.isAuthCallback(Uri.parse('forsale://auth/callback?code=abc')),
        isTrue,
      );
      expect(
        AuthLinks.isAuthCallback(Uri.parse('forsale://auth/callback/')),
        isFalse,
      );
      expect(
        AuthLinks.isAuthCallback(
          Uri.parse('https://example.com/callback?code=abc'),
        ),
        isFalse,
      );
      expect(
        AuthLinks.isAuthCallback(
          Uri.parse('forsale://other/callback?code=abc'),
        ),
        isFalse,
      );
      expect(AuthLinks.redirectUrl, 'forsale://auth/callback');
      expect(AuthLinks.confirmationUrl, 'https://alsoor.shop/auth/confirm');
    });
  });

  group('AuthInput', () {
    test('matches the profile name limit and the auth password policy', () {
      expect(AuthInput.fullName('  '), AuthInputIssue.nameRequired);
      expect(AuthInput.fullName('نورة'), isNull);
      expect(AuthInput.fullName('a' * 81), AuthInputIssue.nameTooLong);
      expect(AuthInput.email('not-an-email'), AuthInputIssue.emailInvalid);
      expect(AuthInput.email('ada@example.com'), isNull);
      expect(AuthInput.newPassword('1234'), AuthInputIssue.passwordTooShort);
      expect(AuthInput.newPassword('123456'), isNull);
      expect(AuthInput.newPassword('abcdef'), isNull);
      expect(AuthInput.newPassword('abc123'), isNull);
      expect(AuthInput.newPassword('12345678'), isNull);
      expect(AuthInput.newPassword('1234567a'), isNull);
      expect(
        AuthInput.confirmPassword('Supabase1ok', 'other'),
        AuthInputIssue.passwordMismatch,
      );
      expect(AuthInput.signInPassword('x'), isNull);
    });
  });

  group('profiles contract', () {
    test('language updates stay inside the granted columns', () {
      final payload = ProfileUpdate.preferredLanguage('en');
      expect(payload, {'preferred_language': 'en'});
      expect(
        payload.keys.toSet().intersection(ProfileUpdate.protectedColumns),
        isEmpty,
      );
      expect(ProfileUpdate.writableColumns.containsAll(payload.keys), isTrue);
      expect(() => ProfileUpdate.preferredLanguage('fr'), throwsArgumentError);
    });

    test('profile edits stay inside the granted columns', () {
      final payload = ProfileUpdate.details(
        displayName: 'Ada Lovelace',
        bio: null,
        avatarPath: 'user-1/avatar.jpg',
      );
      expect(payload.keys, containsAll(['display_name', 'bio', 'avatar_path']));
      expect(payload.containsKey('is_verified'), isFalse);
      expect(payload.containsKey('rating_avg'), isFalse);
      expect(payload.containsKey('follower_count'), isFalse);
      expect(
        payload.keys.toSet().intersection(ProfileUpdate.protectedColumns),
        isEmpty,
      );

      final rated = UserProfile.fromJson({
        'id': 'user-1',
        'display_name': 'Ada',
        'bio': 'Hello',
        'avatar_path': 'user-1/avatar.jpg',
        'follower_count': 4,
        'rating_avg': '4.50',
        'rating_count': 2,
        'is_verified': true,
      });
      expect(rated.bio, 'Hello');
      expect(rated.followerCount, 4);
      expect(rated.ratingAverage, 4.5);
      expect(rated.ratingCount, 2);
      expect(rated.avatarPath, 'user-1/avatar.jpg');

      final cleared = ProfileUpdate.details(
        displayName: 'Ada Lovelace',
        bio: 'Hello',
        clearAvatar: true,
      );
      expect(cleared['avatar_path'], isNull);
      expect(cleared['display_name'], 'Ada Lovelace');
      expect(cleared['bio'], 'Hello');
      expect(cleared.containsKey('is_verified'), isFalse);
      expect(cleared.containsKey('follower_count'), isFalse);
      expect(
        cleared.keys.toSet().intersection(ProfileUpdate.protectedColumns),
        isEmpty,
      );
      expect(rated.copyWith(clearAvatar: true).avatarPath, isNull);
      expect(
        removableAvatarPath('user-1/photo.jpg', 'user-1'),
        'user-1/photo.jpg',
      );
      expect(removableAvatarPath('other/photo.jpg', 'user-1'), isNull);
      expect(
        removableAvatarPath('user-1/../other/photo.jpg', 'user-1'),
        isNull,
      );
      expect(removableAvatarPath('user-1/', 'user-1'), isNull);
      expect(removableAvatarPath(null, 'user-1'), isNull);
    });

    test('parses a profile row and applies the suspension window', () {
      final profile = UserProfile.fromJson({
        'id': 'user-1',
        'display_name': '  Ada  ',
        'username': 'ada',
        'preferred_language': 'en',
        'status': 'suspended',
        'suspended_until': '2020-01-01T00:00:00Z',
        'is_verified': true,
      });

      expect(profile.displayName, 'Ada');
      expect(profile.preferredLanguage, 'en');
      expect(profile.bio, '');
      expect(profile.followerCount, 0);
      expect(profile.ratingCount, 0);
      expect(profile.isRestrictedAt(DateTime.utc(2026)), isFalse);
      expect(profile.isRestrictedAt(DateTime.utc(2019)), isTrue);

      final banned = UserProfile(
        id: profile.id,
        displayName: profile.displayName,
        username: profile.username,
        preferredLanguage: 'ar',
        status: 'banned',
        suspendedUntil: null,
      );
      expect(banned.isRestrictedAt(DateTime.utc(2026)), isTrue);
    });
  });

  group('AuthFailure', () {
    test('maps Supabase auth errors without treating them as success', () {
      expect(
        AuthFailure.from(
          const AuthException(
            'Invalid login credentials',
            code: 'invalid_credentials',
          ),
        ).kind,
        AuthFailureKind.invalidCredentials,
      );
      expect(
        AuthFailure.from(
          AuthWeakPasswordException(
            message: 'weak',
            statusCode: '422',
            reasons: const ['length'],
          ),
        ).kind,
        AuthFailureKind.weakPassword,
      );
      expect(
        AuthFailure.from(
          const AuthException(
            'Code verifier could not be found in local storage.',
          ),
        ).kind,
        AuthFailureKind.sameDeviceRequired,
      );
      expect(
        AuthFailure.fromCallbackUri(
          Uri.parse('forsale://auth/callback?error_code=otp_expired'),
        )?.kind,
        AuthFailureKind.linkExpired,
      );
      expect(
        signupOtpFailure(
          const AuthException(
            'Token has expired or is invalid',
            code: 'otp_expired',
          ),
        ).kind,
        AuthFailureKind.otpExpired,
      );
      expect(
        signupOtpFailure(
          const AuthException('Token has expired', code: 'otp_expired'),
        ).kind,
        AuthFailureKind.otpExpired,
      );
      expect(
        signupOtpFailure(
          const AuthException(
            'Token has already been used',
            code: 'otp_expired',
          ),
        ).kind,
        AuthFailureKind.otpUsed,
      );
      expect(
        signupOtpFailure(
          const AuthException('Connection timed out'),
        ).kind,
        AuthFailureKind.network,
      );
      expect(
        AuthFailure.fromCallbackUri(Uri.parse('forsale://auth/callback')),
        isNull,
      );
    });
  });

  group('resolveAuthRedirect', () {
    test('leaves browsing routes open and normalizes the auth callback', () {
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedOut,
          uri: Uri.parse('/home'),
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedOut,
          uri: Uri.parse('/categories/vehicles'),
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedOut,
          uri: Uri.parse('/add-ad'),
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedOut,
          uri: Uri.parse('forsale://auth/callback?code=abc'),
        ),
        '/auth/callback?code=abc',
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.recoveringPassword,
          uri: Uri.parse('/home'),
        ),
        AppRoutes.resetPassword,
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedIn,
          uri: Uri.parse('/auth/verify-email?email=ada@example.com'),
        ),
        AppRoutes.home,
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedIn,
          uri: Uri.parse('/auth/callback?code=abc'),
        ),
        isNull,
      );
      expect(
        destinationForAuthLink(Uri.parse('forsale://auth/callback?code=abc')),
        AppRoutes.emailVerified,
      );
      expect(
        destinationForAuthLink(
          Uri.parse('forsale://auth/callback?code=abc&type=recovery'),
        ),
        AppRoutes.resetPassword,
      );
      expect(
        destinationForAuthLink(
          Uri.parse('forsale://auth/callback?error_code=otp_expired'),
        ),
        '/auth/callback?error_code=otp_expired',
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedOut,
          uri: Uri.parse('/auth/reset-password'),
        ),
        AppRoutes.signIn,
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedIn,
          uri: Uri.parse('/auth/sign-in?next=/listing/ad-1'),
        ),
        '/listing/ad-1',
      );
      expect(
        resolveAuthRedirect(
          phase: AuthPhase.signedIn,
          uri: Uri.parse('/auth/sign-in?next=https://example.com'),
        ),
        AppRoutes.home,
      );
    });
  });

  test('password recovery survives a token refresh', () async {
    final repository = ScriptedAuthRepository();
    final controller = AuthController(repository);
    addTearDown(controller.dispose);
    addTearDown(repository.dispose);

    const account = AuthAccount(
      id: 'user-1',
      email: 'ada@example.com',
      emailConfirmed: true,
      displayName: 'Ada',
    );
    repository.emit(
      const AuthSnapshot(
        phase: AuthPhase.recoveringPassword,
        account: account,
        event: AuthChangeEvent.passwordRecovery,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.phase, AuthPhase.recoveringPassword);

    repository.emit(
      const AuthSnapshot(
        phase: AuthPhase.signedIn,
        account: account,
        event: AuthChangeEvent.tokenRefreshed,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.phase, AuthPhase.recoveringPassword);

    repository.emit(
      const AuthSnapshot.signedOut(event: AuthChangeEvent.signedOut),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.phase, AuthPhase.signedOut);
    expect(controller.account, isNull);
  });
}
