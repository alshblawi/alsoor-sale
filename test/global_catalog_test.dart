import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/domain/market_catalog.dart';
import 'package:foursale_pro/features/listings/domain/market_catalog_data.dart';

void main() {
  test(
    'brands stay inside their category and models stay inside their brand',
    () {
      final brands = marketBrandRows();
      final phones = brands['phones']!.map((row) => row.$1).toSet();
      expect(
        phones,
        containsAll(['apple', 'samsung', 'xiaomi', 'redmi', 'poco']),
      );
      expect(phones, containsAll(['meizu', 'htc', 'fairphone', 'unihertz']));
      expect(phones, isNot(contains('toyota')));
      expect(brands['appliances']!.map((row) => row.$1), contains('daikin'));
      expect(
        brands['appliances']!.map((row) => row.$1),
        isNot(contains('meizu')),
      );

      final models = marketModelRows();
      final apple = models['phones']!['apple']!.map((row) => row.$1).toSet();
      final samsung = models['phones']!['samsung']!
          .map((row) => row.$1)
          .toSet();
      expect(apple, containsAll(['iphone-14', 'iphone-11', 'iphone-se']));
      expect(samsung.intersection(apple), isEmpty);
      expect(
        models['phones']!['fairphone']!.map((row) => row.$1),
        contains('fairphone-5'),
      );
      expect(
        models['phones']!['fairphone']!.map((row) => row.$1),
        isNot(contains('iphone-11')),
      );
      expect(
        models['phones']!['redmi']!.map((row) => row.$1),
        isNot(contains('xiaomi-13')),
      );
      expect(models['appliances']!['hitachi']!.map((row) => row.$1), ['split']);
      expect(
        models['appliances']!['samsung']!.map((row) => row.$1),
        isNot(contains('iphone-11')),
      );
      expect(catalogQueryMatches('ايفون 11', 'آيفون 11', 'iphone-11'), isTrue);
    },
  );

  test('listing and story video alerts use their own limits', () {
    final arabic = lookupAppLocalizations(const Locale('ar'));
    final english = lookupAppLocalizations(const Locale('en'));
    expect(arabic.addAdTooManyPhotos, 'الحد الأقصى 5 صور لكل إعلان.');
    expect(english.addAdTooManyPhotos, 'Maximum 5 images per listing.');
    expect(arabic.addAdVideoTooLong, 'الحد الأقصى لمدة الفيديو 30 ثانية.');
    expect(english.addAdVideoTooLong, 'Maximum video duration is 30 seconds.');
    expect(
      arabic.addAdVideoRecordLimit,
      'الحد الأقصى لتسجيل الفيديو 30 ثانية. سيتوقف التسجيل عند 30 ثانية.',
    );
    expect(
      arabic.storyTooLong,
      'عذراً، الحد الأقصى لمدة الفيديو هو دقيقة واحدة.',
    );
    expect(ListingVideo.maxDurationSeconds, 30);
    expect(ListingImage.maxCount, 5);
  });
}
