import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/domain/category_fields.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_fields.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_listing.dart';

void main() {
  const model = ListingAttribute(
    key: 'model',
    labelEn: 'Model',
    labelAr: 'الطراز',
    type: ListingAttributeType.text,
  );

  test('the vehicle model is an optional predefined choice', () {
    expect(isHiddenVehicleAttribute('model'), isFalse);
    expect(isHiddenVehicleAttribute('fuel_type'), isTrue);
    expect(isFreeTextVehicleAttribute('model'), isFalse);
    expect(
      attributeChoices(categorySlug: 'vehicles', key: 'model', make: 'toyota'),
      isNotEmpty,
    );
    expect(
      ListingInput.attributeIssue(model, '   '),
      ListingFieldIssue.attributeRequired,
    );
    expect(
      ListingInput.encodeAttribute(model, '  Land Cruiser  '),
      'Land Cruiser',
    );
    expect(ListingInput.encodeAttribute(model, '  كامري  '), 'كامري');
    expect(ListingInput.encodeAttribute(model, 'camry'), 'camry');
  });

  test('car model copy stays off phones, property, and jobs', () {
    const vehicleOnly = [
      'make',
      'body_style',
      'mileage_km',
      'fuel_type',
      'transmission',
    ];
    for (final slug in [
      'electronics-iphone',
      'electronics-samsung',
      'real-estate',
      'jobs-vacancies',
      'jobs-seekers',
    ]) {
      expect(showsVehicleModelLabel(slug, 'model'), isFalse, reason: slug);
      final catalog =
          categoryAttributeCatalog(slug) ?? const <ListingAttribute>[];
      expect(
        catalog
            .map((attribute) => attribute.key)
            .toSet()
            .intersection(vehicleOnly.toSet()),
        isEmpty,
        reason: slug,
      );
      final modelField = catalog.where((attribute) => attribute.key == 'model');
      for (final field in modelField) {
        expect(field.labelAr, isNot('نوع السيارة'), reason: slug);
      }
    }
    expect(showsVehicleModelLabel('vehicles-used-cars', 'model'), isTrue);
    expect(showsVehicleModelLabel('electronics-iphone', 'storage'), isFalse);

    final stripped = attributesForCategory('electronics-iphone', [
      ...?categoryAttributeCatalog('electronics-iphone'),
      const ListingAttribute(
        key: 'body_style',
        labelEn: 'Body style',
        labelAr: 'نوع السيارة',
        type: ListingAttributeType.select,
      ),
    ]);
    expect(stripped.map((attribute) => attribute.key), contains('model'));
    expect(
      stripped.map((attribute) => attribute.key),
      isNot(contains('body_style')),
    );
    expect(
      categoryAttributeCatalog(
        'electronics-iphone',
      )!.firstWhere((attribute) => attribute.key == 'model').labelAr,
      'الطراز',
    );
    expect(
      categoryAttributeCatalog(
        'electronics-samsung',
      )!.firstWhere((attribute) => attribute.key == 'model').labelAr,
      'الطراز',
    );
  });
}
