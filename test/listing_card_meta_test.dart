import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/listing_grid.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  Ad sample({
    required String id,
    bool pinned = false,
    bool verified = false,
    String cityEn = 'Ahmadi',
    String cityAr = 'الأحمدي',
    String title = 'Blue Camry',
  }) {
    return Ad(
      id: id,
      title: title,
      price: 1500,
      currency: 'KWD',
      cityEn: cityEn,
      cityAr: cityAr,
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 11, 17),
      pinned: pinned,
      sellerVerified: verified,
      modelYear: '2023',
      mileageText: '123,456 كم',
    );
  }

  Future<void> pumpCard(
    WidgetTester tester, {
    required Ad ad,
    required Locale locale,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AdaptiveListingGrid(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: 1,
            itemBuilder: (context, index) =>
                AdCard(ad: ad, width: double.infinity),
          ),
        ),
      ),
    );
  }

  testWidgets('place and time share one row under a spaced pin', (
    tester,
  ) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      const size = Size(320, 700);
      await pumpCard(
        tester,
        ad: sample(id: 'plain-$locale'),
        locale: locale,
        size: size,
        textScale: 1.3,
      );
      final plain = tester.getSize(find.byType(AdCard));
      await pumpCard(
        tester,
        ad: sample(id: 'pinned-$locale', pinned: true, verified: true),
        locale: locale,
        size: size,
        textScale: 1.3,
      );
      expect(tester.getSize(find.byType(AdCard)), plain);
      final pin = tester.getRect(find.byKey(const Key('pinned-listing')));
      final price = tester.getRect(find.byKey(const Key('listing-card-price')));
      final title = tester.getRect(find.byKey(const Key('listing-card-title')));
      final year = tester.getRect(find.text('2023'));
      final mileage = tester.getRect(find.text('123,456 كم'));
      final calendar = tester.getRect(
        find.byIcon(Icons.calendar_today_outlined),
      );
      final speed = tester.getRect(find.byIcon(Icons.speed_outlined));
      final facts = tester.getRect(find.byKey(const Key('listing-card-facts')));
      final divider = tester.getRect(find.byType(Divider));
      expect(year.center.dy, closeTo(mileage.center.dy, 0.5));
      expect(calendar.center.dy, closeTo(speed.center.dy, 0.5));
      expect(year.center.dy, closeTo(calendar.center.dy, 0.5));
      expect(facts.bottom, closeTo(divider.top, 0.5));
      expect(divider.bottom, lessThan(price.top));
      final city = tester.getRect(find.byKey(const Key('listing-card-city')));
      final time = tester.getRect(find.byKey(const Key('listing-published')));
      final separator = tester.getRect(
        find.byKey(const Key('listing-card-meta-separator')),
      );
      expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
      final card = tester.getRect(find.byType(AdCard));
      expect(title.top - pin.bottom, greaterThanOrEqualTo(8));
      expect(title.bottom, lessThanOrEqualTo(price.top));
      expect(price.center.dx, lessThan(card.center.dx));
      expect(city.center.dx, greaterThan(price.center.dx));
      expect((city.center.dy - time.center.dy).abs(), lessThan(2));
      expect((separator.center.dy - city.center.dy).abs(), lessThan(2));
      final arabic = locale.languageCode == 'ar';
      if (arabic) {
        expect(city.center.dx, greaterThan(time.center.dx));
      } else {
        expect(city.center.dx, lessThan(time.center.dx));
      }
      final cityGap = arabic
          ? city.left - separator.right
          : separator.left - city.right;
      final timeGap = arabic
          ? separator.left - time.right
          : time.left - separator.right;
      expect(cityGap, greaterThanOrEqualTo(4));
      expect(timeGap, greaterThanOrEqualTo(4));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a missing place omits the separator', (tester) async {
    await pumpCard(
      tester,
      ad: sample(id: 'no-city', cityEn: '', cityAr: '', pinned: true),
      locale: const Locale('ar'),
    );
    expect(find.byKey(const Key('listing-card-meta-separator')), findsNothing);
    expect(find.byKey(const Key('listing-published')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long place name stays on the time row', (tester) async {
    await pumpCard(
      tester,
      ad: sample(
        id: 'long',
        pinned: true,
        cityAr: 'مدينة الكويت المنطقة التجارية الطويلة جداً',
        title: 'تويوتا كامري ٢٠٢٤ فل كامل بحالة ممتازة للبيع',
      ),
      locale: const Locale('ar'),
      size: const Size(320, 700),
      textScale: 1.3,
    );
    final city = tester.getRect(find.byKey(const Key('listing-card-city')));
    final time = tester.getRect(find.byKey(const Key('listing-published')));
    final card = tester.getRect(find.byType(AdCard));
    expect((city.center.dy - time.center.dy).abs(), lessThan(2));
    expect(city.right, lessThanOrEqualTo(card.right));
    expect(time.left, greaterThanOrEqualTo(card.left));
    expect(tester.takeException(), isNull);
  });
}
