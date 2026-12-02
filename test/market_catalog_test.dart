import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:foursale_pro/features/listings/domain/market_catalog.dart';

void main() {
  tearDown(MarketCatalog.debugReset);

  test('catalog search matches partial text in either language', () {
    expect(catalogQueryMatches('GAL', 'Galaxy S26', 'galaxy-s26'), isTrue);
    expect(catalogQueryMatches('سام', 'سامسونج', 'samsung'), isTrue);
    expect(catalogQueryMatches('ايفون', 'آيفون 17', 'iphone-17'), isTrue);
    expect(catalogQueryMatches('toyota', 'Nissan', 'nissan'), isFalse);
  });

  test('device families stay inside their category', () {
    final phones = _values('electronics-phones', 'manufacturer');
    expect(
      phones,
      containsAll([
        'apple',
        'samsung',
        'infinix',
        'tecno',
        'realme',
        'nothing',
        'nokia',
      ]),
    );
    expect(phones, isNot(contains('toyota')));

    final apple = _values('electronics-phones', 'model', make: 'apple');
    expect(apple, containsAll(['iphone', 'iphone-17', 'iphone-17-pro-max']));
    expect(apple, isNot(contains('macbook-pro')));

    final samsung = _values('electronics-phones', 'model', make: 'samsung');
    expect(samsung, contains('galaxy-s26'));
    expect(samsung, isNot(contains('iphone-17')));

    expect(
      _values('electronics-laptops', 'model', make: 'hp'),
      contains('pavilion'),
    );
    expect(
      _values('electronics-tablets', 'model', make: 'apple'),
      contains('ipad-pro'),
    );
    expect(
      _values('electronics-tablets', 'model', make: 'apple'),
      isNot(contains('macbook-pro')),
    );
    expect(
      _values('electronics-playstation', 'edition'),
      contains('playstation-5-pro'),
    );
    expect(
      _values('electronics-xbox', 'edition'),
      isNot(contains('playstation-5')),
    );
    expect(_values('vehicles-boats', 'make'), contains('yamaha'));
    expect(_values('vehicles-boats', 'make'), isNot(contains('toyota')));
    expect(
      _values('vehicles-motorcycles', 'model', make: 'honda'),
      contains('cbr'),
    );
    expect(
      _values('vehicles-motorcycles', 'model', make: 'honda'),
      isNot(contains('civic')),
    );
    expect(
      _values('animals-dogs', 'breed', make: 'dog'),
      contains('german-shepherd'),
    );
    expect(
      _values('animals-dogs', 'breed', make: 'dog'),
      isNot(contains('nike')),
    );
    expect(_values('furniture', 'brand'), contains('ikea'));
    expect(_values('furniture', 'brand'), isNot(contains('iphone')));
    expect(_values('fashion-mens-shoes', 'brand'), contains('splash'));
    expect(_values('camping-tents', 'manufacturer'), contains('coleman'));
    expect(_values('sports-bicycles', 'manufacturer'), contains('trek'));
    expect(
      _values('electronics-appliances', 'manufacturer'),
      contains('midea'),
    );
    expect(
      _values('electronics-appliances', 'manufacturer'),
      isNot(contains('toyota')),
    );
  });

  test('a remote row extends one brand without removing bundled models', () {
    MarketCatalog.replaceRemote(const [
      MarketCatalogRow(
        family: 'phones',
        attributeKey: 'model',
        parentValue: 'apple',
        value: 'iphone-future',
        labelEn: 'Future iPhone',
        labelAr: 'آيفون لاحق',
      ),
    ]);
    final models = _values('electronics-phones', 'model', make: 'apple');
    expect(models, containsAll(['iphone-17', 'iphone-future']));
    expect(
      _values('electronics-phones', 'model', make: 'samsung'),
      isNot(contains('iphone-future')),
    );
  });

  test('every category and subcategory catalog filter has choices', () {
    const keys = {
      'make',
      'manufacturer',
      'brand',
      'model',
      'species',
      'breed',
      'product_type',
      'equipment_type',
      'item_type',
      'furniture_type',
      'edition',
      'service_type',
      'specialty',
      'property_type',
    };
    final slugs = <String>[
      for (final category in AdCategory.values) category.slug,
      for (final category in AdCategory.values)
        for (final sub in AdSubcategory.forParent(category)) sub.slug,
    ];
    expect(slugs, containsAll(AdCategory.values.map((item) => item.slug)));
    expect(slugs.length, greaterThan(AdCategory.values.length));
    for (final slug in slugs) {
      for (final key in browseFilterKeys(slug)) {
        if (!keys.contains(key)) continue;
        final choices = attributeChoices(categorySlug: slug, key: key);
        expect(choices, isNotEmpty, reason: '$slug.$key');
        expect(
          choices.map((choice) => choice.value).toSet().length,
          choices.length,
          reason: '$slug.$key has a duplicate value',
        );
      }
    }
  });
}

List<String> _values(String slug, String key, {String? make}) {
  return attributeChoices(
    categorySlug: slug,
    key: key,
    make: make,
  ).map((choice) => choice.value).toList();
}
