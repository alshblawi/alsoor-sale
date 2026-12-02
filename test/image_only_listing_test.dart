import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/listings/domain/image_only_listing.dart';

void main() {
  test('photo-only categories include their children', () {
    expect(isImageOnlyListingSlug('services'), isTrue);
    expect(isImageOnlyListingSlug('services-cleaning'), isTrue);
    expect(isImageOnlyListingSlug('contracting-electrical'), isTrue);
    expect(isImageOnlyListingSlug('real-estate-offices'), isTrue);
    expect(isImageOnlyListingSlug('vehicles-tinting'), isTrue);
    expect(isImageOnlyListingSlug('vehicles-towing'), isTrue);
    expect(isImageOnlyListingSlug('vehicles-services-other'), isTrue);
    expect(isImageOnlyListingSlug('electronics'), isFalse);
    expect(isImageOnlyListingSlug('electronics-services'), isFalse);
    expect(isImageOnlyListingSlug('vehicles-cars'), isFalse);
    expect(isImageOnlyListingSlug('real-estate-apartments'), isFalse);
  });

  test('the stored title is the category name', () {
    expect(imageOnlyListingTitle('vehicles-tinting', 'en'), 'Tinting & Protection');
    expect(imageOnlyListingTitle('vehicles-tinting', 'ar'), 'تظليل وحماية');
    expect(imageOnlyListingTitle('services', 'ar'), 'خدمات');
    expect(imageOnlyListingTitle('vehicles-tinting', 'en').length, inInclusiveRange(3, 120));
  });

  test('an empty title uses the subcategory name in every category', () {
    const blocked = ['Demo', 'Service', 'نموذج', 'نموذج توضيحي'];
    for (final category in AdCategory.classified) {
      final children = AdSubcategory.forParent(category);
      if (children.isEmpty) {
        for (final language in ['en', 'ar']) {
          final title = storedListingTitle(
            typed: '',
            slug: category.slug,
            languageCode: language,
          );
          expect(
            title.runes.length,
            inInclusiveRange(3, 120),
            reason: category.slug,
          );
        }
        continue;
      }
      for (final child in children) {
        for (final language in ['en', 'ar']) {
          final title = storedListingTitle(
            typed: '',
            slug: child.slug,
            languageCode: language,
          );
          expect(title.runes.length, inInclusiveRange(3, 120), reason: child.slug);
          expect(blocked.contains(title), isFalse, reason: '${child.slug} $language');
        }
      }
    }
    expect(
      storedListingTitle(
        typed: 'Land Cruiser',
        slug: 'vehicles-used-cars',
        languageCode: 'en',
      ),
      'Land Cruiser',
    );
    expect(
      storedListingTitle(typed: '', slug: 'electronics-playstation', languageCode: 'en'),
      'PS Games',
    );
    expect(
      storedListingTitle(typed: '', slug: 'electronics-pc-ram', languageCode: 'ar'),
      isNotEmpty,
    );
  });
}
