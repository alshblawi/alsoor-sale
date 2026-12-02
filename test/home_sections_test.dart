import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/domain/ad_page.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/home/application/home_sections.dart';

import 'helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loaded homepage cards survive an empty refresh', () {
    final current = [_listing('1', 'One', AdCategory.electronics)];
    expect(retainHomeAds(current, const []), same(current));
    expect(retainHomeAds(const [], const []), isEmpty);
    final next = retainHomeAds(current, [
      _listing('2', 'Two', AdCategory.vehicles),
    ]);
    expect(next.map((ad) => ad.id), ['1', '2']);
  });

  testWidgets('home rows are pinned, recommended, electronics, then vehicles', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(390, 2400),
      adsRepository: _HomeAds(),
    );

    expect(find.byKey(const Key('home-two-column')), findsNothing);
    expect(find.byKey(const Key('home-carousel-recommended')), findsOneWidget);
    expect(find.byKey(const Key('home-carousel-electronics')), findsOneWidget);
    expect(find.byKey(const Key('home-carousel-services')), findsNothing);
    expect(find.byKey(const Key('home-pinned-section')), findsOneWidget);
    expect(find.byKey(const Key('home-carousel-vehicles')), findsOneWidget);
    expect(find.text('Phone'), findsWidgets);
    expect(find.text('Camry'), findsWidgets);
    await tester.drag(
      find.byKey(const Key('home-carousel-recommended')),
      const Offset(-700, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Plumber'), findsOneWidget);
    expect(find.text('Builder'), findsOneWidget);
    expect(find.text('View seller profile'), findsNothing);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.text('Electronics'), findsOneWidget);
    expect(find.text('Services & Contracting'), findsNothing);

    final pinned = tester.getTopLeft(find.text('Pinned Listings')).dy;
    final recommended = tester.getTopLeft(find.text('Recommended for you')).dy;
    final electronics = tester.getTopLeft(find.text('Electronics')).dy;
    final vehicles = tester.getTopLeft(find.text('Vehicles')).dy;
    expect(pinned, lessThan(recommended));
    expect(recommended, lessThan(electronics));
    expect(electronics, lessThan(vehicles));
  });

  testWidgets('Arabic home carousels start on the right', (tester) async {
    await pumpApp(
      tester,
      size: const Size(390, 1600),
      preferences: const {'app.locale': 'ar'},
      adsRepository: _HomeAds(),
    );

    final row = tester.getRect(find.byKey(const Key('home-carousel-vehicles')));
    final card = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('home-carousel-vehicles')),
        matching: find.byType(AdCard),
      ),
    );
    expect(card.right, closeTo(row.right, 8));
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('home-carousel-vehicles'))),
      ),
      TextDirection.rtl,
    );
  });

  testWidgets('swiping the vehicles carousel loads the next page once', (
    tester,
  ) async {
    final repo = _PagingAds();
    await pumpApp(tester, size: const Size(390, 2400), adsRepository: repo);
    expect(find.text('Pinned only'), findsOneWidget);
    final carousel = find.byKey(const Key('home-carousel-vehicles'));
    for (var step = 0; step < 8; step++) {
      if (find.text('Batch 12').evaluate().isNotEmpty) break;
      await tester.drag(carousel, const Offset(-500, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text('Batch 12'), findsOneWidget);
    expect(tester.widgetList(find.text('Batch 8')).length, lessThan(2));
    expect(find.text('Pinned only'), findsOneWidget);
    expect(repo.electronicsCursors, ['', '8']);
  });
}

Ad _listing(String id, String title, AdCategory category) {
  return Ad(
    id: id,
    title: title,
    price: 10,
    currency: 'KWD',
    cityEn: 'Kuwait City',
    cityAr: 'مدينة الكويت',
    category: category,
    createdAt: DateTime.utc(2026, 11, 1),
  );
}

class _PagingAds extends EmptyAdsRepository implements HomeSectionPages {
  final List<String> electronicsCursors = [];

  Ad _batch(int index) {
    return _listing('$index', 'Batch $index', AdCategory.vehicles);
  }

  @override
  Future<KeysetPage> homeSectionPage({
    Set<String> rootSlugs = const {},
    bool pinnedOnly = false,
    DateTime? afterAt,
    String? afterId,
  }) async {
    if (pinnedOnly) {
      return KeysetPage(
        [
          Ad(
            id: 'pin',
            title: 'Pinned only',
            price: 10,
            currency: 'KWD',
            cityEn: 'Kuwait City',
            cityAr: 'مدينة الكويت',
            category: AdCategory.electronics,
            createdAt: DateTime.utc(2026, 11, 2),
            pinned: true,
          ),
        ],
        hasMore: false,
      );
    }
    if (!rootSlugs.contains(AdCategory.vehicles.slug)) {
      return const KeysetPage([], hasMore: false);
    }
    electronicsCursors.add(afterId ?? '');
    if (afterId == null) {
      return KeysetPage(
        [
          for (var i = 1; i <= 8; i++) _batch(i),
          Ad(
            id: 'pin',
            title: 'Pinned only',
            price: 10,
            currency: 'KWD',
            cityEn: 'Kuwait City',
            cityAr: 'مدينة الكويت',
            category: AdCategory.electronics,
            createdAt: DateTime.utc(2026, 11, 2),
            pinned: true,
          ),
        ],
        hasMore: true,
        cursorAt: DateTime.utc(2026, 11, 1),
        cursorId: '8',
      );
    }
    return KeysetPage(
      [_batch(8), for (var i = 9; i <= 12; i++) _batch(i)],
      hasMore: false,
    );
  }
}

class _HomeAds extends EmptyAdsRepository {
  final List<Ad> ads = [
    _listing('phone', 'Phone', AdCategory.electronics),
    _listing('car', 'Camry', AdCategory.vehicles),
    _listing('plumber', 'Plumber', AdCategory.services),
    _listing('builder', 'Builder', AdCategory.contracting),
  ];

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async {
    return [
      for (final ad in ads)
        if (ad.category == category) ad,
    ];
  }
}
