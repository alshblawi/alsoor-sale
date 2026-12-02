import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/splash/presentation/splash_view.dart';

void main() {
  testWidgets('splash titles stay fully on one line across iPhone sizes', (
    tester,
  ) async {
    const sizes = <Size>[
      Size(320, 568),
      Size(375, 667),
      Size(390, 844),
      Size(402, 874),
      Size(430, 932),
      Size(440, 956),
    ];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in sizes) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      await tester.pumpWidget(
        Directionality(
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

      await tester.pump(const Duration(milliseconds: 2000));
      expect(
        tester.widget<Opacity>(find.byKey(const Key('splash-name-en'))).opacity,
        1,
        reason: '$size',
      );
      expect(
        tester.widget<Opacity>(find.byKey(const Key('splash-name-ar'))).opacity,
        0,
        reason: '$size',
      );
      expect(tester.takeException(), isNull, reason: '$size english');
    }
  });
}
