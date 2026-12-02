import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';

/// Writes the shared catalog the website imports.
///
/// Run `EXPORT_CATALOG=1 flutter test test/export_market_catalog_test.dart`
/// after a brand or model change. The check below fails if the file drifts.
void main() {
  final file = File('website/src/lib/market-catalog.json');

  test('shared catalog matches the listing choices', () {
    final catalog = _catalog();
    if (Platform.environment['EXPORT_CATALOG'] == '1') {
      file.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(catalog)}\n',
      );
    }
    expect(file.existsSync(), isTrue, reason: 'Run with EXPORT_CATALOG=1');
    final saved = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final apple = ((saved['models'] as Map)['phones'] as Map)['apple'] as List;
    final values = apple.map((row) => row['value']).toSet();
    expect(
      values,
      containsAll(['iphone-17-pro-max', 'iphone-6s', 'iphone-11']),
    );
    expect(
      ((saved['models'] as Map)['phones'] as Map)['huawei'],
      anyElement((row) => row['value'] == 'pura-70-pro'),
    );
    expect(
      ((saved['models'] as Map)['vehicles'] as Map)['toyota'],
      anyElement((row) => row['value'] == 'alphard'),
    );
    expect(jsonEncode(saved['keys']), jsonEncode(catalog['keys']));
    expect(
      (saved['subcategories'] as List).length,
      AdSubcategory.values.length,
    );
  });
}

Map<String, Object> _catalog() {
  const samples = {
    'phones': 'electronics-iphone',
    'tablets': 'electronics-tablets',
    'computers': 'electronics-laptops',
    'wearables': 'electronics-smartwatches',
    'tvs': 'electronics-televisions',
    'monitors': 'electronics-monitors',
    'cameras': 'electronics-digital-cameras',
    'audio': 'electronics-headphones',
    'phone-accessories': 'electronics-phone-accessories',
    'keyboards': 'electronics-pc-keyboards',
    'mice': 'electronics-pc-mice',
    'components': 'electronics-pc-processors',
    'printers': 'electronics-printers',
    'networking': 'electronics-routers',
    'navigation': 'electronics-navigation',
    'appliances': 'electronics-appliances',
    'furniture': 'furniture',
    'fashion': 'fashion-family',
    'sports': 'sports-football',
    'camping': 'camping-tents',
    'gifts': 'gifts',
    'animals': 'animals',
    'education': 'education',
    'electronics': 'electronics',
    'general': 'miscellaneous',
    'gaming': 'electronics-gaming',
    'motorcycles': 'vehicles-motorcycles',
    'marine': 'vehicles-boats',
    'trucks': 'vehicles-trucks',
    'equipment': 'vehicles-heavy-equipment',
    'food-trucks': 'vehicles-food-trucks',
    'vehicle-parts': 'vehicles-parts',
    'vehicles': 'vehicles',
  };
  const brandKeys = {'make', 'manufacturer', 'brand', 'platform'};
  const modelKeys = {'model', 'edition'};
  final brands = <String, Object>{};
  final models = <String, Object>{};
  for (final entry in samples.entries) {
    final choices = attributeChoices(categorySlug: entry.value, key: 'make');
    brands[entry.key] = _rows(choices);
    final byBrand = <String, Object>{};
    for (final brand in choices) {
      if (brand.value == attributeOtherValue) continue;
      byBrand[brand.value] = _rows(
        attributeChoices(
          categorySlug: entry.value,
          key: 'model',
          make: brand.value,
        ),
      );
    }
    models[entry.key] = byBrand;
  }
  final editions = <String, Object>{
    for (final platform in ['playstation', 'xbox', 'nintendo', 'pc'])
      platform: _rows(
        attributeChoices(
          categorySlug: 'electronics-playstation',
          key: 'edition',
          make: platform,
        ),
      ),
  };
  final keys = <String, Object>{};
  final slugs = [
    ...AdCategory.values.map((category) => category.slug),
    ...AdSubcategory.values.map((category) => category.slug),
  ];
  for (final slug in slugs) {
    final filters = browseFilterKeys(slug);
    final brand = filters.cast<String?>().firstWhere(
      brandKeys.contains,
      orElse: () => null,
    );
    final model = filters.cast<String?>().firstWhere(
      modelKeys.contains,
      orElse: () => null,
    );
    if (brand == null && model == null) continue;
    keys[slug] = {'brand': ?brand, 'model': ?model};
  }
  return {
    'brands': brands,
    'models': models,
    'editions': editions,
    'platforms': [
      {'value': 'playstation', 'en': 'PlayStation', 'ar': 'بلايستيشن'},
      {'value': 'xbox', 'en': 'Xbox', 'ar': 'إكس بوكس'},
      {'value': 'pc', 'en': 'PC', 'ar': 'كمبيوتر'},
      {'value': 'nintendo', 'en': 'Nintendo', 'ar': 'نينتندو'},
      {'value': 'mobile', 'en': 'Mobile', 'ar': 'جوال'},
    ],
    'keys': keys,
    'subcategories': [
      for (final category in AdSubcategory.values)
        {
          'slug': category.slug,
          'parent': category.parent.slug,
          'en': category.nameEn,
          'ar': category.nameAr,
        },
    ],
  };
}

List<Map<String, String>> _rows(List<AttributeChoice> choices) {
  return [
    for (final choice in choices)
      if (choice.value != attributeOtherValue)
        {'value': choice.value, 'en': choice.labelEn, 'ar': choice.labelAr},
  ];
}
