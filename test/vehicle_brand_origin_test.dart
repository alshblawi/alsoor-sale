import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/attribute_choices.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_brand_origin.dart';
import 'package:foursale_pro/features/listings/domain/vehicle_listing.dart';

void main() {
  test('every selectable car brand has a verified country', () {
    final makes = attributeChoices(categorySlug: 'vehicles', key: 'make');
    expect(makes, isNotEmpty);
    for (final choice in makes) {
      if (choice.value == attributeOtherValue) {
        expect(vehicleBrandOrigins(choice.value), isEmpty);
        continue;
      }
      expect(
        vehicleBrandOrigins(choice.value),
        isNotEmpty,
        reason: choice.value,
      );
      expect(
        vehicleBrandOrigins(choice.labelAr),
        vehicleBrandOrigins(choice.value),
        reason: choice.labelAr,
      );
    }
  });

  test('every brand alias belongs to one marque', () {
    expect(vehicleBrandAliasConflicts(), isEmpty);
    final ids = vehicleBrands.map((brand) => brand.id).toSet();
    expect(ids.length, vehicleBrands.length);
  });

  test('flags classify documented brands and exclude unknown ones', () {
    expect(vehicleBrandOrigins('Toyota'), ['jp']);
    expect(vehicleBrandOrigins('تويوتا'), ['jp']);
    expect(vehicleBrandOrigins('Honda'), ['jp']);
    expect(vehicleBrandOrigins('Nissan'), ['jp']);
    expect(vehicleBrandOrigins('Ford'), ['us']);
    expect(vehicleBrandOrigins('Chevrolet'), ['us']);
    expect(vehicleBrandOrigins('Tesla'), ['us']);
    expect(vehicleBrandOrigins('BMW'), ['de']);
    expect(vehicleBrandOrigins('Mercedes-Benz'), ['de']);
    expect(vehicleBrandOrigins('مرسيدس بنز'), ['de']);
    expect(vehicleBrandOrigins('Volkswagen'), ['de']);
    expect(vehicleBrandOrigins('BYD'), ['cn']);
    expect(vehicleBrandOrigins('Geely'), ['cn']);
    expect(vehicleBrandOrigins('Chery'), ['cn']);
    expect(vehicleBrandOrigins('Volvo'), ['se']);
    expect(vehicleBrandOrigins('Ferrari'), ['it']);
    expect(vehicleBrandOrigins('Peugeot'), ['fr']);
    expect(vehicleBrandOrigins('Lynk & Co'), ['cn', 'se']);
    expect(vehicleBrandOrigins('لينك آند كو'), ['cn', 'se']);
    expect(vehicleBrandOrigins('Hyundai'), ['kr']);
    expect(vehicleBrandOrigins('هيونداي'), ['kr']);
    expect(vehicleBrandOrigins('Kia'), ['kr']);
    expect(vehicleBrandOrigins('كيا'), ['kr']);
    expect(vehicleBrandOrigins('Genesis'), ['kr']);
    expect(vehicleBrandOrigins('جينيسيس'), ['kr']);
    expect(vehicleBrandOrigins('MG'), ['gb']);
    expect(vehicleBrandOrigins('Great Wall'), ['cn']);
    expect(vehicleBrandOrigins('Haval'), ['cn']);
    expect(vehicleBrandOrigins('Acura'), isEmpty);
    expect(vehicleBrandOrigins(''), isEmpty);
    expect(vehicleBrandOrigins(null), isEmpty);
  });

  test('Germany is inside Europe and assembly country is not brand origin', () {
    expect(vehicleBrandMatchesFlag('BMW', 'de'), isTrue);
    expect(vehicleBrandMatchesFlag('BMW', 'europe'), isTrue);
    expect(vehicleBrandMatchesFlag('Volvo', 'europe'), isTrue);
    expect(vehicleBrandMatchesFlag('Volvo', 'de'), isFalse);
    expect(vehicleBrandMatchesFlag('Ferrari', 'europe'), isTrue);
    expect(vehicleBrandMatchesFlag('Peugeot', 'europe'), isTrue);
    expect(vehicleBrandMatchesFlag('Lynk & Co', 'cn'), isTrue);
    expect(vehicleBrandMatchesFlag('Lynk & Co', 'europe'), isTrue);
    expect(vehicleBrandMatchesFlag('MG', 'europe'), isTrue);
    expect(vehicleBrandMatchesFlag('MG', 'de'), isFalse);
    expect(vehicleBrandMatchesFlag('Hyundai', 'europe'), isFalse);
    expect(vehicleBrandMatchesFlag('Hyundai', 'kr'), isTrue);
    expect(vehicleBrandMatchesFlag('Kia', 'kr'), isTrue);
    expect(vehicleBrandMatchesFlag('Genesis', 'kr'), isTrue);
    expect(vehicleBrandMatchesFlag('Hyundai', 'jp'), isFalse);
    expect(vehicleBrandMatchesFlag('Toyota', 'us'), isFalse);
    expect(vehicleBrandMatchesFlag('not-a-brand', 'jp'), isFalse);
  });

  test(
    'the database predicate matches a saved origin, then a verified brand',
    () {
      final japan = vehicleOriginListingFilter('jp');
      final usa = vehicleOriginListingFilter('us');
      final germany = vehicleOriginListingFilter('de');
      final europe = vehicleOriginListingFilter('europe');
      final china = vehicleOriginListingFilter('cn');
      final korea = vehicleOriginListingFilter('kr');
      expect(japan, contains('attributes->>manufacturer_origin.eq.jp'));
      expect(japan, contains('attributes->>manufacturer_origin.is.null'));
      expect(japan, contains('ilike."toyota"'));
      expect(japan, contains('ilike."تويوتا"'));
      expect(usa, isNot(contains('ilike."toyota"')));
      expect(usa, contains('attributes->>manufacturer_origin.eq.us'));
      expect(usa, contains('ilike."ford"'));
      expect(usa, contains('ilike."tesla"'));
      expect(germany, contains('attributes->>manufacturer_origin.eq.de'));
      expect(germany, isNot(contains('eq.europe')));
      expect(germany, isNot(contains('eq.se')));
      expect(germany, contains('ilike."bmw"'));
      expect(europe, contains('attributes->>manufacturer_origin.eq.de'));
      expect(europe, contains('attributes->>manufacturer_origin.eq.se'));
      expect(europe, contains('attributes->>manufacturer_origin.eq.gb'));
      expect(europe, contains('ilike."bmw"'));
      expect(europe, contains('ilike."volvo"'));
      expect(europe, contains('ilike."ferrari"'));
      expect(europe, contains('ilike."peugeot"'));
      expect(europe, contains('ilike."mg"'));
      expect(japan, isNot(contains('ilike."hyundai"')));
      expect(japan, isNot(contains('ilike."kia"')));
      expect(germany, isNot(contains('ilike."volvo"')));
      expect(china, contains('attributes->>manufacturer_origin.eq.cn'));
      expect(china, contains('ilike."byd"'));
      expect(china, contains('ilike."lynk & co"'));
      expect(europe, contains('ilike."lynk & co"'));
      expect(japan, isNot(contains('ilike."kia"')));
      expect(korea, contains('attributes->>manufacturer_origin.eq.kr'));
      expect(korea, contains('attributes->>manufacturer_origin.is.null'));
      expect(korea, contains('ilike."kia"'));
      expect(korea, contains('ilike."hyundai"'));
      expect(korea, contains('ilike."genesis"'));
      expect(korea, contains('ilike."كيا"'));
      expect(korea, isNot(contains('eq.jp')));
      expect(europe, isNot(contains('eq.kr')));
      expect(korea, isNot(contains('ilike."toyota"')));
      expect(vehicleOriginListingFilter('zz'), isEmpty);

      final source = File(
        'lib/features/ads/data/supabase_ads_repository.dart',
      ).readAsStringSync();
      final start = source.indexOf('Future<AdPage> categoryPage');
      final end = source.indexOf('Future<List<Ad>> search');
      final method = source.substring(start, end);
      final filterAt = method.indexOf('vehicleOriginListingFilter');
      final limitAt = method.indexOf('.limit(listingPageSize)');
      expect(filterAt, greaterThan(0));
      expect(limitAt, greaterThan(filterAt));
      expect(method.indexOf('publicListingFilter()'), lessThan(limitAt));
      expect(method.indexOf("eq('country_id', countryId)"), lessThan(limitAt));
      expect(method.indexOf('carSaleSlugs'), lessThan(filterAt));
      expect(method, isNot(contains('attributes.cs.')));
      expect(carSaleSlugs, isNot(contains('vehicles-motorcycles')));
      expect(carSaleSlugs, isNot(contains('vehicles-boats')));
      expect(carSaleSlugs, isNot(contains('vehicles-parts')));
    },
  );
}
