import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/widgets/sidebar_menu_icon.dart';

import 'helpers/pump_app.dart';

/// Golden captures for rounded sidebar tiles across locales and themes.
/// Sim taps for the open drawer are flaky (notification overlay); goldens are
/// the reliable evidence path.
void main() {
  for (final locale in ['ar', 'en']) {
    for (final theme in ['light', 'dark']) {
      testWidgets('menu golden $locale $theme', (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await pumpApp(
          tester,
          preferences: {
            'app.locale': locale,
            'app.theme': theme,
          },
          initialLocation: AppRoutes.menu,
          size: const Size(430, 932),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(SidebarMenuIcon), findsWidgets);
        expect(SidebarMenuIcon.cornerRadius, 13);

        final clip = tester.widget<ClipRRect>(find.byType(ClipRRect).first);
        expect(
          clip.borderRadius,
          BorderRadius.circular(SidebarMenuIcon.cornerRadius),
        );

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/sidebar_${locale}_$theme.png'),
        );
      });
    }
  }
}
