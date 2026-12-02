import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/price_history.dart';
import 'package:foursale_pro/features/search/domain/smart_query.dart';

void main() {
  test('english vehicle phrase becomes filters and leaves other words', () {
    final query = SmartQuery.parse(
      'red toyota camry 2018 under 5000 in kuwait',
    );
    expect(query.make, 'toyota');
    expect(query.model, 'camry');
    expect(query.year, 2018);
    expect(query.maxPrice, 5000);
    expect(query.countryCode, 'KW');
    expect(query.categorySlug, 'vehicles');
    expect(query.keywords, 'red');
  });

  test('gulf arabic phrase reads price, year, brand, and country', () {
    final query = SmartQuery.parse(
      'ابي سيارة تويوتا كامري ٢٠١٨ تحت ٥٠٠٠ الكويت',
    );
    expect(query.categorySlug, 'vehicles');
    expect(query.make, 'toyota');
    expect(query.model, 'camry');
    expect(query.year, 2018);
    expect(query.maxPrice, 5000);
    expect(query.countryCode, 'KW');
    expect(query.keywords, isEmpty);
  });

  test('apartment in dubai stays a property search', () {
    final query = SmartQuery.parse('apartment in dubai');
    expect(query.categorySlug, 'real-estate');
    expect(query.countryCode, 'AE');
    expect(query.keywords, isEmpty);
  });

  test('price bounds and spelling variants are recognized', () {
    final range = SmartQuery.parse('من 1000 الى 5000');
    expect(range.minPrice, 1000);
    expect(range.maxPrice, 5000);

    final dialect = SmartQuery.parse('تويوته لاندكروزر اكثر من 2000');
    expect(dialect.make, 'toyota');
    expect(dialect.model, 'land-cruiser');
    expect(dialect.minPrice, 2000);
  });

  test('unrecognized words stay a keyword search', () {
    final query = SmartQuery.parse('vintage desk lamp');
    expect(query.hasFilters, isFalse);
    expect(query.keywords, 'vintage desk lamp');
  });

  test('removing a chip keeps the other filters', () {
    final query = SmartQuery.parse('camry under 5000').without('maxPrice');
    expect(query.model, 'camry');
    expect(query.maxPrice, isNull);
    expect(query.chips.map((chip) => chip.kind), isNot(contains('maxPrice')));
  });

  test('price delta and distance stay numeric', () {
    expect(priceDelta(100, 80), -20);
    expect(priceDelta(null, 80), isNull);
    final km = distanceKm(29.3759, 47.9774, 29.37, 47.98);
    expect(km, lessThan(2));
  });
}
