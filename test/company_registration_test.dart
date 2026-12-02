import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const owner = UserProfile(
    id: 'user-1',
    displayName: 'Ada Lovelace',
    username: 'ada',
    preferredLanguage: 'en',
    status: 'active',
    suspendedUntil: null,
    accountType: 'personal',
  );

  testWidgets(
    'company registration shows field errors until the required values are present',
    (tester) async {
      final auth = RestoredSessionRepository(profile: owner);
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        authRepository: auth,
        initialLocation: AppRoutes.companySetup,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('company-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter the company name.'), findsOneWidget);
      expect(
        find.text('Enter the license or registration number.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Enter a phone number with the country code, such as +96550000000.',
        ),
        findsOneWidget,
      );
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('company-name')), 'Alsoor');
      await tester.enterText(find.byKey(const Key('company-license')), '12');
      await tester.enterText(
        find.byKey(const Key('company-authority')),
        'Registry',
      );
      await tester.enterText(find.byKey(const Key('company-phone')), '12345');
      await tester.enterText(
        find.byKey(const Key('company-email')),
        'not-an-email',
      );
      await tester.tap(find.byKey(const Key('company-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter the company name.'), findsNothing);
      expect(
        find.text('Enter the license or registration number.'),
        findsNothing,
      );
      expect(
        find.text(
          'Enter a phone number with the country code, such as +96550000000.',
        ),
        findsOneWidget,
      );
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('company-phone')),
        '+96550000000',
      );
      await tester.enterText(
        find.byKey(const Key('company-email')),
        'office@alsoor.test',
      );
      await tester.tap(find.byKey(const Key('company-save')));
      await tester.pumpAndSettle();
      expect(find.text('License expiry'), findsOneWidget);
      expect(auth.current.account?.id, 'user-1');
    },
  );

  testWidgets('Arabic company errors name the missing license', (tester) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.companySetup,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('company-save')));
    await tester.pumpAndSettle();
    expect(find.text('أدخل اسم الشركة.'), findsOneWidget);
    expect(find.text('أدخل رقم الرخصة أو السجل.'), findsOneWidget);
    expect(find.text('أدخل بريدًا إلكترونيًا صحيحًا.'), findsOneWidget);
  });
}
