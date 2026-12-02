import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('sign in opens a real form instead of a coming-soon notice', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-in')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(find.byKey(const Key('sign-in-password')), findsOneWidget);
    final email = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('sign-in-email')),
        matching: find.byType(TextField),
      ),
    );
    final emailBorder = email.decoration?.enabledBorder;
    expect(email.keyboardType, TextInputType.emailAddress);
    expect(email.autofillHints, contains(AutofillHints.email));
    expect(emailBorder, isA<OutlineInputBorder>());
    expect(
      (emailBorder! as OutlineInputBorder).borderSide.width,
      greaterThan(0),
    );
    expect(email.decoration?.fillColor, const Color(0xFFFFFFFF));

    TextField passwordField() => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('sign-in-password')),
        matching: find.byType(TextField),
      ),
    );
    expect(passwordField().obscureText, isTrue);
    expect(passwordField().keyboardType, TextInputType.visiblePassword);
    expect(passwordField().autofillHints, contains(AutofillHints.password));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(passwordField().obscureText, isFalse);

    expect(find.text('This feature is coming soon.'), findsNothing);
    expect(find.text('Create Account'), findsNothing);
    expect(find.text('Create an account'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-create-account')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-full-name')), findsOneWidget);
    expect(find.byKey(const Key('register-email')), findsOneWidget);
    expect(find.byKey(const Key('register-password')), findsOneWidget);
    expect(find.byKey(const Key('register-confirm')), findsOneWidget);
  });

  testWidgets('invalid registration does not claim an account was created', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-create-account')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('register-full-name')), 'Ada');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'not-an-email',
    );
    await tester.enterText(find.byKey(const Key('register-password')), '1234');
    await tester.enterText(find.byKey(const Key('register-confirm')), '1234');
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Agree to the Terms of Service'),
      findsOneWidget,
    );
    expect(find.textContaining("isn't available"), findsNothing);
    expect(find.textContaining('Confirmation email sent'), findsNothing);
  });

  testWidgets('registration stays blocked until legal consent is on', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.register,
      listingsRepository: _GccCountries(),
    );

    final consent = tester.widget<SwitchListTile>(
      find.byKey(const Key('register-legal-consent')),
    );
    expect(consent.value, isFalse);
    expect(find.textContaining('Terms of Service'), findsWidgets);
    expect(find.textContaining('Privacy Policy'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('register-full-name')),
      'Ada Lovelace',
    );
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'ada@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      '12345678',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm')),
      '12345678',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Agree to the Terms of Service'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Supabase credentials were not provided'),
      findsNothing,
    );

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('register-legal-consent')),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Supabase credentials were not provided'),
      findsOneWidget,
    );
  });

  testWidgets('sign-in reports that Supabase is not configured', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-in')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'ada@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('sign-in-password')),
      'Supabase1ok',
    );
    await tester.tap(find.byKey(const Key('sign-in-submit')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Supabase credentials were not provided'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Guest'), findsOneWidget);
  });

  testWidgets('forgot password does not pretend a reset email was sent', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-in')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('forgot-email')),
      'ada@example.com',
    );
    await tester.tap(find.byKey(const Key('forgot-submit')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Supabase credentials were not provided'),
      findsOneWidget,
    );
    expect(find.textContaining('Check your email'), findsNothing);
  });

  testWidgets('dark mode keeps auth fields on a visible plate', (tester) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.signIn,
      preferences: const {'app.theme': 'dark'},
    );

    final email = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('sign-in-email')),
        matching: find.byType(TextField),
      ),
    );
    expect(email.decoration?.fillColor, const Color(0xFF18181B));
    final border = email.decoration?.enabledBorder! as OutlineInputBorder;
    expect(border.borderSide.color, const Color(0xFF3A3A3F));
  });

  testWidgets('private actions ask guests to sign in', (tester) async {
    await pumpApp(tester);

    await tester.tap(navItem('Categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vehicles').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Cars').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post an ad'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Account Settings'), findsNothing);
    expect(find.text('Recently viewed'), findsOneWidget);
    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();
    expect(find.text('My Listings'), findsNothing);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(navItem('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Vehicles'), findsOneWidget);
  });

  testWidgets('chats offers a guest both sign in and account creation', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(navItem('Chats'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.byKey(const Key('chat-add')), findsNothing);

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-email')), findsOneWidget);
  });

  testWidgets('registration labels are available in Arabic', (tester) async {
    await pumpApp(tester, preferences: {'app.locale': 'ar'});

    await tester.tap(navItem('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-create-account')));
    await tester.pumpAndSettle();

    expect(find.text('الاسم الكامل'), findsOneWidget);
    expect(find.text('البريد الإلكتروني'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('تأكيد كلمة المرور'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('register-email'))),
      ),
      TextDirection.rtl,
    );
  });

  testWidgets('email verification success offers sign in in both languages', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.emailVerified);

    expect(find.text('تم تأكيد بريدك'), findsOneWidget);
    expect(find.text('Your email is confirmed'), findsOneWidget);
    expect(find.byKey(const Key('email-verified-sign-in')), findsOneWidget);

    await tester.tap(find.byKey(const Key('email-verified-sign-in')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
  });

  testWidgets('an expired auth callback explains the failure', (tester) async {
    await pumpApp(
      tester,
      initialLocation: '/auth/callback?error_code=otp_expired',
    );

    expect(find.text('This link could not be confirmed.'), findsOneWidget);
    expect(
      find.text('This link has expired. Request a new one.'),
      findsOneWidget,
    );
  });

  testWidgets('a restored session unlocks posting and chats, then signs out', (
    tester,
  ) async {
    final repository = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(repository.dispose);

    await pumpApp(tester, authRepository: repository);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);
    expect(find.text('@ada'), findsOneWidget);
    expect(find.text('Verify Your Account'), findsNothing);
    expect(find.text('Email verified'), findsNothing);
    expect(find.text('Appearance'), findsNothing);
    expect(find.text('About ALSOOR'), findsNothing);

    await tester.tap(navItem('Add Ad'));
    await tester.pumpAndSettle();
    expect(find.text('Post your ad'), findsOneWidget);

    await tester.tap(navItem('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('No conversations yet'), findsOneWidget);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-sign-out')));
    await tester.pumpAndSettle();

    expect(find.text('Guest'), findsOneWidget);
    expect(repository.signOutCount, 1);
  });

  for (final size in const [Size(320, 568), Size(375, 667)]) {
    testWidgets(
      'guest account buttons fit side by side at ${size.width.toInt()} English',
      (tester) async {
        await _expectGuestAccountButtons(
          tester,
          size: size,
          navLabel: 'Profile',
          createLabel: 'Create Account',
          signInLabel: 'Sign In',
        );
      },
    );
    testWidgets(
      'guest account buttons fit side by side at ${size.width.toInt()} Arabic',
      (tester) async {
        await _expectGuestAccountButtons(
          tester,
          size: size,
          locale: 'ar',
          navLabel: 'حسابي',
          createLabel: 'إنشاء حساب',
          signInLabel: 'تسجيل الدخول',
        );
      },
    );
  }
}

Future<void> _expectGuestAccountButtons(
  WidgetTester tester, {
  required Size size,
  String locale = 'en',
  required String navLabel,
  required String createLabel,
  required String signInLabel,
}) async {
  await pumpApp(tester, size: size, preferences: {'app.locale': locale});
  await tester.tap(navItem(navLabel));
  await tester.pumpAndSettle();

  final create = find.byKey(const Key('profile-create-account'));
  final signIn = find.byKey(const Key('profile-sign-in'));
  expect(find.text(createLabel), findsOneWidget);
  expect(find.text(signInLabel), findsOneWidget);
  expect(tester.takeException(), isNull);

  final createRect = tester.getRect(create);
  final signInRect = tester.getRect(signIn);
  expect((createRect.center.dy - signInRect.center.dy).abs(), lessThan(1));
  expect(createRect.overlaps(signInRect), isFalse);
  expect(createRect.left, greaterThanOrEqualTo(0));
  expect(signInRect.left, greaterThanOrEqualTo(0));
  expect(createRect.right, lessThanOrEqualTo(size.width));
  expect(signInRect.right, lessThanOrEqualTo(size.width));
  expect(createRect.width, greaterThan(48));
  expect(signInRect.width, greaterThan(48));

  await tester.tap(create);
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('register-email')), findsOneWidget);
  await tester.tap(find.byKey(const Key('app-back')));
  await tester.pumpAndSettle();

  await tester.tap(signIn);
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
  expect(find.text(createLabel), findsNothing);
}

class _GccCountries extends UnavailableListingsRepository {
  @override
  Future<List<ListingCountry>> fetchCountries() async => const [
    ListingCountry(id: 'kw', code: 'KW', nameEn: 'Kuwait', nameAr: 'الكويت'),
  ];
}
