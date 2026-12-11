import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/layout/liquid_glass_nav_bar.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';

Finder _navLabel(String label) => find.descendant(
  of: find.byType(NavigationBar),
  matching: find.text(label),
);

void main() {
  testWidgets('liquid glass nav shows capsule and keeps five tabs', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(430, 932));

    expect(find.byKey(LiquidGlassNavBar.barKey), findsOneWidget);
    expect(find.byKey(LiquidGlassNavBar.capsuleKey), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);

    for (final label in [
      'Home',
      'Categories',
      'Add Ad',
      'Chats',
      'Profile',
    ]) {
      expect(_navLabel(label), findsOneWidget);
    }

    final homeCapsule = tester.getRect(find.byKey(LiquidGlassNavBar.capsuleKey));
    await tester.tap(_navLabel('Categories'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final categoriesCapsule = tester.getRect(
      find.byKey(LiquidGlassNavBar.capsuleKey),
    );
    expect(categoriesCapsule.center.dx, isNot(closeTo(homeCapsule.center.dx, 8)));

    final router = GoRouter.of(tester.element(find.byType(NavigationBar)));
    expect(router.state.uri.path, AppRoutes.categories);
  });

  testWidgets('liquid glass capsule moves under RTL order', (tester) async {
    await pumpApp(
      tester,
      size: const Size(430, 932),
      preferences: const {'app.locale': 'ar'},
    );

    expect(find.byKey(LiquidGlassNavBar.capsuleKey), findsOneWidget);
    final first = tester.getRect(find.byKey(LiquidGlassNavBar.capsuleKey));

    await tester.tap(_navLabel('حسابي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final profile = tester.getRect(find.byKey(LiquidGlassNavBar.capsuleKey));

    // RTL paints index 0 on the trailing (right) edge, so Profile (index 4)
    // lands on the leading (left) edge — a smaller dx.
    expect(profile.center.dx, lessThan(first.center.dx));
  });

  testWidgets('liquid glass nav remains readable in dark mode', (tester) async {
    await pumpApp(
      tester,
      size: const Size(430, 932),
      preferences: const {'app.theme_mode': 'dark'},
    );

    expect(find.byKey(LiquidGlassNavBar.barKey), findsOneWidget);
    final bar = tester.widget<Padding>(find.byKey(LiquidGlassNavBar.barKey));
    expect(bar.padding.horizontal, greaterThan(0));
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
