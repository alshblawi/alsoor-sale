import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/listing_specs.dart';
import 'package:foursale_pro/features/categories/presentation/filter_fields.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/domain/category_fields.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_listing.dart';

void main() {
  test('live animals, goods, and services use different fields', () {
    final dog = expandedCategoryCatalog(
      'animals-dogs',
    )!.map((field) => field.key);
    final equipment = expandedCategoryCatalog(
      'animals-equipment',
    )!.map((field) => field.key);
    expect(dog, contains('vaccination_details'));
    expect(equipment, isNot(contains('vaccination_details')));
    expect(
      expandedCategoryCatalog(
        'animals-dog-services',
      )!.map((field) => field.key),
      isNot(contains('breed')),
    );
  });

  test('clothing sizes stay off personal care, cosmetics, and bags', () {
    expect(
      expandedCategoryCatalog(
        'fashion-personal-care',
      )!.map((field) => field.key),
      isNot(contains('size')),
    );
    expect(
      expandedCategoryCatalog('fashion-cosmetics')!.map((field) => field.key),
      isNot(contains('size')),
    );
    expect(
      expandedCategoryCatalog('fashion-womens-bags')!.map((field) => field.key),
      contains('size'),
    );
    expect(
      expandedCategoryCatalog('fashion-shirts')!.map((field) => field.key),
      contains('size'),
    );
  });

  test('job forms stay separate and salary rules are enforced', () {
    final vacancy = expandedCategoryCatalog('jobs-vacancies')!;
    final seeker = expandedCategoryCatalog('jobs-seekers')!;
    expect(
      vacancy.where((field) => field.isRequired).map((field) => field.key),
      isEmpty,
    );
    expect(seeker.map((field) => field.key), isNot(contains('company_name')));
    expect(
      seeker.map((field) => field.key),
      isNot(contains('application_deadline')),
    );
    expect(
      jobSalaryIssue(salaryType: 'fixed', minimum: '250', maximum: ''),
      isNull,
    );
    expect(
      jobSalaryAttributes(salaryType: 'fixed', minimum: '250', maximum: ''),
      {'salary_min': 250, 'salary_max': 250},
    );
    expect(
      jobSalaryIssue(salaryType: 'range', minimum: '400', maximum: '200'),
      'invalid',
    );
    expect(
      categoryAttributeVisible('license_type', {'driving_license': 'no'}),
      isFalse,
    );
    expect(applicationsClosed('2000-01-01', DateTime(2026, 11, 11)), isTrue);
    expect(applicationsClosed('2099-01-01', DateTime(2026, 11, 11)), isFalse);
  });

  test('undisclosed nationality and the experience switch stay private', () {
    expect(
      expandedCategoryCatalog('jobs-seekers')!.map((field) => field.key),
      contains('has_experience'),
    );
    expect(
      categoryAttributeVisible('experience_years', const {
        'has_experience': 'no',
      }, slug: jobSeekerSlug),
      isFalse,
    );
    expect(
      categoryAttributeVisible('experience_years', const {
        'has_experience': 'yes',
      }, slug: jobSeekerSlug),
      isTrue,
    );
    expect(
      categoryAttributeVisible(
        'experience_years',
        const {},
        slug: 'contracting-electrical',
      ),
      isTrue,
    );
    final stored = publicListingAttributes({
      'has_experience': 'no',
      'experience_years': 4,
      'nationality_choice': 'undisclosed',
      'driving_license': 'no',
      'license_type': 'private',
      'skills': 'sales',
    });
    expect(stored.containsKey('nationality_choice'), isFalse);
    expect(stored.containsKey('has_experience'), isFalse);
    expect(stored.containsKey('experience_years'), isFalse);
    expect(stored.containsKey('license_type'), isFalse);
    expect(stored['skills'], 'sales');
    final typed = publicListingAttributes({
      'nationality_privacy': 'stated',
      'nationality_choice': '  كويتي  ',
    });
    expect(typed['nationality_choice'], 'كويتي');
    expect(typed.containsKey('nationality_privacy'), isFalse);
    final hidden = publicListingAttributes({
      'nationality_privacy': 'undisclosed',
      'nationality_choice': 'Kuwaiti',
    });
    expect(hidden.containsKey('nationality_choice'), isFalse);
    final specs = buildListingSpecs(
      attributes: {'nationality_choice': 'undisclosed', 'skills': 'sales'},
      definitions: const [],
      categorySlug: jobSeekerSlug,
    );
    expect(specs.map((spec) => spec.labelEn), isNot(contains('undisclosed')));
    expect(specs.map((spec) => spec.valueEn), isNot(contains('undisclosed')));
  });

  test(
    'category filters cover the requested families and reject a bad range',
    () {
      expect(
        browseFilterKeys('electronics-phones'),
        containsAll(['manufacturer', 'storage', 'ram']),
      );
      expect(
        browseFilterKeys('fashion-mens-shoes'),
        containsAll(['shoe_size', 'brand', 'color']),
      );
      expect(browseFilterKeys('fashion-shoes'), ['size']);
      expect(
        browseFilterKeys('furniture-living'),
        containsAll(['dimensions', 'material']),
      );
      expect(
        browseFilterKeys('animals-dogs'),
        containsAll(['species', 'breed', 'sex']),
      );
      expect(browseFilterKeys('education-english'), contains('teaching_mode'));
      expect(browseFilterKeys('services-cleaning'), contains('pricing_method'));
      expect(
        browseFilterKeys('electronics-laptops'),
        containsAll(['processor', 'ram', 'storage']),
      );
      expect(
        browseFilterKeys('electronics-routers'),
        isNot(contains('storage')),
      );
      expect(
        browseFilterKeys('electronics-smartwatches'),
        isNot(contains('ram')),
      );
      expect(
        browseFilterKeys('vehicles-used-cars'),
        containsAll(['year', 'mileage_km']),
      );
      expect(browseFilterKeys('vehicles-boats'), isNot(contains('mileage_km')));
      expect(browseFilterKeys('vehicles-engine-services'), isEmpty);
      expect(
        browseFilterKeys('electronics-services'),
        isNot(contains('storage')),
      );
      expect(
        browseFilterKeys('real-estate-apartments'),
        containsAll([
          'listing_purpose',
          'property_type',
          'bedrooms',
          'area_sqm',
        ]),
      );
      expect(browseFilterKeys('electronics-iphone'), contains('storage'));
      expect(browseFilterKeys('electronics-samsung'), contains('model'));
      final invalid = BrowseCriteria(minPrice: 20, maxPrice: 5);
      expect(invalid.hasInvalidRange, isTrue);
      final ranges = BrowseCriteria(minimums: const {'year': 2018}).ranges();
      expect(ranges['year'], {'min': 2018});
      final carried = browseCriteriaForSlug(
        'electronics-services',
        const BrowseCriteria(
          equals: {'storage': '128', 'pricing_method': 'fixed'},
          minimums: {'ram': 8},
          condition: 'used',
        ),
      );
      expect(carried.equals.keys, ['pricing_method']);
      expect(carried.minimums, isEmpty);
      expect(carried.condition, isNull);
    },
  );

  test('electronics storage filters include the market capacities', () {
    const values = [
      '8gb',
      '16gb',
      '32gb',
      '64gb',
      '128gb',
      '256gb',
      '512gb',
      '1tb',
      '2tb',
      '4tb',
      '8tb',
      'other',
    ];
    final storage = categoryAttributeCatalog(
      'electronics-phones',
    )!.firstWhere((field) => field.key == 'storage');
    expect(storage.options.map((option) => option.value), values);
    expect(storage.labelFor('en'), 'Storage capacity');
    expect(storage.labelFor('ar'), 'سعة التخزين');
    expect(
      storage.options.firstWhere((option) => option.value == '8gb').labelEn,
      '8 GB',
    );
    expect(
      storage.options
          .firstWhere((option) => option.value == '8gb')
          .labelFor('ar'),
      '8 جيجا',
    );
    expect(
      storage.options.firstWhere((option) => option.value == '8tb').labelEn,
      '8 TB',
    );
    expect(
      storage.options
          .firstWhere((option) => option.value == '4tb')
          .labelFor('ar'),
      '4 تيرا',
    );
    final choices = filterChoices(
      allLabel: 'All',
      languageCode: 'en',
      options: storage.options,
    );
    expect(choices.map((choice) => choice.$1), [null, ...values]);
    expect(choices.map((choice) => choice.$2), contains('1 TB'));
    final selected = BrowseCriteria(equals: {'storage': '1tb'});
    expect(selected.containment(), {'storage': '1tb'});
    expect(
      browseCriteriaForSlug('electronics-iphone', selected).equals['storage'],
      '1tb',
    );
    expect(
      browseCriteriaForSlug(
        'vehicles-cars',
        selected,
      ).equals.containsKey('storage'),
      isFalse,
    );
    final ram = categoryAttributeCatalog(
      'electronics-phones',
    )!.firstWhere((field) => field.key == 'ram');
    expect(ram.options.map((option) => option.value), isNot(contains('8tb')));
    expect(ram.options.map((option) => option.value), contains('8gb'));
  });

  test(
    'phones do not keep vehicle fields and new language choices are three',
    () {
      final phones = categoryAttributeCatalog('electronics-phones')!;
      expect(phones.map((field) => field.key), contains('manufacturer'));
      expect(phones.map((field) => field.key), isNot(contains('body_style')));
      final mixed = attributesForCategory('electronics-phones', [
        ...phones,
        phones.first,
      ]);
      expect(mixed.map((field) => field.key), isNot(contains('body_style')));
      final languages = expandedCategoryCatalog(
        'jobs-seekers',
      )!.firstWhere((field) => field.key == 'languages');
      expect(
        languages.options.any((option) => option.value.startsWith('hindi-')),
        isFalse,
      );
      expect(
        languages.options.any((option) => option.value == 'arabic-beginner'),
        isTrue,
      );
      expect(
        languages.options.any((option) => option.value == 'french-advanced'),
        isTrue,
      );
      expect(jobLanguagesFromStored(['arabic-basic', 'english-native']), {
        'arabic': 'beginner',
        'english': 'fluent',
      });
      expect(
        jobLanguagesToStored(
          const {'arabic': 'beginner', 'french': 'advanced'},
          const ['arabic-basic'],
        ),
        ['arabic-basic', 'french-advanced'],
      );
      final vacancy = expandedCategoryCatalog('jobs-vacancies')!;
      expect(
        vacancy.firstWhere((field) => field.key == 'nationality').type,
        ListingAttributeType.text,
      );
      expect(
        vacancy.map((field) => field.key),
        isNot(contains('nationality_choice')),
      );
      expect(
        categoryAttributeCatalog(
          'electronics-phones',
        )!.map((field) => field.key),
        isNot(contains('languages')),
      );
      expect(nationalityFieldText(['kuwaiti', 'other']), 'kuwaiti, other');
      expect(nationalityFieldText('  كويتي  '), 'كويتي');
      expect(nationalityFieldText('undisclosed'), '');
    },
  );
}
