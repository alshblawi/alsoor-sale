import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/splash/presentation/splash_view.dart';

void main() {
  tearDown(() {
    SplashView.languageCode = null;
  });

  Future<void> pumpSplash(
    WidgetTester tester, {
    required Size size,
    required Widget child,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(child);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
  }

  testWidgets('splash titles stay fully on one line across iPhone sizes', (
    tester,
  ) async {
    SplashView.languageCode = 'en';
    const sizes = <Size>[
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(402, 874),
      Size(430, 932),
      Size(440, 956),
    ];

    for (final size in sizes) {
      await pumpSplash(
        tester,
        size: size,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SplashView(onFinished: () {}),
        ),
      );

      expect(tester.takeException(), isNull, reason: '$size');
      final splash = tester.getRect(find.byType(SplashView));
      final title = tester.getRect(find.byKey(const Key('splash-name-en')));
      final slogan = tester.getRect(find.byKey(const Key('splash-slogan-en')));
      expect(title.left, greaterThanOrEqualTo(splash.left + 23), reason: '$size');
      expect(title.right, lessThanOrEqualTo(splash.right - 23), reason: '$size');
      expect(slogan.left, greaterThanOrEqualTo(splash.left + 23), reason: '$size');
      expect(slogan.right, lessThanOrEqualTo(splash.right - 23), reason: '$size');
      expect(title.width, greaterThan(size.width * 0.45), reason: '$size');
      expect(slogan.width, greaterThan(size.width * 0.45), reason: '$size');
      expect(title.center.dx, closeTo(splash.center.dx, 1), reason: '$size');
      expect(slogan.center.dx, closeTo(splash.center.dx, 1), reason: '$size');

      expect(find.byKey(const Key('splash-name-en')), findsOneWidget);
      expect(find.text(splashNameEnglish), findsWidgets);
      expect(find.text(splashNameArabic), findsNothing);
      expect(find.text(splashSloganEnglish), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$size english');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('splash follows Arabic language with exact slogan', (tester) async {
    SplashView.languageCode = 'ar';
    await pumpSplash(
      tester,
      size: const Size(430, 932),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: SplashView(onFinished: () {}),
      ),
    );

    expect(find.byKey(const Key('splash-name-ar')), findsOneWidget);
    expect(find.text(splashNameArabic), findsOneWidget);
    expect(find.text(splashSlogan), findsOneWidget);
    expect(find.text('سوق أكبر ، خيارات أكثر ، تجربة أفضل'), findsOneWidget);
    expect(find.byKey(const Key('splash-swoosh')), findsOneWidget);
    expect(find.byKey(const Key('splash-english-frame')), findsOneWidget);
    expect(find.byKey(const Key('splash-english-secondary')), findsOneWidget);

    final arName = tester.widget<Text>(find.byKey(const Key('splash-name-ar')));
    expect(arName.style?.color, const Color(0xFF0B1B3A));
    expect(arName.style?.fontWeight, FontWeight.w700);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('english splash uses navy framed ALSOOR SALE', (tester) async {
    SplashView.languageCode = 'en';
    await pumpSplash(
      tester,
      size: const Size(430, 932),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SplashView(onFinished: () {}),
      ),
    );

    expect(find.byKey(const Key('splash-name-en')), findsOneWidget);
    expect(find.text(splashNameEnglish), findsWidgets);
    expect(find.text(splashSloganEnglish), findsOneWidget);
    expect(find.byKey(const Key('splash-swoosh')), findsOneWidget);
    expect(find.text(splashNameArabic), findsNothing);
    // English mode: brand once as primary — no secondary framed duplicate.
    expect(find.byKey(const Key('splash-english-secondary')), findsNothing);
    expect(find.byKey(const Key('splash-english-frame')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('splash sky is pure white with roomy slogan gap', (tester) async {
    SplashView.languageCode = 'ar';
    await pumpSplash(
      tester,
      size: const Size(430, 932),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: SplashView(onFinished: () {}),
      ),
    );

    expect(SplashView.sky, const Color(0xFFFFFFFF));
    final sky = tester.widget<ColoredBox>(find.byKey(const Key('splash-sky')));
    expect(sky.color, const Color(0xFFFFFFFF));
    final bg = tester.widget<ColoredBox>(
      find.byKey(const Key('splash-background')),
    );
    expect(bg.color, const Color(0xFFFFFFFF));

    final swoosh = tester.getRect(find.byKey(const Key('splash-swoosh')));
    final slogan = tester.getRect(find.byKey(const Key('splash-slogan')));
    expect(
      slogan.top - swoosh.bottom,
      greaterThanOrEqualTo(SplashView.swooshToSloganGap - 0.5),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('splash duration completes at 4 seconds', (tester) async {
    SplashView.languageCode = 'en';
    var finished = false;
    await pumpSplash(
      tester,
      size: const Size(430, 932),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SplashView(onFinished: () => finished = true),
      ),
    );

    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 3500));
    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 600));
    expect(finished, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('orbit keeps constant size with no intro scale', (tester) async {
    SplashView.languageCode = 'en';
    await pumpSplash(
      tester,
      size: const Size(430, 932),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SplashView(onFinished: () {}),
      ),
    );

    // No Transform.scale drift intro — background is a plain ColoredBox.
    expect(find.byKey(const Key('splash-drift')), findsNothing);
    expect(find.byKey(const Key('splash-light')), findsOneWidget);
    expect(find.byKey(const Key('splash-background')), findsOneWidget);

    final first = tester.getSize(find.byKey(const Key('splash-light')));
    await tester.pump(const Duration(milliseconds: 500));
    final mid = tester.getSize(find.byKey(const Key('splash-light')));
    await tester.pump(const Duration(milliseconds: 1500));
    final later = tester.getSize(find.byKey(const Key('splash-light')));

    expect(mid, first);
    expect(later, first);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
