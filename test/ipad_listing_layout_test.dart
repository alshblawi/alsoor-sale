import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/data/banner_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/listing_grid.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_image_card.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const portrait = Size(834, 1194);
  const landscape = Size(1194, 834);
  const phone = Size(390, 844);

  final ads = _LayoutAds()
    ..ads = [
      Ad(
        id: 'layout-1',
        title: 'شقة واسعة للبيع في ضاحية عبدالله السالم مع موقف',
        price: 189000,
        currency: 'KWD',
        cityEn: 'Kuwait City',
        cityAr: 'مدينة الكويت',
        category: AdCategory.realEstate,
        createdAt: DateTime.utc(2026, 6, 1),
        sold: true,
      ),
      Ad(
        id: 'layout-2',
        title: 'Blue Camry',
        price: 1500,
        currency: 'KWD',
        cityEn: 'Hawalli',
        cityAr: 'حولي',
        category: AdCategory.vehicles,
        createdAt: DateTime.utc(2026, 5, 1),
      ),
    ];

  testWidgets(
    'categories show the banner above the grid without a back button',
    (tester) async {
      await pumpApp(
        tester,
        size: phone,
        initialLocation: AppRoutes.categories,
        bannerRepository: const _LayoutBanner(count: 2),
      );
      final banner = find.byKey(const Key('advertising-frame'));
      final firstCategory = find.byKey(const Key('category-vehicles'));
      final dots = find.byKey(const Key('advertising-dot-0'));
      expect(banner, findsOneWidget);
      expect(
        tester.getTopLeft(firstCategory).dy - tester.getBottomLeft(dots).dy,
        closeTo(8, 1),
      );
      final grid = find.descendant(
        of: find.byType(CategoryImageGrid),
        matching: find.byType(Wrap),
      );
      expect(tester.widget<Wrap>(grid.first).runSpacing, 8);
      expect(find.byType(AppBar), findsNothing);
    },
  );

  testWidgets('iPad portrait lays out every category without overflow', (
    tester,
  ) async {
    for (final category in AdCategory.values) {
      await pumpApp(
        tester,
        size: portrait,
        adsRepository: ads,
        initialLocation: AppRoutes.categoryFeed(category.slug),
      );
      expect(find.byType(CategoryAdsScreen), findsOneWidget);
      expect(find.byKey(const Key('listing-list-view')), findsOneWidget);
      expect(find.byKey(const Key('sold-ribbon')), findsWidgets);
      expect(tester.takeException(), isNull);

      final card = tester.getSize(find.byType(AdCard).first);
      expect(card.width, greaterThan(portrait.width * .85));
      expect(card.height, lessThan(card.width / 2));
    }
  });

  testWidgets('iPad landscape category cards stack vertically', (tester) async {
    await pumpApp(
      tester,
      size: landscape,
      adsRepository: ads,
      initialLocation: AppRoutes.categoryFeed(AdCategory.realEstate.slug),
    );
    expect(find.byKey(const Key('listing-list-view')), findsOneWidget);
    expect(tester.takeException(), isNull);

    final first = tester.getRect(find.byType(AdCard).at(0));
    final second = tester.getRect(find.byType(AdCard).at(1));
    expect(first.height, closeTo(second.height, 1));
    expect(first.left, closeTo(second.left, 1));
    expect(second.top - first.bottom, closeTo(4, 0.5));
  });

  testWidgets('iPad home centers a compact banner and a fitted grid', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: landscape,
      adsRepository: ads,
      bannerRepository: const _LayoutBanner(),
    );
    expect(find.byKey(const Key('recommended-peek')), findsNothing);
    expect(find.byKey(const Key('tablet-recommended')), findsNothing);
    expect(find.byKey(const Key('home-carousel-vehicles')), findsOneWidget);
    expect(find.text('69663320'), findsNothing);
    expect(tester.takeException(), isNull);

    final banner = tester.getSize(find.byKey(const Key('advertising-frame')));
    expect(banner.width, lessThanOrEqualTo(540));
    expect(banner.height, lessThanOrEqualTo(197));
    expect(banner.width / banner.height, closeTo(2.76, 0.05));

    final row = tester.getRect(find.byKey(const Key('home-carousel-vehicles')));
    final screen = tester.getRect(find.byType(Scaffold).first);
    expect((row.center.dx - screen.center.dx).abs(), lessThan(24));

    await tester.tap(find.text('Search cars, apartments, phones…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Camry');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tablet-listing-grid')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone defaults to rows and can switch to the grid', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: phone,
      adsRepository: ads,
      initialLocation: AppRoutes.vehicleFeed(),
    );
    expect(find.byKey(const Key('listing-list-view')), findsOneWidget);
    final row = tester.getRect(find.byType(AdCard).first);
    final photo = tester.getRect(
      find.byKey(const Key('listing-card-photo-clip')).first,
    );
    expect(row.left, closeTo(8, 0.5));
    expect(phone.width - row.right, closeTo(8, 0.5));
    expect(row.height, greaterThanOrEqualTo(134));
    expect(photo.width, inInclusiveRange(row.width * .33, row.width * .38));
    expect(photo.top - row.top, closeTo(4, 0.5));
    expect(row.bottom - photo.bottom, closeTo(4, 0.5));
    await tester.tap(find.byKey(const Key('listing-view-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('phone-listing-grid')), findsOneWidget);
    expect(find.byKey(const Key('tablet-listing-grid')), findsNothing);
    expect(
      tester.getSize(find.byType(AdCard).first).height,
      closeTo(AdaptiveListingGrid.phoneMainAxisExtent, 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone banner stays full width', (tester) async {
    await pumpApp(
      tester,
      size: phone,
      adsRepository: ads,
      bannerRepository: const _LayoutBanner(),
    );
    final banner = tester.getSize(find.byKey(const Key('advertising-frame')));
    expect(banner.width, greaterThan(300));
    expect(banner.width / banner.height, closeTo(2.76, 0.05));
    expect(find.byKey(const Key('home-carousel-vehicles')), findsOneWidget);
    expect(find.text('69663320'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category columns adapt to the available width', (tester) async {
    const first = Key('first category');
    const third = Key('third category');
    for (final width in [280.0, 350.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: width,
              child: const CategoryImageGrid(
                children: [
                  SizedBox(key: first, height: 60),
                  SizedBox(height: 60),
                  SizedBox(key: third, height: 60),
                ],
              ),
            ),
          ),
        ),
      );
      final firstTop = tester.getTopLeft(find.byKey(first)).dy;
      final thirdTop = tester.getTopLeft(find.byKey(third)).dy;
      expect(thirdTop, width < 320 ? greaterThan(firstTop) : firstTop);
    }
  });

  testWidgets('Arabic and English cards fit an iPad at a larger text scale', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(
      () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    for (final locale in const ['ar', 'en']) {
      await pumpApp(
        tester,
        size: portrait,
        preferences: {'app.locale': locale},
        adsRepository: ads,
        initialLocation: AppRoutes.categoryFeed(AdCategory.realEstate.slug),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(AdCard), findsWidgets);
    }
  });
}

class _LayoutAds implements AdsRepository {
  List<Ad> ads = const [];

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => ads;

  @override
  Future<List<Ad>> search(String query) async => ads;

  @override
  Future<Ad?> fetchById(String id) async {
    for (final ad in ads) {
      if (ad.id == id) return ad;
    }
    return null;
  }

  @override
  Future<void> startChat(String listingId) async {}
}

class _LayoutBanner implements BannerRepository {
  const _LayoutBanner({this.count = 1});

  final int count;

  @override
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  }) async => [
    for (var i = 0; i < count; i++)
      HomeBanner(
        id: 'layout-banner-$i',
        imageUrl: 'https://example.com/banner.png',
        linkType: 'none',
      ),
  ];

  @override
  Stream<void> watchHome() => const Stream.empty();

  @override
  Future<void> recordClick(String id) async {}
}
