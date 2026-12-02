import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_failure.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/profile/data/verification_repository.dart';
import 'package:foursale_pro/features/profile/presentation/verification_request_screen.dart';
import 'package:foursale_pro/shared/widgets/blue_verified_badge.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  test('only jpeg png and webp photos within 8 MB are accepted', () {
    expect(
      verificationImageMime(
        Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(9, 0)]),
      ),
      'image/jpeg',
    );
    expect(
      verificationImageMime(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, ...List.filled(8, 0)]),
      ),
      'image/png',
    );
    final webp = Uint8List(12);
    webp.setRange(0, 4, [0x52, 0x49, 0x46, 0x46]);
    webp.setRange(8, 12, [0x57, 0x45, 0x42, 0x50]);
    expect(verificationImageMime(webp), 'image/webp');
    expect(
      verificationImageMime(
        Uint8List.fromList([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]),
      ),
      isNull,
    );
    expect(verificationImageMime(Uint8List(verificationMaxBytes + 1)), isNull);
  });

  testWidgets('consent button stays on screen on short and tall iPhones', (
    tester,
  ) async {
    for (final size in const [Size(375, 667), Size(390, 844), Size(430, 932)]) {
      final repository = _MemoryVerification();
      final auth = RestoredSessionRepository(
        profile: _profile(),
        emailConfirmed: false,
      );
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        authRepository: auth,
        verificationRepository: repository,
        preferences: const {'app.locale': 'en', 'app.theme': 'light'},
        initialLocation: AppRoutes.verificationRequest,
        size: size,
      );
      final button = find.byKey(const Key('verification-continue'));
      expect(tester.getTopLeft(button).dy, greaterThan(0));
      expect(tester.getBottomLeft(button).dy, lessThan(size.height));
      expect(
        tester.getTopLeft(button).dy,
        greaterThan(tester.getTopLeft(find.textContaining('1. ')).dy),
      );
    }
  });

  testWidgets('consent stays off and blocks an unconfirmed email', (
    tester,
  ) async {
    final repository = _MemoryVerification();
    final auth = RestoredSessionRepository(
      profile: _profile(),
      emailConfirmed: false,
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      verificationRepository: repository,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: AppRoutes.verificationRequest,
    );
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('verification-continue')),
    );
    expect(button.onPressed, isNull);
    expect(
      tester.getTopLeft(find.byKey(const Key('verification-continue'))).dy,
      greaterThan(tester.getTopLeft(find.textContaining('1. ')).dy),
    );
    expect(
      find.textContaining('A mobile phone number is not required'),
      findsNothing,
    );
    expect(find.textContaining('1. '), findsOneWidget);
    expect(find.textContaining('10. '), findsOneWidget);
    expect(find.textContaining('11. '), findsNothing);
    final withheld = tester.widget<Switch>(
      find.byKey(const Key('verification-consent')),
    );
    expect(withheld.value, isFalse);
    expect(find.textContaining('30 days'), findsOneWidget);
    expect(find.textContaining('separate retention period'), findsOneWidget);
    await tester.tap(find.byKey(const Key('verification-consent')));
    await tester.pump();
    final agreed = tester.widget<Switch>(
      find.byKey(const Key('verification-consent')),
    );
    expect(agreed.value, isTrue);
    await tester.tap(find.byKey(const Key('verification-continue')));
    await tester.pump();
    expect(repository.starts, 0);
    expect(find.textContaining('Confirm your email'), findsOneWidget);
  });

  testWidgets(
    'agreement opens the upload step and a pending request blocks another',
    (tester) async {
      final repository = _MemoryVerification();
      final auth = RestoredSessionRepository(profile: _profile());
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        authRepository: auth,
        verificationRepository: repository,
        preferences: {'app.locale': 'ar', 'app.theme': 'dark'},
        initialLocation: AppRoutes.verificationRequest,
      );
      expect(find.text('موافق، متابعة'), findsOneWidget);
      await tester.tap(find.byKey(const Key('verification-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('verification-continue')));
      await tester.pumpAndSettle();
      expect(repository.starts, 1);
      expect(find.byKey(const Key('verification-identity')), findsOneWidget);
      expect(find.byKey(const Key('verification-selfie')), findsOneWidget);
      final submit = tester.widget<FilledButton>(
        find.byKey(const Key('verification-submit')),
      );
      expect(submit.onPressed, isNull);
    },
  );

  testWidgets('a submitted request stays under review', (tester) async {
    final repository = _MemoryVerification()..pendingSubmitted = true;
    final auth = RestoredSessionRepository(profile: _profile());
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      verificationRepository: repository,
      initialLocation: AppRoutes.verificationRequest,
    );
    expect(find.byKey(const Key('verification-status')), findsOneWidget);
    expect(
      find.textContaining('Your account verification request was received.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('verification-submit')), findsNothing);
  });

  testWidgets(
    'a verified profile keeps the badge and hides the request button',
    (tester) async {
      final auth = RestoredSessionRepository(profile: _profile(verified: true));
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        authRepository: auth,
        initialLocation: AppRoutes.profile,
      );
      expect(find.byKey(const Key('request-verification')), findsNothing);
      expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
      expect(find.byKey(const Key('profile-verified')), findsNothing);
    },
  );

  testWidgets('an administrator approval is a separate decision from upload', (
    tester,
  ) async {
    final admin = _MemoryAdmin();
    await pumpApp(
      tester,
      size: const Size(390, 900),
      authRepository: RestoredSessionRepository(profile: _profile()),
      adminRepository: _OpenAdmin(),
      verificationAdmin: admin,
      initialLocation: '${AppRoutes.admin}/verification-requests',
    );
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);
    expect(find.textContaining('http'), findsNothing);
    await tester.tap(find.byKey(const Key('verification-actions-req-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verification-approve-req-1')));
    await tester.pumpAndSettle();
    expect(admin.decisions, ['approved']);
    expect(admin.uploads, 0);
  });

  testWidgets('both photos are required and a bad file is refused', (
    tester,
  ) async {
    final repository = _MemoryVerification();
    final auth = RestoredSessionRepository(profile: _profile());
    addTearDown(auth.dispose);
    addTearDown(() => VerificationRequestScreen.debugImagePicker = null);
    VerificationRequestScreen.debugImagePicker = () async =>
        Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
    await pumpApp(
      tester,
      authRepository: auth,
      verificationRepository: repository,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: AppRoutes.verificationRequest,
    );
    await tester.tap(find.byKey(const Key('verification-consent')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('verification-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verification-identity')));
    await tester.pump();
    expect(find.text('Use a JPEG, PNG, or WebP photo.'), findsOneWidget);
    expect(repository.uploads, 0);

    VerificationRequestScreen.debugImagePicker = () async => _png;
    await tester.tap(find.byKey(const Key('verification-identity')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('verification-selfie')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('verification-submit')));
    await tester.pumpAndSettle();
    expect(repository.uploads, 2);
    expect(repository.completes, 1);
    expect(
      find.textContaining('Your account verification request was received.'),
      findsOneWidget,
    );
    expect(repository.verified, isFalse);
  });

  testWidgets('a second pending request is refused', (tester) async {
    final repository = _MemoryVerification()..failDuplicate = true;
    final auth = RestoredSessionRepository(profile: _profile());
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      verificationRepository: repository,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: AppRoutes.verificationRequest,
    );
    await tester.tap(find.byKey(const Key('verification-consent')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('verification-continue')));
    await tester.pump();
    expect(
      find.text('A verification request is already under review.'),
      findsOneWidget,
    );
    expect(repository.starts, 0);
  });

  testWidgets('a rejected request shows the reason and allows resubmission', (
    tester,
  ) async {
    final repository = _MemoryVerification()
      ..scripted = const VerificationRequestRecord(
        id: 'req-1',
        status: 'rejected',
        submitted: true,
        reason: 'The document is unreadable.',
      );
    final auth = RestoredSessionRepository(profile: _profile());
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      verificationRepository: repository,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: AppRoutes.verificationRequest,
    );
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('The document is unreadable.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('verification-resubmit')));
    await tester.pump();
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('verification-continue')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('revoked verification can be requested again', (tester) async {
    final repository = _MemoryVerification()
      ..scripted = const VerificationRequestRecord(
        id: 'req-1',
        status: 'approved',
        submitted: true,
      );
    final auth = RestoredSessionRepository(profile: _profile());
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      verificationRepository: repository,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: AppRoutes.verificationRequest,
    );
    expect(
      find.text('Verification was removed. You can submit a new request.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('verification-resubmit')), findsOneWidget);
  });

  testWidgets('rejection and resubmission require an administrator reason', (
    tester,
  ) async {
    final admin = _MemoryAdmin();
    await pumpApp(
      tester,
      authRepository: RestoredSessionRepository(profile: _profile()),
      adminRepository: _OpenAdmin(),
      verificationAdmin: admin,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: '${AppRoutes.admin}/verification-requests',
    );
    await tester.tap(find.byKey(const Key('verification-actions-req-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verification-reject-req-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(admin.decisions, isEmpty);

    await tester.tap(find.byKey(const Key('verification-actions-req-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verification-reject-req-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('verification-admin-reason')),
      'Photos do not match.',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(admin.decisions, ['rejected']);

    await tester.tap(find.byKey(const Key('verification-actions-req-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verification-resubmit-req-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('verification-admin-reason')),
      'Please retake the selfie.',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(admin.decisions, ['rejected', 'resubmission_required']);
  });

  testWidgets('an applicant cannot open the review queue', (tester) async {
    await pumpApp(
      tester,
      authRepository: RestoredSessionRepository(profile: _profile()),
      verificationAdmin: _MemoryAdmin(),
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: '${AppRoutes.admin}/verification-requests',
    );
    expect(find.text('This account is not an administrator.'), findsOneWidget);
    expect(find.text('ada@example.com'), findsNothing);
  });

  testWidgets('silver administrator badge precedes the company badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BlueVerifiedBadge(company: true, administrator: true),
        ),
      ),
    );
    expect(find.byKey(const Key('admin-verified-badge')), findsOneWidget);
    expect(find.byKey(const Key('gold-verified-badge')), findsNothing);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BlueVerifiedBadge(company: true))),
    );
    expect(find.byKey(const Key('gold-verified-badge')), findsOneWidget);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BlueVerifiedBadge())),
    );
    expect(find.byKey(const Key('blue-verified-badge')), findsOneWidget);
  });

  testWidgets('archiving a request asks for confirmation', (tester) async {
    final admin = _MemoryAdmin();
    await pumpApp(
      tester,
      authRepository: RestoredSessionRepository(profile: _profile()),
      adminRepository: _OpenAdmin(),
      verificationAdmin: admin,
      preferences: const {'app.locale': 'en', 'app.theme': 'light'},
      initialLocation: '${AppRoutes.admin}/verification-requests',
    );
    await tester.tap(find.byKey(const Key('verification-actions-req-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verification-archive-req-1')));
    await tester.pumpAndSettle();
    expect(admin.archived, isEmpty);
    await tester.tap(find.byKey(const Key('verification-archive-confirm')));
    await tester.pumpAndSettle();
    expect(admin.archived, ['req-1']);
  });

  testWidgets('review history shows recorded decisions without documents', (
    tester,
  ) async {
    await pumpApp(
      tester,
      authRepository: RestoredSessionRepository(profile: _profile()),
      adminRepository: _OpenAdmin(),
      verificationAdmin: _MemoryAdmin(),
      preferences: const {'app.locale': 'en', 'app.theme': 'dark'},
      initialLocation: '${AppRoutes.admin}/audit',
    );
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.textContaining('identity'), findsNothing);
    expect(find.textContaining('http'), findsNothing);
  });
}

final _png = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

UserProfile _profile({bool verified = false}) {
  return UserProfile(
    id: 'user-1',
    displayName: 'Ada',
    username: 'ada',
    preferredLanguage: 'en',
    status: 'active',
    suspendedUntil: null,
    isVerified: verified,
  );
}

class _MemoryVerification implements VerificationRepository {
  var starts = 0;
  var uploads = 0;
  var completes = 0;
  var pendingSubmitted = false;
  var failDuplicate = false;
  var verified = false;
  VerificationRequestRecord? scripted;

  @override
  Future<VerificationRequestRecord?> current() async {
    if (scripted != null) return scripted;
    if (!pendingSubmitted) return null;
    return const VerificationRequestRecord(
      id: 'req-1',
      status: 'pending',
      submitted: true,
    );
  }

  @override
  @override
  Future<String?> registeredLicenseNumber() async => 'KW-100';

  @override
  Future<String> start({required bool consent}) async {
    if (!consent) {
      throw const AccountFailure(
        AccountFailureKind.invalid,
        code: 'consent_required',
      );
    }
    if (failDuplicate || pendingSubmitted) {
      throw const AccountFailure(
        AccountFailureKind.invalid,
        code: '23505',
        message: 'duplicate_pending_request',
      );
    }
    starts += 1;
    return 'req-1';
  }

  @override
  Future<void> complete({
    required String requestId,
    required String identityPath,
    required String selfiePath,
    String? licensePath,
    String? licenseNumber,
  }) async {
    completes += 1;
    verified = false;
    this.licenseNumber = licenseNumber;
  }

  String? licenseNumber;

  @override
  Future<Uri?> documentUrl(String path) async => null;

  @override
  Future<String> upload({
    required String userId,
    required String requestId,
    required String kind,
    required Uint8List bytes,
    required void Function(double progress) onProgress,
  }) async {
    uploads += 1;
    onProgress(1);
    return '$userId/$requestId/$kind.jpg';
  }
}

class _OpenAdmin extends UnavailableAdminRepository {
  @override
  Future<bool> currentUserIsAdmin() async => true;

  @override
  Future<bool?> adminRole() async => true;
}

class _MemoryAdmin implements VerificationAdminRepository {
  final decisions = <String>[];
  final archived = <String>[];
  var uploads = 0;

  @override
  Future<Uri?> documentUrl(String path) async => null;

  @override
  Future<VerificationQueuePage> queue({
    String query = '',
    String status = '',
    int offset = 0,
  }) async {
    final requests = await _rows();
    return VerificationQueuePage(total: requests.length, requests: requests);
  }

  @override
  Future<void> archive({required String requestId}) async {
    archived.add(requestId);
  }

  @override
  Future<ReviewHistoryPage> history({
    String query = '',
    String kind = '',
    String accountType = '',
    int offset = 0,
  }) async {
    return const ReviewHistoryPage(
      total: 1,
      entries: [
        ReviewHistoryEntry(
          id: 'event-1',
          requestId: 'req-1',
          userId: 'user-1',
          name: 'Ada',
          accountType: 'personal',
          decision: 'approved',
          actorName: 'Verifier',
        ),
      ],
    );
  }

  Future<List<VerificationAdminRecord>> _rows() async {
    return const [
      VerificationAdminRecord(
        id: 'req-1',
        userId: 'user-1',
        name: 'Ada',
        email: 'ada@example.com',
        status: 'pending',
        identityPath: 'user-1/req-1/identity.jpg',
        selfiePath: 'user-1/req-1/selfie.jpg',
        events: [VerificationEventRecord(type: 'submitted')],
      ),
    ];
  }

  @override
  Future<void> review({
    required String requestId,
    required String decision,
    String? reason,
  }) async {
    decisions.add(decision);
  }
}
