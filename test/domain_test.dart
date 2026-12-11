import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AdCategory', () {
    test('defines the marketplace categories with unique slugs', () {
      expect(AdCategory.values.map((category) => category.slug), [
        'vehicles',
        'real-estate',
        'electronics',
        'contracting',
        'digital-stores',
        'camping',
        'sports',
        'fashion-family',
        'gifts',
        'furniture',
        'jobs',
        'services',
        'animals',
        'agriculture',
        'education',
        'fashion-toys',
        'miscellaneous',
      ]);
      final slugs = AdCategory.values.map((c) => c.slug).toSet();
      expect(slugs, hasLength(17));
      expect(AdCategory.classified, hasLength(16));
    });

    test('fromSlug round-trips and rejects unknown slugs', () {
      for (final category in AdCategory.values) {
        expect(AdCategory.fromSlug(category.slug), category);
      }
      expect(AdCategory.fromSlug('unknown'), isNull);
    });
  });

  group('LocaleController', () {
    test('fresh install and device locales always resolve to Arabic', () {
      expect(
        LocaleController.resolve(const [Locale('ar', 'KW')]),
        const Locale('ar'),
      );
      expect(
        LocaleController.resolve(const [Locale('fr'), Locale('en', 'US')]),
        const Locale('ar'),
      );
      expect(
        LocaleController.resolve(const [Locale('fr')]),
        const Locale('ar'),
      );
      expect(LocaleController.resolve(null), const Locale('ar'));
      expect(LocaleController.defaultLocale, const Locale('ar'));
    });

    test('persists the selected locale', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = LocaleController(prefs);
      // Fresh install defaults to Arabic (not null / not device).
      expect(controller.locale, const Locale('ar'));

      var notified = 0;
      controller.addListener(() => notified++);
      await controller.setLocale(const Locale('en'));

      expect(controller.locale, const Locale('en'));
      expect(notified, 1);
      expect(prefs.getString(LocaleController.storageKey), 'en');
      expect(LocaleController(prefs).locale, const Locale('en'));
    });
  });

  test('EmptyAdsRepository never returns fabricated ads', () async {
    const repository = EmptyAdsRepository();
    expect(await repository.fetchNewest(), isEmpty);
    expect(await repository.fetchRecommended(), isEmpty);
    expect(await repository.fetchByCategory(AdCategory.vehicles), isEmpty);
    expect(await repository.search('car'), isEmpty);
  });
}
