import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/public_listing.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/search/domain/search_filters.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_listings_repository.dart';

void main() {
  test('price filters accept a minimum, a maximum, or both', () {
    expect(parsePriceFilter('', '').isValid, isTrue);
    expect(parsePriceFilter('10', '').min, 10);
    expect(parsePriceFilter('', '25').max, 25);
    expect(parsePriceFilter('10', '25').isValid, isTrue);
    expect(parsePriceFilter('1,500', '2,000').min, 1500);
    expect(parsePriceFilter('abc', '').error, PriceFilterError.invalid);
    expect(parsePriceFilter('-1', '').error, PriceFilterError.negative);
    expect(parsePriceFilter('30', '10').error, PriceFilterError.reversed);
  });

  test('combined filters travel with the page offset', () {
    final first = searchListingsArguments(
      query: 'camry',
      offset: 0,
      countryId: 'kw',
      categoryId: 'cars',
      cityId: 'capital',
      districtId: 'salmiya',
      minPrice: 100,
      maxPrice: 500,
    );
    expect(first['p_query'], 'camry');
    expect(first['p_category_id'], 'cars');
    expect(first['p_city_id'], 'capital');
    expect(first['p_district_id'], 'salmiya');
    expect(first['p_min_price'], 100);
    expect(first['p_max_price'], 500);
    expect(first['p_cursor_value'], '0');
    expect(first.containsKey('p_status'), isFalse);

    final next = searchListingsArguments(
      query: 'camry',
      offset: 20,
      categoryId: 'cars',
      minPrice: 100,
    );
    expect(next['p_cursor_value'], '20');
    expect(next['p_category_id'], 'cars');
    expect(next['p_limit'], 20);
  });

  test('search applies filters before each page and hides closed listings', () {
    final sql = File(
      'supabase/migrations/20261101000600_listings.sql',
    ).readAsStringSync();
    final start = sql.indexOf('function public.search_listings');
    final end = sql.indexOf(r'$$;', start);
    final body = sql.substring(start, end);
    final status = body.indexOf("l.status in (''active'', ''reserved'')");
    final expiry = body.indexOf('l.expires_at > now()');
    final page = body.indexOf('limit %s offset %s');
    expect(status, greaterThanOrEqualTo(0));
    expect(expiry, greaterThanOrEqualTo(0));
    expect(status, lessThan(page));
    expect(expiry, lessThan(page));
    expect(body.contains('p_category_id'), isTrue);
    expect(body.contains('p_city_id'), isTrue);
    expect(body.contains('p_min_price'), isTrue);

    final repository = File(
      'lib/features/ads/data/supabase_ads_repository.dart',
    ).readAsStringSync();
    expect(repository.contains('searchListingsArguments'), isTrue);
    final screen = File(
      'lib/features/search/presentation/search_screen.dart',
    ).readAsStringSync();
    final load = screen.indexOf('void _loadFirst()');
    final submit = screen.indexOf('void _submit', load);
    final reset = screen.substring(load, submit);
    expect(reset.contains('_offset = 0'), isTrue);
    expect(reset.indexOf('_offset = 0'), lessThan(reset.indexOf('_fetch(0)')));

    final now = DateTime.utc(2026, 11, 7);
    expect(
      isActivePublicListing({
        'status': 'active',
        'expires_at': '2026-12-01T00:00:00Z',
      }, now),
      isTrue,
    );
    expect(
      isActivePublicListing({
        'status': 'expired',
        'expires_at': '2026-12-01T00:00:00Z',
      }, now),
      isFalse,
    );
    expect(
      isActivePublicListing({
        'status': 'active',
        'expires_at': '2026-01-01T00:00:00Z',
      }, now),
      isTrue,
    );
    expect(
      isActivePublicListing({'status': 'active', 'expires_at': null}, now),
      isTrue,
    );
    for (final status in ['suspended', 'removed', 'deleted', 'draft']) {
      expect(
        isActivePublicListing({
          'status': status,
          'expires_at': '2026-12-01T00:00:00Z',
        }, now),
        isFalse,
        reason: status,
      );
    }
  });

  test('the original introduction still has four pages', () {
    final source = File(
      'lib/features/onboarding/presentation/onboarding_screen.dart',
    ).readAsStringSync();
    expect(RegExp(r'title: l10n\.onboarding').allMatches(source).length, 4);
    expect(source.contains('onboardingBrowseTitle'), isTrue);
    expect(source.contains('onboardingSearchTitle'), isTrue);
    expect(source.contains('onboardingPublishTitle'), isTrue);
    expect(source.contains('onboardingContactTitle'), isTrue);
  });

  testWidgets('filters select real category, city, and area ids', (
    tester,
  ) async {
    await _openSearch(tester, const Size(390, 844));
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();

    await _choose(tester, 'search-filter-category', 'Vehicles');
    await tester.pumpAndSettle();
    await _choose(tester, 'search-filter-subcategory', 'Sedans');
    await tester.pumpAndSettle();
    await _choose(tester, 'search-filter-city', 'Capital');
    await tester.pumpAndSettle();
    await _choose(tester, 'search-filter-area', 'Salmiya');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search-filter-min')), '100');
    await tester.enterText(find.byKey(const Key('search-filter-max')), '500');
    await tester.tap(find.byKey(const Key('search-filter-apply')));
    await tester.pumpAndSettle();

    expect(find.text('100 – 500'), findsOneWidget);
    expect(find.text('Vehicles'), findsOneWidget);
    expect(find.text('Sedans'), findsOneWidget);
    expect(find.text('Capital'), findsWidgets);
    expect(find.text('Salmiya'), findsOneWidget);
    expect(find.text('No listings match these filters.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    expect(find.text('100'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    await tester.tap(find.byKey(const Key('search-filter-clear')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('search-filter-min')),
              matching: find.byType(TextField),
            ),
          )
          .controller
          ?.text,
      isEmpty,
    );
  });

  testWidgets('an invalid price stays in the sheet', (tester) async {
    await _openSearch(tester, const Size(390, 844));
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search-filter-min')), '40');
    await tester.enterText(find.byKey(const Key('search-filter-max')), '10');
    await tester.tap(find.byKey(const Key('search-filter-apply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-filter-error')), findsOneWidget);
    expect(find.byKey(const Key('search-filter-sheet')), findsOneWidget);
  });

  testWidgets('filters remain after opening a listing', (tester) async {
    await _openSearch(tester, const Size(390, 844));
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search-filter-min')), '15');
    await tester.tap(find.byKey(const Key('search-filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('15 – …'), findsOneWidget);

    final router = GoRouter.of(
      tester.element(find.byKey(const Key('search-filter-button'))),
    );
    router.push(AppRoutes.listingPath('missing'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('15 – …'), findsOneWidget);
    expect(find.byKey(const Key('search-filter-button')), findsOneWidget);
  });

  testWidgets('the filter sheet fits a small phone with the keyboard open', (
    tester,
  ) async {
    await _openSearch(tester, const Size(320, 568));
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    expect(find.text('Show Results'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Arabic filter sheet is right to left', (tester) async {
    await _openSearch(
      tester,
      const Size(390, 844),
      preferences: const {'app.locale': 'ar'},
    );
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    expect(find.text('عرض النتائج'), findsOneWidget);
    expect(find.text('مسح الفلاتر'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('search-filter-sheet'))),
      ),
      TextDirection.rtl,
    );
  });

  testWidgets('the filter sheet uses the dark theme', (tester) async {
    await _openSearch(
      tester,
      const Size(390, 844),
      preferences: const {'app.theme': 'dark'},
    );
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    expect(
      Theme.of(
        tester.element(find.byKey(const Key('search-filter-sheet'))),
      ).brightness,
      Brightness.dark,
    );
    expect(find.text('Filters'), findsOneWidget);
  });
}

Future<void> _openSearch(
  WidgetTester tester,
  Size size, {
  Map<String, Object> preferences = const {},
}) {
  return pumpApp(
    tester,
    size: size,
    initialLocation: AppRoutes.search,
    rememberCountry: true,
    preferences: {
      'browse.country.id': 'kw',
      'browse.country.code': 'KW',
      ...preferences,
    },
    listingsRepository: ScriptedListingsRepository(
      categories: const [
        ListingCategoryChoice(
          id: 'vehicles',
          slug: 'vehicles',
          nameEn: 'Vehicles',
          nameAr: 'مركبات',
        ),
        ListingCategoryChoice(
          id: 'sedans',
          slug: 'sedans',
          nameEn: 'Sedans',
          nameAr: 'سيدان',
          parentId: 'vehicles',
        ),
      ],
      districts: const [
        ListingDistrict(
          id: 'salmiya',
          cityId: 'capital',
          nameEn: 'Salmiya',
          nameAr: 'السالمية',
        ),
      ],
    ),
  );
}

Future<void> _choose(WidgetTester tester, String key, String label) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
}
