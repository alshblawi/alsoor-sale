import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/features/splash/presentation/splash_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    SplashView.languageCode = null;
  });

  group('Arabic product default', () {
    test('splash language defaults to Arabic with no lock', () {
      SplashView.languageCode = null;
      expect(splashLanguageCode(), 'ar');
      expect(splashDisplayName(), splashNameArabic);
    });

    test('LocaleController defaults to Arabic on empty prefs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = LocaleController(prefs);
      expect(controller.locale, const Locale('ar'));
      expect(LocaleController.resolve(const [Locale('en', 'US')]), const Locale('ar'));
    });

    test('never follows an English device locale list', () {
      expect(
        LocaleController.resolve(const [
          Locale('en', 'US'),
          Locale('en', 'GB'),
        ]),
        const Locale('ar'),
      );
    });
  });

  group('persistence and no-reset', () {
    test('canonical app.locale English is honored and not overwritten', () async {
      SharedPreferences.setMockInitialValues({
        LocaleController.storageKey: 'en',
      });
      final prefs = await SharedPreferences.getInstance();
      final controller = LocaleController(prefs);
      expect(controller.locale, const Locale('en'));
      expect(prefs.getString(LocaleController.storageKey), 'en');
    });

    test('legacy locale key English is honored and promoted', () async {
      SharedPreferences.setMockInitialValues({'locale': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final controller = LocaleController(prefs);
      expect(controller.locale, const Locale('en'));
      expect(prefs.getString(LocaleController.storageKey), 'en');
    });

    test('legacy app.language Arabic is honored', () async {
      SharedPreferences.setMockInitialValues({'app.language': 'ar'});
      final prefs = await SharedPreferences.getInstance();
      expect(LocaleController(prefs).locale, const Locale('ar'));
    });

    test('setLocale persists English across controller recreation', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = LocaleController(prefs);
      expect(first.locale, const Locale('ar'));
      await first.setLocale(const Locale('en'));
      expect(LocaleController(prefs).locale, const Locale('en'));
      expect(prefs.getString(LocaleController.storageKey), 'en');
    });

    test('splash lock follows saved English preference', () {
      SplashView.languageCode = 'en';
      expect(splashLanguageCode(), 'en');
      expect(splashDisplayName(), splashNameEnglish);
    });
  });
}
