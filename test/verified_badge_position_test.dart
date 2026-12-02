import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/listing_grid.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  Ad sample({required String id, bool pinned = false, bool verified = false}) {
    return Ad(
      id: id,
      title: 'Blue Camry',
      price: 1500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 1, 1),
      pinned: pinned,
      sellerVerified: verified,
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

  testWidgets('a verified badge sits at the physical bottom left', (
    tester,
  ) async {
    Size? cardSize;
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await pumpCard(
        tester,
        ad: sample(id: 'plain'),
        locale: locale,
      );
      cardSize ??= tester.getSize(find.byType(AdCard));
      expect(tester.getSize(find.byType(AdCard)), cardSize);
      expect(find.byKey(const Key('blue-verified-badge')), findsNothing);

      await pumpCard(
        tester,
        ad: sample(id: 'verified', verified: true),
        locale: locale,
      );
      expect(tester.getSize(find.byType(AdCard)), cardSize);
      final card = tester.getRect(find.byType(AdCard));
      expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
      final title = tester.getRect(find.byKey(const Key('listing-card-title')));
      final price = tester.getRect(find.byKey(const Key('listing-card-price')));
      expect(title.bottom, lessThanOrEqualTo(price.top));
      expect(price.left, lessThan(card.center.dx));
      expect(price.bottom, lessThanOrEqualTo(card.bottom));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('pin and verification stay apart on a small screen', (
    tester,
  ) async {
    await pumpCard(
      tester,
      ad: sample(id: 'both', pinned: true, verified: true),
      locale: const Locale('ar'),
      size: const Size(320, 700),
      textScale: 1.3,
    );
    final card = tester.getRect(find.byType(AdCard));
    expect(find.byKey(const Key('pinned-listing')), findsOneWidget);
    expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
    expect(find.text('مثبت'), findsOneWidget);
    final price = tester.getRect(find.byKey(const Key('listing-card-price')));
    expect(price.left, lessThan(card.center.dx));
    expect(tester.takeException(), isNull);
  });
}
