import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/app_tokens.dart';
import 'package:foursale_pro/features/onboarding/application/onboarding_controller.dart';
import 'package:foursale_pro/features/onboarding/domain/onboarding_gate.dart';
import 'package:foursale_pro/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/pump_app.dart';

/// Fresh-install prefs: do not set [LocaleController.storageKey] — that key is
/// treated as prior usage by [OnboardingGate] and would skip the introduction.
/// First-launch UI therefore follows the Arabic product default.
const _firstLaunch = <String, Object>{OnboardingGate.completedKey: false};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OnboardingGate', () {
    test('a fresh install shows the introduction', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      expect(OnboardingGate.shouldShow(preferences), isTrue);
      expect(OnboardingController(preferences).shouldShow, isTrue);
    });

    test('completion and skipping stay stored', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final controller = OnboardingController(preferences);

      await controller.complete();

      expect(preferences.getBool(OnboardingGate.completedKey), isTrue);
      expect(OnboardingGate.shouldShow(preferences), isFalse);
      expect(OnboardingController(preferences).shouldShow, isFalse);
    });

    test('an existing install is not shown the introduction', () async {
      for (final key in [
        'app.locale',
        'app.theme',
        'browse.country.code',
        'browse.country.id',
        'browse.location.asked',
        'sb-alsoor-auth-token',
        'supabase.auth.token',
      ]) {
        SharedPreferences.setMockInitialValues({key: 'saved'});
        final preferences = await SharedPreferences.getInstance();
        expect(OnboardingGate.shouldShow(preferences), isFalse, reason: key);
      }
    });

    test('a notification choice alone does not count as prior use', () async {
      SharedPreferences.setMockInitialValues({
        'notifications.permission_denied': true,
      });
      final preferences = await SharedPreferences.getInstance();

      expect(OnboardingGate.shouldShow(preferences), isTrue);
    });

    test('an existing install is recorded so it is not asked again', () async {
      SharedPreferences.setMockInitialValues({'browse.location.asked': true});
      final preferences = await SharedPreferences.getInstance();
      final controller = OnboardingController(preferences);

      await controller.acknowledgeExistingInstall();

      expect(controller.shouldShow, isFalse);
      expect(preferences.getBool(OnboardingGate.completedKey), isTrue);
      expect(OnboardingGate.shouldShow(preferences), isFalse);
    });

    test('a fresh install is not marked complete on its own', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await OnboardingController(preferences).acknowledgeExistingInstall();

      expect(preferences.getBool(OnboardingGate.completedKey), isNull);
      expect(OnboardingGate.shouldShow(preferences), isTrue);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('opens on the home screen after it has been completed', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Vehicles'), findsOneWidget);
    });

    testWidgets('stays on home for someone who already used the app', (
      tester,
    ) async {
      await pumpApp(
        tester,
        preferences: {
          OnboardingGate.completedKey: false,
          'app.locale': 'ar',
          'app.theme': 'dark',
        },
      );

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('المركبات'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('المركبات'))).brightness,
        Brightness.dark,
      );
    });

    testWidgets('introduces the marketplace and returns home from Skip', (
      tester,
    ) async {
      final preferences = await pumpApp(
        tester,
        size: const Size(390, 844),
        preferences: _firstLaunch,
      );

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('تصفّح كل الأقسام'), findsOneWidget);
      expect(find.text('المركبات'), findsNothing);
      expect(find.text('تسجيل الدخول'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Image), findsWidgets);
      expect(find.byIcon(Icons.grid_view_rounded), findsNothing);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('onboarding-screen'))),
        ),
        TextDirection.rtl,
      );
      expect(_dotWidth(tester, 0), greaterThan(_dotWidth(tester, 1)));
      expect(
        tester
            .widget<AnimatedContainer>(
              find.descendant(
                of: find.byKey(const Key('onboarding-dot-0')),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .duration,
        AppDurations.medium,
      );

      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();
      expect(find.text('ابحث واكتشف'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-back')), findsOneWidget);
      expect(_dotWidth(tester, 1), greaterThan(_dotWidth(tester, 0)));
      // RTL: page 0 dot sits to the right of page 1.
      expect(
        tester.getCenter(find.byKey(const Key('onboarding-dot-0'))).dx,
        greaterThan(
          tester.getCenter(find.byKey(const Key('onboarding-dot-1'))).dx,
        ),
      );

      await tester.tap(find.byKey(const Key('onboarding-back')));
      await tester.pumpAndSettle();
      expect(find.text('تصفّح كل الأقسام'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-back')), findsNothing);

      await tester.tap(find.byKey(const Key('onboarding-skip')));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('المركبات'), findsOneWidget);
      expect(preferences.getBool(OnboardingGate.completedKey), isTrue);
    });

    testWidgets('Get Started opens home without asking for an account', (
      tester,
    ) async {
      final preferences = await pumpApp(
        tester,
        size: const Size(390, 844),
        preferences: _firstLaunch,
      );

      // Four intro pages → three Next taps, then Get Started.
      for (var step = 0; step < 3; step++) {
        await tester.ensureVisible(find.byKey(const Key('onboarding-next')));
        await tester.tap(find.byKey(const Key('onboarding-next')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      expect(find.text('تواصل مع البائع'), findsOneWidget);
      expect(find.text('ابدأ الآن'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-next')), findsNothing);
      expect(find.text('تسجيل الدخول'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('onboarding-start')));
      await tester.tap(find.byKey(const Key('onboarding-start')));
      await tester.pumpAndSettle();

      expect(find.text('المركبات'), findsOneWidget);
      expect(preferences.getBool(OnboardingGate.completedKey), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Arabic is RTL in dark mode on a short phone', (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final locale = const Locale('ar');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(locale),
          darkTheme: AppTheme.dark(locale),
          themeMode: ThemeMode.dark,
          locale: locale,
          supportedLocales: LocaleController.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const OnboardingScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تصفّح كل الأقسام'), findsOneWidget);
      expect(find.text('تخطّي'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);
      expect(
        tester
            .widget<Scaffold>(find.byKey(const Key('onboarding-screen')))
            .backgroundColor,
        AppTheme.dark(locale).scaffoldBackgroundColor,
      );
      expect(find.byType(Image), findsWidgets);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('onboarding-screen'))),
        ),
        TextDirection.rtl,
      );
      expect(
        tester.getCenter(find.byKey(const Key('onboarding-dot-0'))).dx,
        greaterThan(
          tester.getCenter(find.byKey(const Key('onboarding-dot-1'))).dx,
        ),
      );

      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();
      expect(find.text('ابحث واكتشف'), findsOneWidget);
      expect(find.text('رجوع'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-back')));
      await tester.pumpAndSettle();
      expect(find.text('تصفّح كل الأقسام'), findsOneWidget);

      for (var step = 0; step < 3; step++) {
        await tester.tap(find.byKey(const Key('onboarding-next')));
        await tester.pumpAndSettle();
      }
      expect(find.text('تواصل مع البائع'), findsOneWidget);
      expect(find.text('ابدأ الآن'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

double _dotWidth(WidgetTester tester, int index) {
  return tester.getSize(find.byKey(Key('onboarding-dot-$index'))).width;
}
