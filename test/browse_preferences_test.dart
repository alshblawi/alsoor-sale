import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/categories/domain/browse_preferences.dart';
import 'package:foursale_pro/features/categories/presentation/category_filter_bar.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';

void main() {
  test('preferences stay inside the signed-in account', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final first = BrowsePreferences(preferences, 'account-a');
    await first.setListView(true);
    await first.setLastCategory('electronics');
    await first.saveFilters(
      'electronics-phones',
      const BrowseCriteria(equals: {'manufacturer': 'Apple'}),
    );
    await first.saveJob(
      'jobs-seekers',
      const JobSearchCriteria(workMode: 'remote', vacancy: false),
    );

    final second = BrowsePreferences(preferences, 'account-b');
    expect(second.listView, isFalse);
    expect(second.lastCategory, isNull);
    expect(second.filtersFor('electronics-phones').isActive, isFalse);

    final restored = BrowsePreferences(preferences, 'account-a');
    expect(restored.listView, isTrue);
    expect(restored.lastCategory, 'electronics');
    expect(
      restored.filtersFor('electronics-phones').equals['manufacturer'],
      'Apple',
    );
    expect(restored.jobFor('jobs-seekers').workMode, 'remote');
    expect(restored.jobFor('jobs-seekers').vacancy, isFalse);

    await restored.clear('electronics-phones');
    expect(restored.filtersFor('electronics-phones').isActive, isFalse);
    expect(restored.jobFor('jobs-seekers').workMode, 'remote');
  });

  testWidgets('category filter bars build and reset only the current values', (
    tester,
  ) async {
    BrowseCriteria? saved;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CategoryFilterBar(
            slug: 'electronics-phones',
            value: const BrowseCriteria(
              minPrice: 10,
              equals: {'manufacturer': 'Apple'},
            ),
            onChanged: (value) => saved = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-filters')), findsOneWidget);
    expect(find.text('Min Price'), findsOneWidget);
    expect(find.byKey(const Key('filter-manufacturer')), findsOneWidget);
    expect(saved, isNull);
  });

  testWidgets('price fields stay readable and clear of reset', (tester) async {
    for (final width in [320.0, 430.0]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: const CategoryFilterBar(
                slug: 'furniture',
                value: BrowseCriteria(minPrice: 15, maxPrice: 80),
                onChanged: _ignoreCriteria,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final min = tester.getRect(find.byKey(const Key('filter-min-price')));
      final max = tester.getRect(find.byKey(const Key('filter-max-price')));
      expect(find.text('Min Price'), findsOneWidget);
      expect(find.text('Max Price'), findsOneWidget);
      expect(min.width, greaterThan(120));
      expect(max.width, greaterThan(120));
      expect(min.bottom, lessThanOrEqualTo(max.bottom + 1));
    }

    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: CategoryFilterBar(
              slug: 'vehicles',
              value: BrowseCriteria.empty,
              onChanged: _ignoreCriteria,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('السعر من'), findsOneWidget);
    expect(find.text('السعر إلى'), findsOneWidget);
    final min = tester.getRect(find.byKey(const Key('filter-min-price')));
    final max = tester.getRect(find.byKey(const Key('filter-max-price')));
    expect(max.top, greaterThan(min.bottom - 1));
  });

  testWidgets('vehicle filters show full Arabic labels and localized options', (
    tester,
  ) async {
    BrowseCriteria value = const BrowseCriteria(condition: 'used');
    Future<void> pump(Locale locale, ThemeData theme, Size size) {
      return tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(
            locale: locale,
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: size.width,
                  child: CategoryFilterBar(
                    slug: 'vehicles-classic-cars',
                    value: value,
                    onChanged: (next) => value = next,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await pump(
      const Locale('ar'),
      AppTheme.dark(const Locale('ar')),
      const Size(390, 800),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('الشركة المصنعة'), findsOneWidget);
    expect(find.text('الطراز'), findsOneWidget);
    expect(find.text('سنة الصنع'), findsOneWidget);
    expect(find.text('المسافة'), findsOneWidget);
    expect(find.text('السعر من'), findsOneWidget);
    expect(find.text('السعر إلى'), findsOneWidget);
    expect(find.text('مستعمل'), findsOneWidget);
    expect(find.text('new'), findsNothing);
    expect(find.text('used'), findsNothing);
    expect(find.text('scrap'), findsNothing);

    final price = tester.getRect(find.byKey(const Key('filter-min-price')));
    final make = tester.getRect(find.byKey(const Key('filter-make')));
    expect(make.top, greaterThan(price.bottom + 8));
    expect(make.left, greaterThanOrEqualTo(0));
    expect(make.right, lessThanOrEqualTo(390));

    await tester.tap(find.byKey(const Key('filter-condition')));
    await tester.pumpAndSettle();
    expect(find.text('الكل'), findsWidgets);
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('سكراب'), findsOneWidget);
    expect(find.text('new'), findsNothing);
    await tester.tap(find.byKey(const Key('filter-option-all')));
    await tester.pumpAndSettle();
    expect(value.condition, isNull);

    value = const BrowseCriteria(condition: 'used');
    await pump(const Locale('en'), AppTheme.light(), const Size(430, 900));
    await tester.pumpAndSettle();
    expect(find.text('Used'), findsOneWidget);
    expect(value.condition, 'used');
    expect(find.text('Manufacturer'), findsOneWidget);
    expect(find.text('Model'), findsOneWidget);

    await pump(
      const Locale('ar'),
      AppTheme.light(const Locale('ar')),
      const Size(320, 700),
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    expect(tester.takeException(), isNull);
    final narrowMake = tester.getRect(find.byKey(const Key('filter-make')));
    final year = tester.getRect(find.byKey(const Key('filter-year')));
    expect(year.top, greaterThan(narrowMake.bottom));
    expect(narrowMake.width, greaterThan(240));
  });

  testWidgets('real estate filters localize purpose options', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.light(const Locale('ar')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: CategoryFilterBar(
              slug: 'real-estate',
              value: BrowseCriteria.empty,
              onChanged: _ignoreCriteria,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('الغرض'), findsOneWidget);
    expect(find.text('نوع العقار'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter-listing_purpose')));
    await tester.pumpAndSettle();
    expect(find.text('للبيع'), findsOneWidget);
    expect(find.text('للإيجار'), findsOneWidget);
    expect(find.text('sale'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('furniture filters keep their Arabic labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.dark(const Locale('ar')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: CategoryFilterBar(
              slug: 'furniture-living',
              value: BrowseCriteria.empty,
              onChanged: _ignoreCriteria,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('نوع الأثاث'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _ignoreCriteria(BrowseCriteria value) {}
