import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/splash/presentation/splash_view.dart';
import 'package:foursale_pro/shared/widgets/brand_wordmark.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/pump_app.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

double _reveal(WidgetTester tester, String key) {
  final keyed = find.byKey(Key(key));
  final opacity = tester.widget(keyed) is Opacity
      ? keyed
      : find.ancestor(of: keyed, matching: find.byType(Opacity));
  return tester.widget<Opacity>(opacity).opacity;
}

double _markScale(WidgetTester tester) {
  final scale = find.ancestor(
    of: find.byKey(const Key('splash-wordmark')),
    matching: find.byType(Transform),
  );
  return tester.widget<Transform>(scale.first).transform.getMaxScaleOnAxis();
}

double _markOffsetY(WidgetTester tester) {
  return tester
      .widget<Transform>(find.byKey(const Key('splash-mark-shift')))
      .transform
      .getTranslation()
      .y;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('splash artwork decodes before the first frame', () async {
    await warmSplashBackground();
  });

  testWidgets('the historical wall fills tall and compact iPhones', (
    tester,
  ) async {
    for (final size in const [
      Size(440, 956),
      Size(402, 874),
      Size(393, 852),
      Size(375, 667),
    ]) {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(size: size),
            child: SizedBox.fromSize(
              size: size,
              child: SplashView(
                onFinished: () {},
                progress: ValueNotifier<double>(0),
              ),
            ),
          ),
        ),
      );
      final painted = tester.getRect(
        find.byKey(const Key('splash-background')),
      );
      expect(painted.width, size.width);
      expect(painted.height, size.height);
      expect(
        tester
            .widget<ColoredBox>(find.byKey(const Key('splash-background')))
            .color,
        const Color(0xFFFFFFFF),
      );
    }
  });

  test('the splash asset is the approved historical wall', () async {
    final data = await rootBundle.load(splashBackgroundAsset);
    expect(data.lengthInBytes, 190690);
  });

  test('the iOS launch screen matches the splash field', () {
    final storyboard = File(
      'ios/Runner/Base.lproj/AlsoorBrand.storyboard',
    ).readAsStringSync();
    expect(storyboard, contains('red="1" green="1" blue="1"'));
    expect(storyboard, contains('image="AlsoorSplash"'));
    expect(storyboard, contains('image="AlsoorWordmark"'));
    expect(storyboard, contains('السور سيل'));
    expect(storyboard, contains('سوق أكبر، خيارات أكثر، تجربة أفضل'));
    expect(storyboard, contains('Tajawal-Bold'));
    expect(storyboard, isNot(contains('text="0%"')));
    final flutterView = File(
      'ios/Runner/Base.lproj/Main.storyboard',
    ).readAsStringSync();
    expect(flutterView, contains('red="1" green="1" blue="1"'));
    expect(storyboard, contains('width="1320"'));
    expect(storyboard, contains('height="2868"'));
    expect(storyboard, isNot(contains('0.03137254901960784')));
  });

  test('theme choice is restored from storage', () async {
    SharedPreferences.setMockInitialValues({'app.theme': 'dark'});
    final preferences = await SharedPreferences.getInstance();
    final controller = ThemeController(preferences);

    expect(controller.setting, AppThemeSetting.dark);
    expect(controller.themeMode, ThemeMode.dark);

    await controller.setSetting(AppThemeSetting.light);
    expect(preferences.getString('app.theme'), 'light');

    final restored = ThemeController(preferences);
    expect(restored.setting, AppThemeSetting.light);
    expect(restored.themeMode, ThemeMode.light);
  });

  test('a missing theme starts in light mode', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController(await SharedPreferences.getInstance());
    expect(controller.setting, AppThemeSetting.light);
    expect(controller.themeMode, ThemeMode.light);
  });

  test('an unknown saved theme starts in light mode', () async {
    SharedPreferences.setMockInitialValues({'app.theme': 'sepia'});
    final controller = ThemeController(await SharedPreferences.getInstance());
    expect(controller.setting, AppThemeSetting.light);
    expect(controller.themeMode, ThemeMode.light);
  });

  testWidgets('a first launch stays light when the device is dark', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await pumpApp(tester);

    expect(
      Theme.of(tester.element(find.byType(BrandWordmark))).brightness,
      Brightness.light,
    );
  });

  testWidgets('a saved system theme still follows the device', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final preferences = await pumpApp(
      tester,
      preferences: const {'app.theme': 'system'},
    );

    expect(
      Theme.of(tester.element(find.byType(BrandWordmark))).brightness,
      Brightness.dark,
    );
    expect(preferences.getString('app.theme'), 'system');

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    tester.binding.handlePlatformBrightnessChanged();
    await tester.pump();

    expect(
      Theme.of(tester.element(find.byType(BrandWordmark))).brightness,
      Brightness.light,
    );
    expect(preferences.getString('app.theme'), 'system');
  });

  testWidgets('settings saves dark mode and the next launch keeps it', (
    tester,
  ) async {
    final preferences = await pumpApp(tester);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsNothing);
    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final theme = Theme.of(tester.element(find.text('Appearance')));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B0B0D));
    expect(preferences.getString('app.theme'), 'dark');
  });

  testWidgets('a saved dark theme is applied on the next launch', (
    tester,
  ) async {
    await pumpApp(tester, preferences: {'app.theme': 'dark'});

    final theme = Theme.of(tester.element(find.byType(BrandWordmark)));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B0B0D));
  });

  testWidgets('the splash animates for four seconds without a counter', (
    tester,
  ) async {
    var finishes = 0;
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: SplashView(onFinished: () => finishes++, progress: progress),
      ),
    );

    expect(
      tester
          .widget<ColoredBox>(find.byKey(const Key('splash-background')))
          .color,
      const Color(0xFFFFFFFF),
    );
    expect(find.text(splashNameArabic), findsWidgets);
    expect(
      tester.widget<Opacity>(find.byKey(const Key('splash-name-ar'))).opacity,
      1,
    );
    expect(
      tester.widget<Opacity>(find.byKey(const Key('splash-name-en'))).opacity,
      0,
    );
    expect(find.byKey(const Key('splash-progress')), findsNothing);
    expect(find.byKey(const Key('splash-loader')), findsNothing);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.byKey(const Key('splash-light')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(_reveal(tester, 'splash-mark'), 1);
    expect(_markOffsetY(tester), closeTo(0, 0.01));
    expect(_markScale(tester), closeTo(1, 0.001));
    expect(find.text(splashSlogan), findsOneWidget);
    expect(
      tester
          .widget<Transform>(find.byKey(const Key('splash-drift')))
          .transform
          .getMaxScaleOnAxis(),
      closeTo(1, 0.001),
    );
    expect(
      tester.widget<ColoredBox>(find.byKey(const Key('splash-sky'))).color,
      SplashView.sky,
    );
    expect(SplashView.sky, const Color(0xFFFFFFFF));
    expect(SplashView.motion, const Duration(milliseconds: 4000));
    expect(SplashView.deadline, const Duration(milliseconds: 4000));
    expect(tester.getSize(find.byType(SplashView)).height, greaterThan(400));

    await tester.pump();
    expect(finishes, 0);

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(_reveal(tester, 'splash-mark'), 1);
    expect(_markOffsetY(tester), closeTo(0, 0.01));
    expect(_markScale(tester), closeTo(1, 0.001));
    expect(find.text(splashSlogan), findsOneWidget);
    expect(
      tester
          .widget<Transform>(find.byKey(const Key('splash-drift')))
          .transform
          .getMaxScaleOnAxis(),
      greaterThan(1.005),
    );
    expect(find.byKey(const Key('splash-light')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 800));
    expect(finishes, 0);
    expect(find.byKey(const Key('splash-light')), findsOneWidget);
    expect(_reveal(tester, 'splash-mark'), 1);
    expect(_markOffsetY(tester), closeTo(0, 0.01));
    expect(_markScale(tester), closeTo(1, 0.001));

    progress.value = 1;
    await tester.pump();
    expect(finishes, 0);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    await tester.pump(const Duration(milliseconds: 2499));
    expect(finishes, 0);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(finishes, 1);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(_reveal(tester, 'splash-mark'), 1);
    expect(_markScale(tester), closeTo(1, 0.001));
  });

  testWidgets('the splash shows the slogan with the wordmark', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SplashView(onFinished: () {}),
      ),
    );

    expect(find.text(splashSlogan), findsOneWidget);
    expect(find.text('سوق أكبر، خيارات أكثر، وتجربة أفضل'), findsNothing);
    expect(
      find.text('A Bigger Market. More Choices. A Better Experience.'),
      findsNothing,
    );
    expect(find.byKey(const Key('splash-wordmark')), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('splash-wordmark'))).dy,
      greaterThan(tester.getSize(find.byType(SplashView)).height * 0.5),
    );
  });

  testWidgets('an Arabic device shows the Arabic splash name', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ar')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: SplashView(onFinished: () {}),
      ),
    );

    expect(
      tester.widget<Opacity>(find.byKey(const Key('splash-name-ar'))).opacity,
      1,
    );
    expect(find.text(splashNameArabic), findsWidgets);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    expect(
      tester.widget<Opacity>(find.byKey(const Key('splash-name-en'))).opacity,
      1,
    );
    expect(
      tester.widget<Opacity>(find.byKey(const Key('splash-name-ar'))).opacity,
      0,
    );
    expect(find.text(splashNameEnglish), findsWidgets);
    expect(find.text(splashSloganEnglish), findsWidgets);
  });

  testWidgets('reduced motion shows the resting wordmark immediately', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var finished = false;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SplashView(
          onFinished: () => finished = true,
          progress: ValueNotifier<double>(1),
        ),
      ),
    );
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(find.byKey(const Key('splash-light')), findsNothing);
    expect(_reveal(tester, 'splash-mark'), 1);
    expect(_markOffsetY(tester), closeTo(0, 0.01));
    expect(_markScale(tester), closeTo(1, 0.001));
    expect(
      tester.widget<Opacity>(find.byKey(const Key('splash-name-ar'))).opacity,
      1,
    );
    expect(find.text(splashNameArabic), findsWidgets);
    expect(
      tester
          .widget<ColoredBox>(find.byKey(const Key('splash-background')))
          .color,
      const Color(0xFFFFFFFF),
    );
    await tester.pump();
    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 3999));
    expect(finished, isFalse);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(find.byKey(const Key('splash-light')), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(finished, isTrue);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(_markScale(tester), closeTo(1, 0.001));
  });

  testWidgets('the boot splash holds the final frame until startup is ready', (
    tester,
  ) async {
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      AppBoot(
        hold: true,
        progress: progress,
        child: const Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox.expand(key: Key('app-body')),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('app-body')))),
      TextDirection.rtl,
    );

    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(SplashView), findsOneWidget);
    expect(find.byKey(const Key('splash-percent')), findsNothing);
    expect(_reveal(tester, 'splash-mark'), 1);
    expect(LaunchSequence.splashFinished.value, isFalse);

    await tester.pumpWidget(
      AppBoot(
        hold: false,
        progress: progress,
        child: const Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox.expand(key: Key('app-body')),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SplashView), findsNothing);
    expect(LaunchSequence.splashFinished.value, isTrue);
    expect(find.byKey(const Key('app-body')), findsOneWidget);
  });

  testWidgets('a finished startup still keeps the splash for four seconds', (
    tester,
  ) async {
    final progress = ValueNotifier<double>(1);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      AppBoot(
        hold: false,
        progress: progress,
        child: const SizedBox.expand(key: Key('app-body')),
      ),
    );
    await tester.pump();
    expect(find.byType(SplashView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3999));
    expect(find.byType(SplashView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(SplashView), findsNothing);
    expect(find.byKey(const Key('app-body')), findsOneWidget);
  });

  testWidgets('a ready app still waits the full four seconds', (tester) async {
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      AppBoot(
        hold: true,
        progress: progress,
        child: const SizedBox.expand(key: Key('app-body')),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashView), findsOneWidget);

    await tester.pumpWidget(
      AppBoot(
        hold: false,
        progress: progress,
        child: const SizedBox.expand(key: Key('app-body')),
      ),
    );
    await tester.pump();
    expect(find.byType(SplashView), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashView), findsNothing);
    expect(find.byKey(const Key('app-body')), findsOneWidget);
  });

  testWidgets(
    'slow or failed startup still leaves the splash at four seconds',
    (tester) async {
      var finishes = 0;
      final progress = ValueNotifier<double>(0);
      addTearDown(progress.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SplashView(onFinished: () => finishes++, progress: progress),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(finishes, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(finishes, 1);
      progress.value = 1;
      await tester.pump();
      expect(finishes, 1);
    },
  );

  testWidgets('removing the splash cancels the deadline timer', (tester) async {
    var finishes = 0;
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SplashView(onFinished: () => finishes++, progress: progress),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    expect(finishes, 0);
  });
}
