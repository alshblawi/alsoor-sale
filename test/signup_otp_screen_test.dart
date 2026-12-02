import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_failure.dart';
import 'package:foursale_pro/features/auth/domain/signup_verification.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  final start = DateTime.utc(2026, 11, 17, 12);

  setUp(() {
    SignupVerificationClock.now = () => start;
  });

  tearDown(() {
    SignupVerificationClock.now = DateTime.now;
  });

  testWidgets('a code confirms once and leaves the screen', (tester) async {
    final auth = _OtpRepository();
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      initialLocation: AppRoutes.verifyEmailFor('ada@example.com'),
      preferences: {
        'app.locale': 'en',
        SignupVerification.storageKey: jsonEncode(
          SignupVerification.issued('ada@example.com').toJson(),
        ),
      },
    );

    expect(find.text('Confirm your email'), findsOneWidget);
    expect(find.textContaining('ada@example.com'), findsOneWidget);
    expect(find.textContaining('We sent a 6-digit code'), findsNothing);
    expect(find.textContaining('confirmation link'), findsOneWidget);
    final field = tester.widget<TextField>(find.byKey(const Key('otp-code')));
    expect(field.autofillHints, [AutofillHints.oneTimeCode]);
    expect(field.keyboardType, TextInputType.number);
    expect(field.decoration?.filled, isFalse);
    expect(field.decoration?.border, InputBorder.none);
    for (var index = 0; index < 6; index++) {
      expect(find.byKey(Key('otp-digit-$index')), findsOneWidget);
    }
    final first = tester.getSize(find.byKey(const Key('otp-digit-0')));
    final last = tester.getSize(find.byKey(const Key('otp-digit-5')));
    expect(first.width, closeTo(last.width, 0.5));
    expect(first.height, 56);
    expect(
      tester
          .widget<Directionality>(find.byKey(const Key('otp-digits')))
          .textDirection,
      TextDirection.ltr,
    );

    await tester.enterText(find.byKey(const Key('otp-code')), '123456');
    await tester.pumpAndSettle();
    expect(auth.verifies, 1);
    expect(auth.lastToken, '123456');
    expect(find.byKey(const Key('otp-code')), findsNothing);
  });

  testWidgets('a wrong code stays on the screen', (tester) async {
    final auth = _OtpRepository()
      ..verifyError = const AuthFailure(AuthFailureKind.otpInvalid);
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      initialLocation: AppRoutes.verifyEmailFor('ada@example.com'),
      preferences: {
        'app.locale': 'en',
        SignupVerification.storageKey: jsonEncode(
          SignupVerification.waiting('ada@example.com').toJson(),
        ),
      },
    );
    await tester.enterText(find.byKey(const Key('otp-code')), '000000');
    await tester.pumpAndSettle();
    expect(
      find.text('That code is incorrect. Check the digits and try again.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('otp-code')), findsOneWidget);
    expect(auth.verifies, 1);
  });

  testWidgets('an expired code is shown and resend waits out its cooldown', (
    tester,
  ) async {
    final auth = _OtpRepository();
    addTearDown(auth.dispose);
    final expired = SignupVerification(
      email: 'ada@example.com',
      sentAt: start.subtract(const Duration(hours: 1)),
      resendAt: start,
    );
    await pumpApp(
      tester,
      authRepository: auth,
      initialLocation: AppRoutes.verifyEmailFor('ada@example.com'),
      preferences: {
        'app.locale': 'en',
        SignupVerification.storageKey: jsonEncode(expired.toJson()),
      },
    );

    expect(
      find.text('That code has expired. Request a new one.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('otp-code')), '123456');
    await tester.pump();
    expect(auth.verifies, 0);

    await tester.tap(find.byKey(const Key('verify-resend')));
    await tester.pumpAndSettle();
    expect(auth.resends, 1);
    expect(find.text('Resend in 60s'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('verify-resend')))
          .onPressed,
      isNull,
    );

    SignupVerificationClock.now = () => start.add(const Duration(seconds: 60));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Resend email'), findsOneWidget);
  });

  testWidgets('arabic keeps the code boxes left to right in the dark theme', (
    tester,
  ) async {
    final auth = _OtpRepository();
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      initialLocation: AppRoutes.verifyEmailFor('ada@example.com'),
      preferences: {
        'app.locale': 'ar',
        'app.theme': 'dark',
        SignupVerification.storageKey: jsonEncode(
          SignupVerification.waiting('ada@example.com').toJson(),
        ),
      },
    );

    expect(find.text('أكّد بريدك الإلكتروني'), findsOneWidget);
    expect(find.text('رمز التحقق'), findsNWidgets(2));
    expect(
      tester
          .widget<Directionality>(find.byKey(const Key('otp-digits')))
          .textDirection,
      TextDirection.ltr,
    );
    final box = tester.widget<DecoratedBox>(
      find.byKey(const Key('otp-digit-0')),
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, const Color(0xFF18181B));
    expect(
      Directionality.of(tester.element(find.text('أكّد بريدك الإلكتروني'))),
      TextDirection.rtl,
    );
  });
}

class _OtpRepository extends ScriptedAuthRepository {
  int verifies = 0;
  int resends = 0;
  String? lastToken;
  AuthFailure? verifyError;

  @override
  Future<void> verifySignupCode({
    required String email,
    required String token,
  }) async {
    verifies += 1;
    lastToken = token;
    final error = verifyError;
    if (error != null) throw error;
  }

  @override
  Future<void> resendSignupConfirmation({required String email}) async {
    resends += 1;
  }
}
