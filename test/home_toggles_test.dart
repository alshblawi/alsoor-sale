import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/widgets/section_header.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('home keeps appearance on the left and menu on the right', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar', 'app.theme': 'light'},
      size: const Size(390, 700),
    );

    final theme = tester.getTopLeft(find.byKey(const Key('home-theme')));
    final menu = tester.getTopLeft(find.byKey(const Key('home-menu')));
    expect(find.byKey(const Key('home-language')), findsNothing);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);
    expect(theme.dx, lessThan(menu.dx));

    await tester.tap(find.byKey(const Key('home-theme')));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.byKey(const Key('home-theme'))), theme);
    expect(tester.getTopLeft(find.byKey(const Key('home-menu'))), menu);
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byKey(const Key('home-theme')))).brightness,
      Brightness.dark,
    );
    expect(find.text('المركبات'), findsOneWidget);
    final gap = tester.widget<Padding>(find.byKey(const Key('home-vehicles-gap')));
    expect(gap.padding, const EdgeInsets.only(top: homeSectionBreak));
    expect(homeSectionBreak, 32);
    expect(homeHeadingToCards, 16);
  });

  testWidgets('settings still switches appearance', (tester) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.menuSettings,
      size: const Size(390, 800),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('language-selector')), findsOneWidget);
    expect(find.byKey(const Key('theme-selector')), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(
        tester.element(find.byKey(const Key('theme-selector'))),
      ).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('language-selector'))),
      ),
      TextDirection.rtl,
    );
  });
}
