import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:foursale_pro/features/listings/domain/category_fields.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_listing.dart';
import 'package:foursale_pro/features/search/domain/search_filters.dart';

void main() {
  const stored = {
    'make': 'toyota',
    'model': 'camry',
    'year': 2020,
    'transmission': 'automatic',
  };

  bool match(VehicleSearchCriteria criteria) {
    return listingMatchesVehicleCriteria(
      attributes: stored,
      condition: 'used',
      price: 3000,
      criteria: criteria,
    );
  }

  test('one selected vehicle filter is enough', () {
    expect(match(const VehicleSearchCriteria(make: 'toyota')), isTrue);
    expect(match(const VehicleSearchCriteria(model: 'camry')), isTrue);
    expect(match(const VehicleSearchCriteria(condition: 'used')), isTrue);
    expect(
      match(const VehicleSearchCriteria(minYear: 2019, maxYear: 2021)),
      isTrue,
    );
    expect(
      match(const VehicleSearchCriteria(minPrice: 1000, maxPrice: 4000)),
      isTrue,
    );
    expect(match(const VehicleSearchCriteria(make: 'nissan')), isFalse);
    expect(
      match(const VehicleSearchCriteria(make: 'toyota', model: 'prado')),
      isFalse,
    );
    expect(match(VehicleSearchCriteria.empty), isTrue);
  });

  test('a cleared filter is omitted from the query', () {
    final arguments = searchListingsArguments(
      query: '',
      offset: 0,
      attributes: const {'make': 'toyota'},
    );
    expect(arguments['p_attributes'], {'make': 'toyota'});
    expect(arguments.containsKey('p_city_id'), isFalse);
    expect(arguments['p_condition'], isNull);
    expect(arguments['p_min_price'], isNull);

    final cleared = searchListingsArguments(query: '', offset: 0);
    expect(cleared.containsKey('p_attributes'), isFalse);
    expect(cleared['p_query'], isNull);
  });

  test('models follow the selected brand in both languages', () {
    final apple = attributeChoices(
      categorySlug: 'electronics-laptops',
      key: 'model',
      make: 'apple',
    );
    expect(
      apple.map((item) => item.value),
      containsAll(['macbook-pro', 'macbook-air']),
    );
    expect(apple.map((item) => item.labelAr), contains('ماك بوك برو'));

    final samsung = attributeChoices(
      categorySlug: 'electronics-phones',
      key: 'model',
      make: 'samsung',
    );
    expect(samsung.map((item) => item.value), contains('galaxy-s'));
    expect(samsung.map((item) => item.value), isNot(contains('macbook-pro')));

    final anyModel = attributeChoices(
      categorySlug: 'vehicles-used-cars',
      key: 'model',
    );
    expect(anyModel.map((item) => item.value), contains('camry'));
    expect(anyModel.map((item) => item.value), contains('patrol'));

    final toyota = attributeChoices(
      categorySlug: 'vehicles',
      key: 'model',
      make: 'toyota',
    );
    expect(toyota.map((item) => item.value), contains('land-cruiser'));
    expect(toyota.map((item) => item.value), isNot(contains('patrol')));

    final property = attributeChoices(
      categorySlug: 'real-estate',
      key: 'property_type',
    );
    expect(property.map((item) => item.labelEn), contains('Apartment'));
    expect(property.map((item) => item.labelAr), contains('شقة'));
    expect(
      attributeChoices(
        categorySlug: 'electronics-laptops',
        key: 'model',
        make: 'hp',
      ).map((item) => item.value),
      contains('pavilion'),
    );
    expect(
      attributeChoices(
        categorySlug: 'vehicles-used-cars',
        key: 'model',
        make: 'toyota',
      ).map((item) => item.value),
      isNot(contains('patrol')),
    );
    expect(
      browseFilterKeys('camping-tents'),
      containsAll(['manufacturer', 'product_type']),
    );
    expect(browseFilterKeys('real-estate-apartments'), contains('furnishing'));
    expect(browseFilterKeys('services-cleaning'), contains('specialty'));
    expect(
      categoryAttributeCatalog('fashion-shirts')!.map((field) => field.key),
      contains('gender'),
    );
  });
}
