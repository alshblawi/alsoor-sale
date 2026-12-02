import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';

void main() {
  const sizes = <String, Size>{
    'se': Size(320, 568),
    'pro': Size(390, 844),
    'pro-max': Size(430, 932),
    'landscape': Size(844, 390),
  };

  for (final locale in ['en', 'ar']) {
    for (final dark in [false, true]) {
      for (final entry in sizes.entries) {
        testWidgets(
          'main screens fit ${entry.key} $locale ${dark ? 'dark' : 'light'}',
          (tester) async {
            await pumpApp(
              tester,
              size: entry.value,
              preferences: {
                'app.locale': locale,
                'app.theme': dark
                    ? AppThemeSetting.dark.name
                    : AppThemeSetting.light.name,
              },
            );
            expect(tester.takeException(), isNull);
            _expectLabelsFit(tester);

            final router = GoRouter.of(
              tester.element(find.byType(NavigationBar)),
            );
            for (final path in [
              AppRoutes.categories,
              AppRoutes.addAd,
              AppRoutes.chats,
              AppRoutes.profile,
              AppRoutes.search,
              AppRoutes.menu,
              AppRoutes.privacy,
              AppRoutes.terms,
              AppRoutes.menuSettings,
              AppRoutes.home,
            ]) {
              router.go(path);
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 400));
              expect(tester.takeException(), isNull, reason: path);
              if (find.byType(NavigationBar).evaluate().isNotEmpty) {
                final nav = tester.getRect(find.byType(NavigationBar));
                expect(nav.bottom, lessThanOrEqualTo(entry.value.height + 0.5));
                expect(nav.top, greaterThan(0));
                _expectLabelsFit(tester);
              }
            }
          },
        );
      }
    }
  }
}

void _expectLabelsFit(WidgetTester tester) {
  final nav = tester.getRect(find.byType(NavigationBar));
  final inset = MediaQuery.paddingOf(
    tester.element(find.byType(NavigationBar)),
  ).bottom;
  final contentBottom = nav.bottom - inset;
  final labels = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.byType(Text),
  );
  for (final element in labels.evaluate()) {
    final paragraph = element.renderObject;
    if (paragraph is RenderParagraph) {
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: paragraph.text.toPlainText(),
      );
    }
    final box = tester.getRect(find.byWidget(element.widget));
    expect(box.left, greaterThanOrEqualTo(-0.5));
    expect(
      box.right,
      lessThanOrEqualTo(
        tester.view.physicalSize.width / tester.view.devicePixelRatio + 0.5,
      ),
    );
    expect(box.top, greaterThanOrEqualTo(nav.top - 0.5));
    expect(box.bottom, lessThanOrEqualTo(contentBottom + 0.5));
  }
}
