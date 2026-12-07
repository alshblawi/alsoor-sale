import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/home/presentation/home_screen.dart';
import 'package:foursale_pro/shared/widgets/brand_wordmark.dart';

import 'helpers/pump_app.dart';

void main() {
  ScrollPosition positionOf(WidgetTester tester) {
    final scrollable = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(Scrollable),
    );
    final states = tester.stateList<ScrollableState>(scrollable);
    return states
        .firstWhere((state) => state.position.axis == Axis.vertical)
        .position;
  }

  testWidgets('the fortress title is larger and stays clear of the buttons', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(440, 956));

    final mark = tester.getRect(find.byKey(const Key('home-wordmark')));
    final theme = tester.getRect(find.byKey(const Key('home-theme')));
    final menu = tester.getRect(find.byKey(const Key('home-menu')));
    expect(find.byKey(const Key('home-language')), findsNothing);
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('home-wordmark')),
        matching: find.byType(Text),
      ),
    );
    expect(title.data, 'ALSOOR | السور');
    expect(title.textDirection, TextDirection.ltr);
    expect(title.maxLines, 1);
    expect(title.softWrap, isFalse);
    expect(title.style?.fontSize, 34);
    expect(title.style?.fontWeight, FontWeight.w900);
    expect(mark.center.dx - 440 / 2, closeTo(0, 0.5));
    expect(mark.left, greaterThan(theme.right));
    expect(mark.right, lessThan(menu.left));
    expect(mark.height, inInclusiveRange(14, 40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the title stays inside a small iPhone', (tester) async {
    await pumpApp(
      tester,
      size: const Size(320, 568),
      preferences: const {'app.locale': 'ar'},
    );
    expect(tester.takeException(), isNull);
    final mark = tester.getRect(find.byKey(const Key('home-wordmark')));
    final theme = tester.getRect(find.byKey(const Key('home-theme')));
    final menu = tester.getRect(find.byKey(const Key('home-menu')));
    expect(find.byKey(const Key('home-language')), findsNothing);
    expect(mark.center.dx - 320 / 2, closeTo(0, 0.5));
    expect(mark.left, greaterThan(theme.right - 1));
    expect(mark.right, lessThan(menu.left + 1));
    expect(mark.width, lessThanOrEqualTo(320));
    final title = tester.widget<Text>(find.text('ALSOOR | السور'));
    expect(title.textDirection, TextDirection.ltr);
  });

  testWidgets('dark mode keeps the title light', (tester) async {
    await pumpApp(tester, preferences: const {'app.theme': 'dark'});
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('home-wordmark')),
        matching: find.byType(Text),
      ),
    );
    expect(title.data, 'ALSOOR | السور');
    expect(title.style?.color, const Color(0xFFFFFFFF));
    expect(
      Theme.of(tester.element(find.byType(BrandWordmark))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('landscape header and navigation avoid the screen cutout', (
    tester,
  ) async {
    const size = Size(844, 390);
    const padding = FakeViewPadding(left: 150, right: 90, bottom: 60);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, size: size, preferences: const {'app.locale': 'ar'});

    final theme = tester.getRect(find.byKey(const Key('home-theme')));
    final menu = tester.getRect(find.byKey(const Key('home-menu')));
    final title = tester.getRect(find.byKey(const Key('home-wordmark')));
    final navigation = tester.getRect(find.byType(NavigationBar));
    expect(theme.left, greaterThanOrEqualTo(50));
    expect(menu.right, lessThanOrEqualTo(size.width - 30));
    expect(title.left, greaterThan(theme.right));
    expect(title.right, lessThan(menu.left));
    expect(navigation.left, greaterThanOrEqualTo(62));
    expect(navigation.right, lessThanOrEqualTo(size.width - 42));
    expect(navigation.bottom, lessThanOrEqualTo(size.height - 28));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long pull stretches and springs back', (tester) async {
    await pumpApp(tester, size: const Size(440, 956));
    final position = positionOf(tester);
    expect(position.pixels, 0);

    final center = tester.getCenter(find.byKey(const Key('home-wordmark')));
    final gesture = await tester.startGesture(center);
    for (var step = 0; step < 8; step++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(
      position.pixels,
      lessThan(-24),
      reason: 'finger pull from $center left pixels at ${position.pixels}',
    );
    await gesture.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(position.pixels, closeTo(0, 0.8));
  });

  testWidgets('repeated pulls return home', (tester) async {
    await pumpApp(tester, size: const Size(440, 956));
    final position = positionOf(tester);
    final center = tester.getCenter(find.byKey(const Key('home-wordmark')));
    for (var pull = 0; pull < 3; pull++) {
      final gesture = await tester.startGesture(center);
      for (var step = 0; step < 6; step++) {
        await gesture.moveBy(const Offset(0, 50));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(position.pixels, lessThan(-20));
      await gesture.up();
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(position.pixels, closeTo(0, 0.8));
    }
  });

  testWidgets('a fast downward fling springs back', (tester) async {
    await pumpApp(tester, size: const Size(440, 956));
    final position = positionOf(tester);
    await tester.flingFrom(
      tester.getCenter(find.byKey(const Key('home-wordmark'))),
      const Offset(0, 500),
      4000,
    );
    var lowest = position.pixels;
    for (var frame = 0; frame < 45; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (position.pixels < lowest) lowest = position.pixels;
    }
    expect(lowest, lessThan(-10));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(position.pixels, closeTo(0, 0.8));
  });
}
