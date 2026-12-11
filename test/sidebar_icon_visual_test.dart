import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/widgets/sidebar_menu_icon.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('home menu shows eleven custom tile icons', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar', 'app.theme_mode': 'light'},
      initialLocation: AppRoutes.menu,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SidebarMenuIcon), findsNWidgets(11));
    expect(find.byKey(const Key('menu-about')), findsOneWidget);
    expect(find.byKey(const Key('menu-find-it')), findsOneWidget);
    expect(find.byKey(const Key('menu-web-qr')), findsOneWidget);
    expect(find.byKey(const Key('menu-support')), findsOneWidget);
    expect(find.byKey(const Key('menu-live-support')), findsOneWidget);
    expect(find.byKey(const Key('menu-contact-administration')), findsOneWidget);
    expect(find.byKey(const Key('menu-add-dealership')), findsOneWidget);
    expect(find.byKey(const Key('menu-add-agency')), findsOneWidget);
    expect(find.byKey(const Key('menu-add-rental')), findsOneWidget);
    expect(find.byKey(const Key('menu-terms')), findsOneWidget);
    expect(find.byKey(const Key('menu-privacy')), findsOneWidget);
  });

  testWidgets('sidebar icons paint on a dark surface', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(400, 200)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: Color(0xFF121212),
            child: Row(
              children: [
                SidebarMenuIcon('about', size: 40),
                SidebarMenuIcon('privacy', size: 40),
                SidebarMenuIcon('find-it', size: 40),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SidebarMenuIcon), findsNWidgets(3));
  });

  testWidgets('sidebar icons use shared 13px rounded clip', (tester) async {
    expect(SidebarMenuIcon.cornerRadius, 13);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(200, 80)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SidebarMenuIcon('about', size: 40),
        ),
      ),
    );
    await tester.pump();

    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(clip.borderRadius, BorderRadius.circular(SidebarMenuIcon.cornerRadius));
    expect(clip.clipBehavior, Clip.antiAlias);
  });
}
