import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/listing_specs.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_listing.dart';

void main() {
  test('empty attributes stay hidden and known values keep labels', () {
    final specs = buildListingSpecs(
      categorySlug: 'vehicles',
      attributes: {
        'make': 'toyota',
        'model': 'camry',
        'year': 2020,
        'mileage_km': '',
        'mileage_value': 12000,
        'mileage_unit': 'mi',
        'origin': ['us'],
        'manufacturer_origin': 'jp',
        'transmission': 'automatic',
        'fuel_type': null,
      },
      definitions: [
        {
          'key': 'make',
          'label_en': 'Make',
          'label_ar': 'الشركة المصنعة',
          'sort_order': 1,
        },
        {
          'key': 'model',
          'label_en': 'Model',
          'label_ar': 'الطراز',
          'sort_order': 2,
        },
        {
          'key': 'year',
          'label_en': 'Year',
          'label_ar': 'سنة الصنع',
          'sort_order': 3,
        },
        {
          'key': 'mileage_km',
          'label_en': 'Mileage',
          'label_ar': 'المسافة',
          'unit': 'km',
          'sort_order': 4,
        },
        {
          'key': 'transmission',
          'label_en': 'Transmission',
          'label_ar': 'ناقل الحركة',
          'sort_order': 5,
          'options': [
            {
              'value': 'automatic',
              'label_en': 'Automatic',
              'label_ar': 'أوتوماتيك',
            },
          ],
        },
      ],
    );

    expect(specs.map((spec) => spec.labelEn), [
      'Make',
      'Model',
      'Year',
      'Mileage',
      'Country of origin',
      'Transmission',
    ]);
    expect(specs.first.valueEn, 'Toyota');
    expect(specs.first.valueFor('ar'), 'تويوتا');
    expect(specs.first.group, specGroupOverview);
    expect(specs[1].valueEn, 'Camry');
    expect(specs[3].valueFor('ar'), '12,000 ميل');
    expect(specs[4].valueFor('ar'), 'اليابان');
    expect(
      specs.take(5).map((spec) => spec.group),
      everyElement(specGroupOverview),
    );
    expect(specs.last.valueFor('ar'), 'أوتوماتيك');
    expect(specs.last.group, vehicleSpecMechanical);
  });

  test('a false boolean and a zero stay visible', () {
    final specs = buildListingSpecs(
      categorySlug: 'real-estate',
      attributes: {'furnished': false, 'bedrooms': 0},
      definitions: [
        {
          'key': 'furnished',
          'label_en': 'Furnished',
          'label_ar': 'مفروش',
          'sort_order': 2,
        },
        {
          'key': 'bedrooms',
          'label_en': 'Bedrooms',
          'label_ar': 'غرف النوم',
          'sort_order': 1,
        },
      ],
    );

    expect(specs.map((spec) => spec.labelEn), ['Bedrooms', 'Furnished']);
    expect(specs.first.valueEn, '0');
    expect(specs.last.valueEn, 'No');
    expect(specs.last.valueFor('ar'), 'لا');
  });
}
