import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/advertising_banner_section.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/domain/category_hub.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_hub_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/dedicated_category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/generated_category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/manufacturer_origin_section.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  test('every hub tile points at a real subcategory and a real photograph', () {
    final slugs = AdSubcategory.values.map((item) => item.slug).toSet();
    for (final category in AdCategory.values) {
      final tiles = categoryHubTiles(category);
      if (tiles.isEmpty) continue;
      for (final tile in tiles) {
        expect(slugs, contains(tile.slug));
        expect(
          categoryPhotoAsset(tile.imageSlug),
          isNotNull,
          reason: tile.slug,
        );
      }
    }
    expect(
      categoryHubTiles(
        AdCategory.vehicles,
      ).where((tile) => tile.featured).map((tile) => tile.slug),
      ['vehicles-new-cars', 'vehicles-used-cars'],
    );
    expect(
      categoryHubTiles(AdCategory.vehicles).map((tile) => tile.slug),
      isNot(contains('vehicles-cars')),
    );
    expect(
      AdSubcategory.values.map((item) => item.slug),
      contains('vehicles-cars'),
    );
    for (final slug in vehicleGroupsWithoutOwnPhoto) {
      final asset = categoryPhotoAsset(slug);
      if (generatedCategoryPhotoSlugs.contains(slug)) {
        expect(asset, 'assets/categories/$slug.png', reason: slug);
      } else if (dedicatedCategoryPhotoSlugs.contains(slug)) {
        expect(asset, 'assets/categories/$slug.jpg', reason: slug);
      } else {
        expect(asset, isNull, reason: slug);
      }
    }
  });

  test('the vehicle group migration does not rewrite listings', () {
    final sql = File(
      'supabase/migrations/20261111060000_vehicle_category_groups.sql',
    ).readAsStringSync().toLowerCase();
    expect(sql, contains('vehicles-new-cars'));
    expect(sql, contains('vehicles-services-other'));
    expect(sql, contains('on conflict (slug) do nothing'));
    expect(sql, contains('vehicles-boats'));
    expect(sql, contains('vehicles-parts'));
    expect(sql.contains('category.slug not in'), isFalse);
    expect(sql.contains('update public.listings'), isFalse);
    expect(sql.contains('listing_public_number_seq'), isFalse);
    expect(sql.contains('search_listings'), isFalse);
  });

  testWidgets('every main category opens an image hub', (tester) async {
    await pumpApp(
      tester,
      size: const Size(900, 844),
      initialLocation: AppRoutes.categories,
    );
    await tester.tap(find.byKey(const Key('category-real-estate')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryHubScreen), findsOneWidget);
    expect(find.byType(CategoryAdsScreen), findsNothing);
    expect(find.byKey(const Key('subcategory-all')), findsNothing);
    expect(find.text('For Sale'), findsOneWidget);
    expect(find.text('For Rent'), findsOneWidget);
    expect(find.text('For Exchange'), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-heading')), findsNothing);
    expect(find.byType(AdvertisingBannerSection), findsNothing);

    await tester.tap(find.byKey(const Key('category-hub-real-estate-sale')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryChildGrid), findsOneWidget);
    expect(find.text('House'), findsWidgets);
    expect(find.text('Apartment'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vehicles shows featured cars, origins, and no slider', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(390, 844),
      initialLocation: AppRoutes.category(AdCategory.vehicles.slug),
    );

    expect(find.byType(AdvertisingBannerSection), findsNothing);
    expect(find.byKey(const Key('vehicle-origin-heading')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-us')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-cn')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-jp')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-de')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-europe')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-kr')), findsOneWidget);
    expect(find.text('South Korea'), findsOneWidget);
    expect(find.text('New Cars'), findsOneWidget);
    expect(find.text('Used Cars'), findsOneWidget);
    expect(find.text('Cars'), findsOneWidget);
    expect(find.byKey(const Key('cars-section-dealerships')), findsOneWidget);
    expect(find.byKey(const Key('cars-section-agencies')), findsOneWidget);
    expect(find.text('Jet Skis'), findsOneWidget);
    expect(find.text('Spare Parts'), findsOneWidget);
    final featured = tester.getSize(
      find.byKey(const Key('category-hub-vehicles-new-cars')),
    );
    final compact = tester.getSize(
      find.byKey(const Key('category-hub-vehicles-motorcycles')),
    );
    expect(featured.width, greaterThan(compact.width * 1.5));
    expect(featured.height, closeTo(featured.width / 1.35, 2));
    expect(compact.width, closeTo(compact.height, 1));
    final featuredTop = tester
        .getTopLeft(find.byKey(const Key('category-hub-vehicles-new-cars')))
        .dy;
    final originTop = tester
        .getTopLeft(find.byKey(const Key('vehicle-origin-heading')))
        .dy;
    final compactTop = tester
        .getTopLeft(find.byKey(const Key('category-hub-vehicles-motorcycles')))
        .dy;
    expect(featuredTop, lessThan(originTop));
    expect(originTop, lessThan(compactTop));
    _expectFlagSpacing(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home keeps the slider and does not show manufacturer origins', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 844));

    expect(find.byType(AdvertisingBannerSection), findsOneWidget);
    expect(find.byKey(const Key('vehicle-origin-heading')), findsNothing);
    expect(find.byKey(const Key('vehicle-origin-us')), findsNothing);
    final slider = tester.getTopLeft(find.byType(AdvertisingBannerSection)).dy;
    final recommended = tester.getTopLeft(find.text('Vehicles')).dy;
    expect(slider, lessThan(recommended));
  });

  testWidgets('a flag opens the vehicle feed without the advertising slider', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(390, 844),
      initialLocation: AppRoutes.category(AdCategory.vehicles.slug),
    );
    await tester.tap(find.byKey(const Key('vehicle-origin-de')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('active-origin-de')), findsOneWidget);
    expect(find.byType(AdvertisingBannerSection), findsNothing);
    expect(find.text('Germany'), findsWidgets);
    expect(find.byKey(const Key('vehicle-origin-empty')), findsOneWidget);
  });

  testWidgets('Arabic vehicle origins stay on one row in the dark theme', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(320, 700),
      preferences: const {'app.locale': 'ar', 'app.theme': 'dark'},
      initialLocation: AppRoutes.category(AdCategory.vehicles.slug),
    );
    expect(find.text('تصفح حسب بلد المنشأ'), findsOneWidget);
    expect(find.text('أوروبا'), findsOneWidget);
    expect(find.text('كوريا الجنوبية'), findsOneWidget);
    expect(find.byType(AdvertisingBannerSection), findsNothing);
    _expectFlagSpacing(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('six flags keep a gap and scroll on a small iPhone', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(320, 568),
      initialLocation: AppRoutes.category(AdCategory.vehicles.slug),
    );
    _expectFlagSpacing(tester);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(const Key('vehicle-origin-flags')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    await tester.scrollUntilVisible(
      find.byKey(const Key('vehicle-origin-kr')),
      48,
      scrollable: find.descendant(
        of: find.byKey(const Key('vehicle-origin-flags')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.byKey(const Key('vehicle-origin-kr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('active-origin-kr')), findsOneWidget);
    expect(find.text('South Korea'), findsWidgets);
    expect(find.byType(AdvertisingBannerSection), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a car condition feed hides other conditions', (tester) async {
    await pumpApp(
      tester,
      size: const Size(390, 844),
      adsRepository: _ConditionAds(),
      initialLocation: AppRoutes.vehicleFeed(
        subcategory: 'vehicles-new-cars',
        condition: 'new',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New Camry'), findsOneWidget);
    expect(find.text('Used Patrol'), findsNothing);
  });
}

const _originCodes = ['us', 'cn', 'jp', 'de', 'europe', 'kr'];

void _expectFlagSpacing(WidgetTester tester) {
  final rects = [
    for (final code in _originCodes)
      tester.getRect(find.byKey(Key('vehicle-origin-circle-$code'))),
  ];
  for (final rect in rects) {
    expect(rect.width, ManufacturerOriginSection.flagSize);
    expect(rect.height, rect.width);
    expect((rect.top - rects.first.top).abs(), lessThan(1));
  }
  final ordered = [...rects]..sort((a, b) => a.left.compareTo(b.left));
  for (var index = 0; index < ordered.length - 1; index++) {
    final gap = ordered[index + 1].left - ordered[index].right;
    expect(gap, inInclusiveRange(12, 16));
  }
  for (final code in _originCodes) {
    final circle = tester.getRect(
      find.byKey(Key('vehicle-origin-circle-$code')),
    );
    final label = tester.getRect(find.byKey(Key('vehicle-origin-label-$code')));
    expect((label.center.dx - circle.center.dx).abs(), lessThan(1));
  }
}

class _ConditionAds implements AdsRepository {
  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async {
    return [
      Ad(
        id: 'new-camry',
        title: 'New Camry',
        price: 9000,
        currency: 'KWD',
        cityEn: 'Kuwait',
        cityAr: 'الكويت',
        category: AdCategory.vehicles,
        condition: 'new',
        createdAt: DateTime.utc(2026, 6, 2),
      ),
      Ad(
        id: 'used-patrol',
        title: 'Used Patrol',
        price: 4000,
        currency: 'KWD',
        cityEn: 'Hawalli',
        cityAr: 'حولي',
        category: AdCategory.vehicles,
        condition: 'used',
        createdAt: DateTime.utc(2026, 6, 1),
      ),
    ];
  }

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => const [];

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => const [];

  @override
  Future<List<Ad>> search(String query) async => const [];

  @override
  Future<Ad?> fetchById(String id) async => null;

  @override
  Future<void> startChat(String listingId) async {}
}
