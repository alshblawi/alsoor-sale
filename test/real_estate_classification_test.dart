import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/domain/category_groups.dart';
import 'package:foursale_pro/features/categories/domain/category_hub.dart';
import 'package:foursale_pro/features/listings/domain/real_estate_classification.dart';

void main() {
  test('real estate shows three transaction categories and their children', () {
    expect(directChildSlugs('real-estate'), [
      realEstateSaleSlug,
      realEstateRentSlug,
      realEstateExchangeSlug,
    ]);
    expect(directChildSlugs(realEstateSaleSlug), realEstateSaleChildren);
    expect(directChildSlugs(realEstateRentSlug), realEstateRentChildren);
    expect(
      directChildSlugs(realEstateExchangeSlug),
      realEstateExchangeChildren,
    );
    expect(directChildSlugs('real-estate'), isNot(contains('real-estate-apartments')));
    expect(
      AdSubcategory.values
          .where((item) => item.slug == 'real-estate-exchange-plots')
          .single
          .nameAr,
      'قسائم',
    );
    expect(
      AdSubcategory.values.map((item) => item.nameAr).join(' '),
      isNot(contains('قسايم')),
    );

    final sale = feedSubcategorySlugs(AdCategory.realEstate, realEstateSaleSlug);
    expect(sale.first, realEstateSaleSlug);
    expect(sale.skip(1), realEstateSaleChildren);
    expect(
      categoryScopeSlugs('real-estate'),
      containsAll(retiredRealEstateSlugs),
    );
    expect(acceptedChildSlug('real-estate', 'real-estate-apartments'), 'real-estate-apartments');
  });

  test('sale, rent, and exchange stay in their own transaction', () {
    expect(
      _move(
        category: 'real-estate-villas',
        purpose: 'sale',
        type: 'house',
      ),
      'real-estate-sale-house',
    );
    expect(
      _move(
        category: 'real-estate-apartments',
        purpose: 'sale',
        type: 'apartment',
      ),
      'real-estate-sale-apartment',
    );
    expect(
      _move(category: 'real-estate-land', purpose: 'sale', type: 'land'),
      'real-estate-sale-land',
    );
    expect(
      _move(category: 'real-estate-offices', purpose: 'rent', type: 'office'),
      'real-estate-rent-commercial',
    );
    expect(
      _move(
        category: 'real-estate-apartments',
        purpose: 'rent',
        type: 'apartment',
      ),
      'real-estate-rent-apartment',
    );
    expect(
      _move(category: 'real-estate-villas', purpose: 'rent', type: 'villa'),
      'real-estate-rent-house',
    );
    expect(
      _move(category: 'real-estate', purpose: 'rent', type: 'floor'),
      'real-estate-rent-floor',
    );
    expect(
      _move(category: 'real-estate-land', purpose: 'exchange', type: 'plot'),
      'real-estate-exchange-plots',
    );
    expect(
      _move(
        category: 'real-estate',
        purpose: 'sale',
        type: 'house',
        title: 'مطلوب بيت في السالمية',
      ),
      'real-estate-sale-wanted',
    );
    expect(
      _move(
        category: 'real-estate-apartments',
        purpose: 'rent',
        type: 'apartment',
        title: 'مطلوب شقة للإيجار',
      ),
      'real-estate-rent-wanted',
    );
    expect(
      _move(
        category: 'real-estate',
        purpose: 'exchange',
        type: 'plot',
        title: 'Wanted residential plot',
      ),
      'real-estate-exchange-wanted',
    );
  });

  test('ambiguous listings are not moved', () {
    final missingPurpose = classifyRealEstateListing(
      categorySlug: 'real-estate-apartments',
      title: 'شقة واسعة',
      attributes: const {'property_type': 'apartment'},
    );
    expect(missingPurpose.safeToMove, isFalse);
    expect(missingPurpose.destinationSlug, isNull);

    final conflict = classifyRealEstateListing(
      categorySlug: 'real-estate-apartments',
      title: 'فيلا للبيع',
      attributes: const {
        'listing_purpose': 'sale',
        'property_type': 'house',
      },
    );
    expect(conflict.safeToMove, isFalse);
    expect(conflict.evidence, contains('type_conflict'));

    final rentLand = classifyRealEstateListing(
      categorySlug: 'real-estate-land',
      title: 'أرض للإيجار',
      attributes: const {'listing_purpose': 'rent', 'property_type': 'land'},
    );
    expect(rentLand.destinationSlug, isNull);

    final saleFloor = classifyRealEstateListing(
      categorySlug: 'real-estate',
      title: 'دور للبيع',
      attributes: const {'listing_purpose': 'sale', 'property_type': 'floor'},
    );
    expect(saleFloor.destinationSlug, isNull);

    final exchangeLand = classifyRealEstateListing(
      categorySlug: 'real-estate-land',
      title: 'أرض للبدل',
      attributes: const {
        'listing_purpose': 'exchange',
        'property_type': 'land',
      },
    );
    expect(exchangeLand.destinationSlug, isNull);

    final pricedOnly = classifyRealEstateListing(
      categorySlug: 'real-estate',
      title: 'عقار مميز',
      attributes: const {'price': 90000},
    );
    expect(pricedOnly.safeToMove, isFalse);
  });

  test('a known purpose with no property type uses that transaction other', () {
    final result = classifyRealEstateListing(
      categorySlug: 'real-estate',
      title: 'عقار للبيع',
      attributes: const {'listing_purpose': 'sale'},
    );
    expect(result.destinationSlug, 'real-estate-sale-other');
    expect(result.safeToMove, isTrue);
  });

  test('a farm word is used only with a known purpose and no other type', () {
    final farm = classifyRealEstateListing(
      categorySlug: 'real-estate',
      title: 'مزرعة في العبدلي',
      attributes: const {'listing_purpose': 'sale'},
    );
    expect(farm.destinationSlug, 'real-estate-sale-farm');

    final apartment = classifyRealEstateListing(
      categorySlug: 'real-estate-apartments',
      title: 'شقة قرب المزرعة',
      attributes: const {
        'listing_purpose': 'rent',
        'property_type': 'apartment',
      },
    );
    expect(apartment.destinationSlug, 'real-estate-rent-apartment');
  });

  test('exchange land becomes plots only when the title says قسائم', () {
    final plots = classifyRealEstateListing(
      categorySlug: 'real-estate-land',
      title: 'قسائم للبدل',
      attributes: const {'listing_purpose': 'exchange', 'property_type': 'land'},
    );
    expect(plots.destinationSlug, 'real-estate-exchange-plots');
  });

  test('a قسيمة follows the building described in the advertisement', () {
    final builtHouse = classifyRealEstateListing(
      categorySlug: 'real-estate-villas',
      title: 'قسيمة للبيع في المطلاع',
      description: 'بنيان دورين وربع. الدور الأرضي: 4 غرف نوم.',
      attributes: const {'listing_purpose': 'sale', 'property_type': 'house'},
    );
    expect(builtHouse.destinationSlug, 'real-estate-sale-house');

    final vacantPlot = classifyRealEstateListing(
      categorySlug: 'real-estate-land',
      title: 'قسيمة للبيع',
      description: 'أرض فضاء بدون بناء.',
      attributes: const {'listing_purpose': 'sale', 'property_type': 'land'},
    );
    expect(vacantPlot.destinationSlug, 'real-estate-sale-land');

    final builtStoredAsLand = classifyRealEstateListing(
      categorySlug: 'real-estate-land',
      title: 'قسيمة للبيع',
      description: 'دورين وغرف نوم.',
      attributes: const {'listing_purpose': 'sale', 'property_type': 'land'},
    );
    expect(builtStoredAsLand.safeToMove, isFalse);
    expect(builtStoredAsLand.evidence, contains('built_plot'));

    final plotTitleWithoutBuilding = classifyRealEstateListing(
      categorySlug: 'real-estate-villas',
      title: 'قسيمة للبيع',
      description: 'قسيمة زاوية.',
      attributes: const {'listing_purpose': 'sale', 'property_type': 'house'},
    );
    expect(plotTitleWithoutBuilding.safeToMove, isFalse);
    expect(
      plotTitleWithoutBuilding.evidence,
      contains('plot_title_without_building'),
    );
  });
}

String? _move({
  required String category,
  required String purpose,
  required String type,
  String title = 'إعلان',
}) {
  final result = classifyRealEstateListing(
    categorySlug: category,
    title: title,
    attributes: {'listing_purpose': purpose, 'property_type': type},
  );
  expect(result.safeToMove, isTrue, reason: result.evidence.join(', '));
  expect(result.confidence, 'high');
  return result.destinationSlug;
}
