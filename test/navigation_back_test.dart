import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/presentation/listing_photo_viewer.dart';
import 'package:foursale_pro/features/ads/presentation/listing_detail_screen.dart';
import 'package:foursale_pro/features/categories/presentation/categories_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_hub_screen.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_image_card.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/features/home/presentation/home_screen.dart';
import 'package:foursale_pro/features/search/presentation/search_screen.dart';
import 'package:foursale_pro/shared/widgets/app_back_button.dart';

import 'helpers/pump_app.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder visibleBack() => find.byKey(AppBackButton.buttonKey).hitTestable();

/// Chip rows build only the visible chips, so scroll until [key] can be tapped.
Future<void> revealChip(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  final bars = find.byWidgetPredicate(
    (widget) =>
        widget is ListView && widget.scrollDirection == Axis.horizontal,
  );
  final width =
      tester.view.physicalSize.width / tester.view.devicePixelRatio;
  for (var attempt = 0; attempt < 40; attempt++) {
    expect(bars, findsWidgets);
    if (finder.evaluate().isNotEmpty) {
      final rect = tester.getRect(finder);
      if (rect.left >= 4 && rect.right <= width - 4) return;
      final delta = rect.left < 4 ? 200.0 : -200.0;
      await tester.drag(bars.last, Offset(delta, 0));
    } else {
      await tester.drag(bars.last, const Offset(-200, 0));
    }
    await tester.pump();
  }
  expect(finder, findsOneWidget);
}

void main() {
  testWidgets(
    'back returns through a category to home and keeps both screens',
    (tester) async {
      await pumpApp(tester);

      expect(visibleBack(), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);

      await tester.tap(navItem('Categories'));
      await tester.pumpAndSettle();
      final categories = tester.element(find.byType(CategoriesScreen));
      expect(visibleBack(), findsNothing);

      await tester.tap(find.text('Vehicles').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(CategoryHubScreen), findsOneWidget);
      expect(find.text('New Cars'), findsOneWidget);
      expect(visibleBack(), findsOneWidget);

      await tester.tap(visibleBack());
      await tester.pumpAndSettle();
      expect(find.byType(CategoryHubScreen), findsNothing);
      expect(tester.element(find.byType(CategoriesScreen)), same(categories));

      expect(visibleBack(), findsNothing);
      await tester.tap(navItem('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Vehicles').hitTestable(), findsOneWidget);
      expect(visibleBack(), findsNothing);
    },
  );

  testWidgets('search back reveals the same home screen', (tester) async {
    await pumpApp(tester);
    final home = tester.element(find.byType(HomeScreen));

    await tester.tap(find.text('Search cars, apartments, phones…'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(visibleBack(), findsOneWidget);

    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsNothing);
    expect(tester.element(find.byType(HomeScreen)), same(home));
  });

  testWidgets('chats and add ad return to home', (tester) async {
    await pumpApp(tester);

    await tester.tap(navItem('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('Chats').hitTestable(), findsWidgets);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.text('Vehicles').hitTestable(), findsOneWidget);

    await tester.tap(navItem('Add Ad'));
    await tester.pumpAndSettle();
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.text('Vehicles').hitTestable(), findsOneWidget);
    expect(visibleBack(), findsNothing);
  });

  testWidgets('Arabic back arrow follows the right-to-left direction', (
    tester,
  ) async {
    await pumpApp(tester, preferences: const {'app.locale': 'ar'});
    await tester.tap(navItem('الأقسام'));
    await tester.pumpAndSettle();
    expect(visibleBack(), findsNothing);
    await tester.tap(find.byKey(const Key('category-vehicles')));
    await tester.pumpAndSettle();

    final button = tester.element(visibleBack());
    expect(Directionality.of(button), TextDirection.rtl);
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: visibleBack(),
              matching: find.byIcon(Icons.arrow_back),
            ),
          )
          .icon!
          .matchTextDirection,
      isTrue,
    );
  });

  testWidgets('iOS edge swipe closes search', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pumpApp(tester);
      await tester.tap(find.text('Search cars, apartments, phones…'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);

      final gesture = await tester.startGesture(const Offset(4, 360));
      await gesture.moveBy(const Offset(500, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.byType(SearchScreen), findsNothing);
      expect(find.text('Vehicles').hitTestable(), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('fullscreen media back closes the viewer only', (tester) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(HomeScreen));
    Navigator.of(context).push(
      ListingPhotoViewer.route(
        slides: const [ListingSlide.image('https://example.test/a.jpg')],
        initialIndex: 0,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListingPhotoViewer), findsOneWidget);

    await tester.tap(find.byKey(const Key('listing-media-close')));
    await tester.pumpAndSettle();
    expect(find.byType(ListingPhotoViewer), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category back returns one level at a time', (tester) async {
    await pumpApp(tester, size: const Size(430, 2400));
    await tester.tap(navItem('Categories'));
    await tester.pumpAndSettle();
    final categoriesScroll = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(CategoriesScreen),
            matching: find.byType(Scrollable),
          ).first,
        )
        .position;
    categoriesScroll.jumpTo(180);
    await tester.pump();
    final categoriesOffset = categoriesScroll.pixels;

    await tester.tap(find.byKey(const Key('category-real-estate')));
    await tester.pumpAndSettle();
    final realEstate = tester.element(find.byType(CategoryHubScreen));
    expect(find.text('For Sale'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category-hub-real-estate-sale')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryChildGrid), findsOneWidget);
    expect(find.text('House'), findsWidgets);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CategoryHubScreen)), same(realEstate));
    expect(find.text('For Sale'), findsOneWidget);
    expect(find.text('For Rent'), findsOneWidget);

    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.byType(CategoryAdsScreen), findsNothing);
    expect(categoriesScroll.pixels, categoriesOffset);

    await tester.tap(find.byKey(const Key('category-electronics')));
    await tester.pumpAndSettle();
    final electronics = tester.element(find.byType(CategoryHubScreen));
    expect(find.byType(ChoiceChip), findsNothing);
    final otherCards = find.byWidgetPredicate(
      (widget) =>
          widget is CategoryImageCard &&
          (widget.slug == 'electronics-phones' ||
              widget.slug == 'electronics-computers' ||
              widget.slug == 'electronics-cameras' ||
              widget.slug == 'electronics-gaming'),
    );
    expect(otherCards, findsNWidgets(4));
    await tester.ensureVisible(
      find.byKey(const Key('category-hub-electronics-computer-accessories')),
    );
    await tester.tap(
      find.byKey(const Key('category-hub-electronics-computer-accessories')),
    );
    await tester.pumpAndSettle();
    final accessories = tester.element(find.byType(CategoryChildGrid));
    await tester.ensureVisible(
      find.byKey(const Key('category-hub-electronics-pc-ram')),
    );
    await tester.tap(find.byKey(const Key('category-hub-electronics-pc-ram')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryAdsScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('category-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Price: low to high').last);
    await tester.pumpAndSettle();
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CategoryChildGrid)), same(accessories));
    expect(
      find.byKey(const Key('category-hub-electronics-pc-ram')),
      findsOneWidget,
    );
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CategoryHubScreen)), same(electronics));
    expect(
      find.byKey(const Key('category-hub-electronics-computer-accessories')),
      findsOneWidget,
    );

    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-vehicles')));
    await tester.pumpAndSettle();
    final vehicles = tester.element(find.byType(CategoryHubScreen));
    await tester.tap(find.byKey(const Key('category-hub-vehicles-used-cars')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryAdsScreen), findsOneWidget);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CategoryHubScreen)), same(vehicles));
    expect(find.text('Used Cars'), findsWidgets);

    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-agriculture')));
    await tester.pumpAndSettle();
    final agriculture = tester.element(find.byType(CategoryHubScreen));
    await tester.ensureVisible(
      find.byKey(const Key('category-hub-agriculture-nurseries')),
    );
    await tester.tap(find.byKey(const Key('category-hub-agriculture-nurseries')));
    await tester.pumpAndSettle();
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CategoryHubScreen)), same(agriculture));

    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('category-fashion-family')));
    await tester.tap(find.byKey(const Key('category-fashion-family')));
    await tester.pumpAndSettle();
    final fashion = tester.element(find.byType(CategoryHubScreen));
    await tester.tap(find.byKey(const Key('category-hub-fashion-men')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('category-hub-fashion-dishdasha')),
    );
    await tester.tap(find.byKey(const Key('category-hub-fashion-dishdasha')));
    await tester.pumpAndSettle();
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-hub-fashion-dishdasha')), findsOneWidget);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CategoryHubScreen)), same(fashion));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a direct category link backs up to its parent', (tester) async {
    await pumpApp(
      tester,
      size: const Size(430, 900),
      initialLocation: AppRoutes.category('real-estate-sale-house'),
    );
    expect(find.text('House'), findsWidgets);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.text('For Sale'), findsWidgets);
    expect(find.text('House'), findsWidgets);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.text('For Sale'), findsOneWidget);
    expect(find.text('For Rent'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CategoriesScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS swipe backs out of a subcategory', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pumpApp(tester, size: const Size(430, 1200));
      await tester.tap(navItem('Categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-real-estate')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-hub-real-estate-sale')));
      await tester.pumpAndSettle();
      expect(find.text('House'), findsWidgets);

      final gesture = await tester.startGesture(const Offset(2, 180));
      await tester.pump(const Duration(milliseconds: 50));
      for (var step = 0; step < 20; step++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('For Sale'), findsOneWidget);
      expect(find.text('For Rent'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android system back leaves a subcategory for its parent', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(430, 1200));
    await tester.tap(navItem('Categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-real-estate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-real-estate-sale')));
    await tester.pumpAndSettle();
    expect(find.text('House'), findsWidgets);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('For Sale'), findsOneWidget);
    expect(find.text('For Rent'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('listing back returns to the category that opened it', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(430, 1200));
    await tester.tap(navItem('Categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-real-estate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-real-estate-sale')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-real-estate-sale-house')));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(CategoryAdsScreen));
    GoRouter.of(context).push(AppRoutes.listingPath('listing-1'));
    await tester.pumpAndSettle();
    expect(find.byType(ListingDetailScreen), findsOneWidget);
    await tester.tap(visibleBack());
    await tester.pumpAndSettle();
    expect(find.byType(ListingDetailScreen), findsNothing);
    expect(find.byType(CategoryAdsScreen), findsOneWidget);
    expect(find.text('House'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
