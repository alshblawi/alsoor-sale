import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/add_ad/presentation/add_ad_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/home/presentation/home_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/routing/category_back.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets(
    'a category opened above a root page does not reuse the shell page key',
    (tester) async {
      await pumpApp(tester);
      final context = tester.element(find.byType(HomeScreen));
      final router = GoRouter.of(context);

      router.push(AppRoutes.carBusinesses('rentals'));
      await tester.pumpAndSettle();

      final opened = pushCategoryLevel(
        context,
        AppRoutes.categoryFeed('vehicles', subcategory: 'vehicles-rentals'),
      );
      expect(opened, isTrue);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CategoryAdsScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      final back = find.byKey(const Key('app-back'));
      expect(back, findsWidgets);
      await tester.tap(back.last);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CategoryAdsScreen), findsNothing);
      expect(find.byKey(const Key('car-business-search')), findsOneWidget);
    },
  );

  testWidgets('adding a car from a root page does not reuse the shell page key', (
    tester,
  ) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(HomeScreen));
    final router = GoRouter.of(context);

    router.push(AppRoutes.carBusinessManage);
    await tester.pumpAndSettle();
    pushWithoutShellKeyClash(router, AppRoutes.addAd);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AddAdScreen), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
