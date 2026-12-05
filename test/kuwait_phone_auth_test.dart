import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/kuwait_phone.dart';
import 'package:foursale_pro/features/auth/presentation/phone_auth_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  test(
    'normalizes Kuwait mobile numbers in national and international forms',
    () {
      expect(kuwaitMobile('٥٠٠٠ ٠٠٠٠'), '+96550000000');
      expect(kuwaitMobile('00965 4100 0000'), '+96541000000');
      expect(kuwaitMobile('+965-90000000'), '+96590000000');
    },
  );

  test('rejects non-Kuwait numbers, landlines, and unrelated text', () {
    expect(kuwaitMobile('+96650000000'), isNull);
    expect(kuwaitMobile('20000000'), isNull);
    expect(kuwaitMobile('x50000000'), isNull);
  });

  testWidgets(
    'phone is the default sign-in while email stays accessible',
    (tester) async {
      await pumpApp(tester, initialLocation: AppRoutes.signIn);
      expect(find.byKey(const Key('phone-number')), findsOneWidget);
      expect(find.byKey(const Key('phone-password')), findsOneWidget);
      expect(find.byKey(const Key('phone-code')), findsNothing);
      final email = find.text('Sign in with email');
      await tester.ensureVisible(email);
      await tester.tap(email);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    },
    skip: !phoneAuthEnabled,
  );

  testWidgets(
    'phone registration asks for a password and recovery only asks for a number',
    (tester) async {
      await pumpApp(tester, initialLocation: AppRoutes.register);
      expect(find.byKey(const Key('phone-number')), findsOneWidget);
      final password = tester.widget<TextFormField>(
        find.byKey(const Key('phone-password')),
      );
      expect(password.validator!('01234567'), isNull);
      for (final invalid in ['1234567', '123456789', '1234567a', '1234567!']) {
        expect(password.validator!(invalid), isNotNull);
      }
      expect(find.byType(CheckboxListTile), findsOneWidget);
      final back = find.text('Back to sign in');
      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();
      final forgot = find.text('Forgot password');
      await tester.ensureVisible(forgot);
      await tester.tap(forgot);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('phone-number')), findsOneWidget);
      expect(find.byKey(const Key('phone-password')), findsNothing);
      expect(find.byKey(const Key('phone-code')), findsNothing);
      expect(find.text('Send code'), findsOneWidget);
    },
    skip: !phoneAuthEnabled,
  );
}
