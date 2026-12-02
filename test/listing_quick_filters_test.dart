import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/categories/presentation/category_quick_filters.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';

void main() {
  test('real estate leaves keep the transaction and property type', () {
    expect(
      listingQuickFilterKeys('real-estate-sale-house'),
      ['bedrooms', 'bathrooms', 'area_sqm', 'furnished'],
    );
    expect(listingQuickFilterKeys('real-estate-sale-house'), isNot(contains('listing_purpose')));
    expect(listingQuickFilterKeys('real-estate-sale-house'), isNot(contains('property_type')));
    expect(listingQuickFilterKeys('real-estate-sale-land'), ['area_sqm']);
    expect(listingQuickFilterKeys('real-estate-rent-apartment'), contains('bedrooms'));
    expect(listingQuickFilterKeys('real-estate-exchange-plots'), ['area_sqm']);
    expect(listingQuickFiltersShowCondition('real-estate-sale-house'), isFalse);
    expect(listingQuickFiltersShowPrice('real-estate-rent-house'), isTrue);
  });

  test('a transaction page can still filter property type', () {
    expect(realEstateTransactionSlug('real-estate-sale'), 'sale');
    expect(listingQuickFilterKeys('real-estate-sale'), contains('property_type'));
    expect(listingQuickFilterKeys('real-estate-sale'), isNot(contains('listing_purpose')));
    expect(listingQuickFilterKeys('real-estate'), contains('listing_purpose'));
  });

  test('electronics, fashion, and jobs use their own fields', () {
    expect(
      listingQuickFilterKeys('electronics-iphone'),
      containsAll(['manufacturer', 'model', 'storage']),
    );
    expect(listingQuickFilterKeys('electronics-iphone'), isNot(contains('mileage_km')));
    expect(listingQuickFiltersShowCondition('electronics-iphone'), isTrue);
    expect(listingQuickFilterKeys('fashion-shoes'), ['size']);
    expect(
      listingQuickFilterKeys('jobs-vacancies'),
      containsAll(['job_classification', 'employment_type']),
    );
    expect(listingQuickFiltersShowPrice('jobs-vacancies'), isFalse);
    expect(listingQuickFilterKeys('vehicles-used-cars'), isEmpty);
  });

  testWidgets('house filters show bedrooms and omit the transaction', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryQuickFilters(
            slug: 'real-estate-sale-house',
            value: BrowseCriteria.empty,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('category-quick-bedrooms')), findsOneWidget);
    expect(find.byKey(const Key('category-quick-area_sqm')), findsOneWidget);
    expect(find.byKey(const Key('category-quick-listing_purpose')), findsNothing);
    expect(find.byKey(const Key('category-quick-property_type')), findsNothing);
    expect(find.text('Bedrooms'), findsOneWidget);
  });
}
