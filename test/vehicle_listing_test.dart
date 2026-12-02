import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/listing_specs.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_brand_origin.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_listing.dart';
import 'package:foursale_pro/features/search/domain/search_filters.dart';

void main() {
  test('step one requires a photo and accepts an empty title', () {
    expect(
      validateVehicleStepOne(
        hasCategory: true,
        brand: '',
        model: '',
        year: '',
        price: '',
        title: '',
        description: '',
        hasCountry: false,
        hasCity: false,
        phoneValid: true,
        consent: false,
        photoCount: 1,
      ),
      isNull,
    );
    expect(
      validateVehicleStepOne(
        hasCategory: true,
        brand: '',
        model: '',
        year: '',
        price: '',
        title: 'ab',
        description: '',
        hasCountry: false,
        hasCity: false,
        phoneValid: true,
        consent: true,
        photoCount: 1,
      ),
      ListingFieldIssue.titleInvalid,
    );
    expect(
      validateVehicleStepOne(
        hasCategory: true,
        brand: 'Toyota',
        model: 'Camry',
        year: '2019',
        price: '1000',
        title: 'Toyota Camry',
        description: 'Clean car',
        hasCountry: true,
        hasCity: true,
        phoneValid: true,
        consent: true,
        photoCount: 0,
      ),
      ListingFieldIssue.imageRequired,
    );
    expect(
      validateVehicleStepOne(
        hasCategory: true,
        brand: 'Toyota',
        model: 'Camry',
        year: '2019',
        price: '1000',
        title: 'Toyota Camry',
        description: 'Clean car',
        hasCountry: true,
        hasCity: true,
        phoneValid: true,
        consent: true,
        photoCount: 1,
        videoIssue: ListingFieldIssue.videoTooLong,
      ),
      ListingFieldIssue.videoTooLong,
    );
  });

  test('specifications serialize, convert miles, and keep older data', () {
    final compiled = compileVehicleAttributes(
      textValues: {
        'make': 'ignored',
        'model': 'Land Cruiser',
        'year': '2014',
        'mileage_km': '100',
        'dealership': 'Agency',
      },
      selectValues: {
        'make': 'toyota',
        'mileage_unit': 'mi',
        'transmission': 'automatic',
        'fuel_type': 'petrol',
        'payment_method': 'cash',
      },
      flags: const {'sunroof': true, 'bluetooth': false},
      multi: const {
        'origin': ['jp', 'us'],
        'airbags': ['driver', 'side'],
      },
      preserved: const {'legacy_note': 'kept', 'fuel_type': 'diesel'},
    );

    expect(compiled.issue, isNull);
    expect(compiled.attributes['make'], 'toyota');
    expect(compiled.attributes['model'], 'Land Cruiser');
    final chosen = compileVehicleAttributes(
      textValues: const {'model': '', 'year': '2020'},
      selectValues: const {'make': 'toyota', 'model': 'camry'},
      flags: const {},
      multi: const {},
    );
    expect(chosen.issue, isNull);
    expect(chosen.attributes['model'], 'camry');
    expect(chosen.attributes['make'], 'toyota');
    expect(compiled.attributes['year'], 2014);
    expect(compiled.attributes['mileage_value'], 100);
    final cleared = compileVehicleAttributes(
      textValues: const {
        'model': 'Land Cruiser',
        'year': '2014',
        'mileage_km': '',
      },
      selectValues: const {'make': 'toyota'},
      flags: const {},
      multi: const {},
      preserved: const {
        'mileage_km': 161,
        'mileage_value': 100,
        'mileage_unit': 'mi',
      },
    );
    expect(cleared.attributes.containsKey('mileage_value'), isFalse);
    expect(cleared.attributes.containsKey('mileage_km'), isFalse);
    expect(compiled.attributes['mileage_km'], 161);
    expect(compiled.attributes['origin'], ['jp', 'us']);
    expect(compiled.attributes['sunroof'], true);
    expect(compiled.attributes.containsKey('bluetooth'), isFalse);
    expect(compiled.attributes['legacy_note'], 'kept');
    expect(compiled.attributes['fuel_type'], 'petrol');
    expect(compiled.attributes.containsKey('listing_number'), isFalse);
  });

  test('editing an empty optional field does not erase an unknown value', () {
    final compiled = compileVehicleAttributes(
      textValues: const {'model': 'Patrol', 'year': '2016'},
      selectValues: const {'make': 'nissan', 'fuel_type': null},
      flags: const {},
      multi: const {},
      preserved: const {'fuel_type': 'premium-unlisted', 'model': 'Patrol'},
    );
    expect(compiled.attributes['fuel_type'], 'premium-unlisted');
    expect(compiled.attributes['model'], 'Patrol');
  });

  test('inspection files accept the allowed formats and reject the rest', () {
    expect(
      inspectionIssue(
        const InspectionFile(
          bytesLength: 1200,
          mimeType: 'application/pdf',
          fileName: 'report.pdf',
        ),
      ),
      isNull,
    );
    expect(normalizeInspectionMime(null, 'photo.WEBP'), 'image/webp');
    expect(
      inspectionIssue(
        const InspectionFile(
          bytesLength: inspectionMaxBytes + 1,
          mimeType: 'image/png',
          fileName: 'report.png',
        ),
      ),
      ListingFieldIssue.imageTooLarge,
    );
    expect(
      inspectionIssue(
        const InspectionFile(
          bytesLength: 20,
          mimeType: 'image/gif',
          fileName: 'report.gif',
        ),
      ),
      ListingFieldIssue.imageType,
    );
  });

  test(
    'vehicle filters match stored rows and miss listings without that data',
    () {
      const criteria = VehicleSearchCriteria(
        make: 'toyota',
        minYear: 2018,
        maxYear: 2020,
        origin: 'jp',
        minMileageKm: 1000,
        maxMileageKm: 80000,
        condition: 'used',
        transmission: 'automatic',
        fuelType: 'petrol',
        inspectionStatus: 'inspected',
        paymentMethod: 'cash',
      );
      expect(
        listingMatchesVehicleCriteria(
          attributes: const {
            'make': 'toyota',
            'year': 2019,
            'origin': ['jp', 'us'],
            'mileage_km': 54000,
            'transmission': 'automatic',
            'fuel_type': 'petrol',
            'inspection_status': 'inspected',
            'payment_method': 'cash',
          },
          condition: 'used',
          price: 900,
          criteria: criteria,
        ),
        isTrue,
      );
      expect(
        listingMatchesVehicleCriteria(
          attributes: const {'make': 'toyota', 'year': 2019},
          condition: 'used',
          price: 900,
          criteria: criteria,
        ),
        isFalse,
      );

      final arguments = searchListingsArguments(
        query: '',
        offset: 0,
        attributes: criteria.containment(),
        attributeRanges: criteria.ranges(),
        condition: criteria.condition,
      );
      expect(arguments['p_condition'], 'used');
      expect(arguments['p_attributes'], containsPair('origin', ['jp']));
      expect(arguments['p_attribute_ranges'], contains('year'));
      expect(arguments['p_attribute_ranges'], contains('mileage_km'));
    },
  );

  test('details show saved specifications in both languages', () {
    final specs = buildListingSpecs(
      attributes: const {
        'make': 'toyota',
        'model': 'Camry',
        'year': 2019,
        'mileage_value': 100,
        'mileage_unit': 'mi',
        'mileage_km': 161,
        'origin': ['jp', 'us'],
        'sunroof': true,
      },
      definitions: const [
        {
          'key': 'make',
          'label_en': 'Manufacturer',
          'label_ar': 'الشركة',
          'sort_order': 1,
        },
        {
          'key': 'model',
          'label_en': 'Model',
          'label_ar': 'الطراز',
          'sort_order': 2,
        },
      ],
      categorySlug: 'vehicles',
      condition: 'used',
    );
    final condition = specs.firstWhere((spec) => spec.labelEn == 'Condition');
    expect(condition.valueFor('en'), 'Used');
    expect(condition.valueFor('ar'), 'مستعمل');
    final origin = specs.firstWhere((spec) => spec.labelEn == 'Origin');
    expect(origin.valueFor('en'), 'Japan, United States');
    expect(origin.valueFor('ar'), 'اليابان، الولايات المتحدة');
    final mileage = specs.firstWhere((spec) => spec.labelEn == 'Mileage');
    expect(mileage.valueFor('en'), contains('mi'));
    expect(specs.any((spec) => spec.labelEn == 'Mileage unit'), isFalse);
  });

  test('the vehicle migration leaves existing listings and counters alone', () {
    final sql = File(
      'supabase/migrations/20261111040000_vehicle_specifications.sql',
    ).readAsStringSync().toLowerCase();
    expect(sql.contains('setval'), isFalse);
    expect(sql.contains('update public.listings'), isFalse);
    expect(sql.contains('listing_public_number_seq'), isFalse);
    expect(sql.contains('listing-inspections'), isTrue);
    expect(sql.contains('mileage_value'), isTrue);
    expect(sql.contains('search_listings'), isFalse);
  });

  test('origin flags classify the brand and keep Germany in Europe', () {
    expect(vehicleOriginFlagCodes.keys, [
      'us',
      'cn',
      'jp',
      'de',
      'europe',
      'kr',
    ]);
    expect(vehicleOriginFlagCodes['europe'], contains('de'));
    expect(vehicleOriginFlagCodes['europe'], isNot(contains('kr')));
    expect(vehicleOriginFlagCodes['de'], ['de']);
    expect(vehicleOriginFlagCodes['kr'], ['kr']);
    expect(attributesMatchOrigin(const {'make': 'Toyota'}, 'jp'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'تويوتا'}, 'jp'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Toyota'}, 'us'), isFalse);
    expect(attributesMatchOrigin(const {'make': 'Honda'}, 'jp'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Nissan'}, 'jp'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Ford'}, 'us'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Chevrolet'}, 'us'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Tesla'}, 'us'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'BMW'}, 'de'), isTrue);
    expect(
      attributesMatchOrigin(const {'make': 'Mercedes-Benz'}, 'de'),
      isTrue,
    );
    expect(attributesMatchOrigin(const {'make': 'Volkswagen'}, 'de'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'BMW'}, 'europe'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'BYD'}, 'cn'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Geely'}, 'cn'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Chery'}, 'cn'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Volvo'}, 'europe'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Volvo'}, 'de'), isFalse);
    expect(attributesMatchOrigin(const {'make': 'Ferrari'}, 'europe'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Peugeot'}, 'europe'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Lynk & Co'}, 'cn'), isTrue);
    expect(
      attributesMatchOrigin(const {'make': 'Lynk & Co'}, 'europe'),
      isTrue,
    );
    expect(attributesMatchOrigin(const {'make': 'Lynk & Co'}, 'de'), isFalse);
    expect(
      attributesMatchOrigin(const {
        'make': 'Toyota',
        'origin': ['us'],
      }, 'us'),
      isFalse,
    );
    expect(attributesMatchOrigin(const {'make': 'Hyundai'}, 'jp'), isFalse);
    expect(attributesMatchOrigin(const {'make': 'Kia'}, 'kr'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'كيا'}, 'kr'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Hyundai'}, 'kr'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Genesis'}, 'kr'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'Kia'}, 'europe'), isFalse);
    expect(
      attributesMatchOrigin(const {'make': 'not a brand'}, 'europe'),
      isFalse,
    );
    expect(
      attributesMatchOrigin(const {
        'origin': ['de'],
      }, 'de'),
      isFalse,
    );
    expect(isCarSaleSlug('vehicles-new-cars'), isTrue);
    expect(isCarSaleSlug('vehicles-parts'), isFalse);
    expect(isCarSaleSlug('vehicles-wanted-cars'), isFalse);
    expect(isCarSaleSlug('vehicles-boats'), isFalse);
  });

  test('a manufacturer is classified without asking for an unknown brand', () {
    expect(suggestedVehicleOrigins('toyota'), ['jp']);
    expect(suggestedVehicleOrigins('مرسيدس'), ['de']);
    expect(suggestedVehicleOrigins('kia'), ['kr']);
    expect(suggestedVehicleOrigins('other'), isEmpty);
    expect(suggestedVehicleOrigins('MG'), ['gb']);
    expect(suggestedManufacturerOrigin('Ford'), 'us');
    expect(suggestedManufacturerOrigin('Toyota'), 'jp');
    expect(suggestedManufacturerOrigin('BMW'), 'de');
    expect(suggestedManufacturerOrigin('BYD'), 'cn');
    expect(suggestedManufacturerOrigin('Volvo'), 'se');
    expect(suggestedManufacturerOrigin('Kia'), 'kr');
    expect(suggestedManufacturerOrigin('Genesis'), 'kr');
    expect(suggestedManufacturerOrigin('MG'), 'gb');
    expect(suggestedManufacturerOrigin('Lynk & Co'), 'cn');
    expect(suggestedManufacturerOrigin('not a brand'), isNull);
    expect(
      restoredManufacturerOrigin(
        carSale: true,
        saved: 'se',
        brand: 'Lynk & Co',
      ),
      'se',
    );
    expect(
      restoredManufacturerOrigin(carSale: true, saved: 'us', brand: 'BMW'),
      'de',
    );
    expect(
      restoredManufacturerOrigin(carSale: true, saved: null, brand: 'Toyota'),
      'jp',
    );
    expect(
      restoredManufacturerOrigin(carSale: true, saved: null, brand: 'Kia'),
      'kr',
    );
    expect(
      restoredManufacturerOrigin(carSale: false, saved: 'us', brand: 'Ford'),
      isNull,
    );
    expect(manufacturerOriginAllowed('Toyota', 'us'), isFalse);
    expect(manufacturerOriginAllowed('Toyota', 'jp'), isTrue);
    expect(manufacturerOriginAllowed('BMW', 'de'), isTrue);
    expect(manufacturerOriginAllowed('BMW', 'europe'), isFalse);
    expect(manufacturerOriginAllowed('Volvo', 'de'), isFalse);
    expect(manufacturerOriginAllowed('Volvo', 'se'), isTrue);
    expect(manufacturerOriginAllowed('Lynk & Co', 'cn'), isTrue);
    expect(manufacturerOriginAllowed('Lynk & Co', 'se'), isTrue);
    expect(manufacturerOriginAllowed('Lynk & Co', 'de'), isFalse);
    expect(manufacturerOriginAllowed('Kia', 'jp'), isFalse);
    expect(manufacturerOriginAllowed('Kia', 'kr'), isTrue);
    expect(manufacturerOriginAllowed('not a brand', 'us'), isFalse);
    expect(
      manufacturerOriginIssue(brand: 'Toyota', origin: 'us'),
      ListingFieldIssue.originMismatch,
    );
    expect(manufacturerOriginIssue(brand: 'Kia', origin: null), isNull);
    expect(
      manufacturerOriginIssue(brand: 'not a brand', origin: 'us'),
      ListingFieldIssue.originMismatch,
    );
    expect(manufacturerOriginIssue(brand: 'not a brand', origin: null), isNull);

    const savedGerman = {'make': 'BMW', manufacturerOriginKey: 'de'};
    const savedSwedish = {'make': 'Volvo', manufacturerOriginKey: 'se'};
    const savedChinese = {'make': 'BYD', manufacturerOriginKey: 'cn'};
    const savedJapanese = {'make': 'Toyota', manufacturerOriginKey: 'jp'};
    const savedAmerican = {'make': 'Ford', manufacturerOriginKey: 'us'};
    const savedKorean = {'make': 'Hyundai', manufacturerOriginKey: 'kr'};
    expect(attributesMatchOrigin(savedAmerican, 'us'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'ford'}, 'us'), isTrue);
    expect(attributesMatchOrigin(savedJapanese, 'jp'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'toyota'}, 'jp'), isTrue);
    expect(attributesMatchOrigin(savedGerman, 'de'), isTrue);
    expect(attributesMatchOrigin(savedGerman, 'europe'), isTrue);
    expect(attributesMatchOrigin(savedSwedish, 'europe'), isTrue);
    expect(attributesMatchOrigin(savedSwedish, 'de'), isFalse);
    expect(attributesMatchOrigin(savedChinese, 'cn'), isTrue);
    expect(attributesMatchOrigin(savedKorean, 'kr'), isTrue);
    expect(attributesMatchOrigin(savedKorean, 'jp'), isFalse);
    expect(attributesMatchOrigin(savedKorean, 'europe'), isFalse);
    expect(attributesMatchOrigin(const {'make': 'kia'}, 'kr'), isTrue);
    expect(attributesMatchOrigin(const {'make': 'kia'}, 'jp'), isFalse);
    expect(attributesMatchOrigin(const {'make': 'kia'}, 'us'), isFalse);
    expect(
      attributesMatchOrigin(const {
        'make': 'Toyota',
        manufacturerOriginKey: 'us',
      }, 'us'),
      isFalse,
    );
    expect(
      attributesMatchOrigin(const {
        'make': 'Toyota',
        manufacturerOriginKey: 'us',
      }, 'jp'),
      isTrue,
    );
    expect(
      attributesMatchOrigin(const {
        'make': 'Lynk & Co',
        manufacturerOriginKey: 'se',
      }, 'cn'),
      isFalse,
    );
    expect(
      attributesMatchOrigin(const {
        'make': 'Lynk & Co',
        manufacturerOriginKey: 'se',
      }, 'europe'),
      isTrue,
    );
    final preserved = compileVehicleAttributes(
      textValues: const {'make': 'ford'},
      selectValues: const {'make': 'ford'},
      flags: const {},
      multi: const {},
      preserved: const {'manufacturer_origin': 'us', 'custom_note': 'keep me'},
    );
    expect(preserved.attributes['manufacturer_origin'], 'us');
    expect(preserved.attributes['custom_note'], 'keep me');
    expect(preserved.attributes['make'], 'ford');
  });

  testWidgets('vehicle steps keep entered text when moving forward and back', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: _StepHarness()));
    await tester.enterText(find.byKey(const Key('brand-field')), 'Toyota');
    await tester.tap(find.byKey(const Key('vehicle-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Toyota'), findsNothing);
    await tester.tap(find.byKey(const Key('vehicle-back')));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Toyota'), findsOneWidget);
  });
}

class _StepHarness extends StatefulWidget {
  const _StepHarness();

  @override
  State<_StepHarness> createState() => _StepHarnessState();
}

class _StepHarnessState extends State<_StepHarness> {
  final _brand = TextEditingController();
  var _step = vehicleStepBasic;

  @override
  void dispose() {
    _brand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Step $_step of 2', key: const Key('vehicle-step-label')),
          if (_step == vehicleStepBasic) ...[
            TextField(key: const Key('brand-field'), controller: _brand),
            FilledButton(
              key: const Key('vehicle-continue'),
              onPressed: () => setState(() => _step = vehicleStepAdvanced),
              child: const Text('Continue'),
            ),
          ] else
            OutlinedButton(
              key: const Key('vehicle-back'),
              onPressed: () => setState(() => _step = vehicleStepBasic),
              child: const Text('Back'),
            ),
        ],
      ),
    );
  }
}
