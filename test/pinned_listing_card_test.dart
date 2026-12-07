import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/listing_grid.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  final pinned = Ad(
    id: 'ad-1',
    title: 'Blue Camry',
    price: 1500,
    currency: 'KWD',
    cityEn: 'Capital',
    cityAr: 'العاصمة',
    category: AdCategory.vehicles,
    createdAt: DateTime.utc(2026, 1, 1),
    pinned: true,
  );
  final plain = Ad(
    id: 'ad-2',
    title: 'Blue Camry',
    price: 1500,
    currency: 'KWD',
    cityEn: 'Capital',
    cityAr: 'العاصمة',
    category: AdCategory.vehicles,
    createdAt: DateTime.utc(2026, 1, 1),
  );

  Future<void> pumpCard(
    WidgetTester tester, {
    required Ad ad,
    required ThemeData theme,
    required Locale locale,
    Size size = const Size(390, 844),
    bool horizontal = false,
    bool compact = false,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AdaptiveListingGrid(
            asList: horizontal,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: 1,
            itemBuilder: (context, index) => AdCard(
              ad: ad,
              width: double.infinity,
              horizontal: horizontal,
              compact: compact,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('home brings the title up and hides contact pricing', (
    tester,
  ) async {
    final noPrice = Ad(
      id: 'ad-no-price',
      title: '2026 شقة للإيجار',
      price: null,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.realEstate,
      createdAt: DateTime.utc(2026, 1, 1),
      pinned: true,
    );
    await pumpCard(
      tester,
      ad: noPrice,
      theme: AppTheme.light(),
      locale: const Locale('en'),
      compact: true,
    );
    final titleFinder = find.byKey(const Key('listing-card-title'));
    final title = tester.getRect(titleFinder);
    expect(Directionality.of(tester.element(titleFinder)), TextDirection.ltr);
    expect(tester.widget<Text>(titleFinder).textDirection, TextDirection.rtl);
    expect(tester.widget<Text>(titleFinder).textAlign, TextAlign.start);
    final photo = tester.getRect(
      find.byKey(const Key('listing-card-photo-clip')),
    );
    final meta = tester.getRect(find.byKey(const Key('listing-card-meta')));
    final clip = tester.widget<ClipRRect>(
      find.byKey(const Key('home-listing-card-clip')),
    );
    final card = clip.child! as Container;
    final surface = card.decoration! as BoxDecoration;
    final border = card.foregroundDecoration! as BoxDecoration;
    expect(surface.boxShadow, isNull);
    expect(clip.borderRadius, border.borderRadius);
    expect(title.top - photo.bottom, inInclusiveRange(8, 12));
    expect(meta.top - title.bottom, greaterThanOrEqualTo(8));
    expect(find.byKey(const Key('pinned-listing')), findsOneWidget);
    expect(find.byKey(const Key('listing-card-price')), findsNothing);
    await pumpCard(
      tester,
      ad: noPrice,
      theme: AppTheme.light(),
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('listing-card-price')), findsOneWidget);
  });

  testWidgets('category row keeps the title fixed and pins at top left', (
    tester,
  ) async {
    final title = find.byKey(const Key('listing-card-title'));
    final pin = find.byKey(const Key('pinned-listing'));
    for (final locale in const [Locale('ar'), Locale('en')]) {
      await pumpCard(
        tester,
        ad: plain,
        theme: AppTheme.light(),
        locale: locale,
        horizontal: true,
      );
      final plainTitle = tester.getRect(title);
      expect(tester.widget<Text>(title).textDirection, TextDirection.ltr);
      expect(pin, findsNothing);

      await pumpCard(
        tester,
        ad: pinned,
        theme: AppTheme.light(),
        locale: locale,
        horizontal: true,
      );
      final card = tester.getRect(find.byType(AdCard));
      expect(tester.getRect(title), plainTitle);
      expect(plainTitle.top - card.top, lessThan(16));
      expect(tester.getRect(pin).left - card.left, lessThan(16));
      expect(tester.getRect(pin).top - card.top, lessThan(16));
    }
  });

  testWidgets('a pinned card is red and an ordinary card is unchanged', (
    tester,
  ) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await pumpCard(tester, ad: pinned, theme: theme, locale: locale);
        expect(find.byKey(const Key('pinned-listing')), findsOneWidget);
        expect(find.text('Pinned'), findsNothing);
        expect(find.text('مثبت'), findsOneWidget);
        final priceBox = tester.getRect(
          find.byKey(const Key('listing-card-price')),
        );
        final titleBox = tester.getRect(
          find.byKey(const Key('listing-card-title')),
        );
        expect(titleBox.bottom, lessThanOrEqualTo(priceBox.top));
        expect(priceBox.left, lessThan(titleBox.center.dx));
        final priceSize = tester
            .widget<Text>(find.byKey(const Key('listing-card-price')))
            .style
            ?.fontSize;
        final titleSize = tester
            .widget<Text>(find.byKey(const Key('listing-card-title')))
            .style
            ?.fontSize;
        expect(priceSize, greaterThan(titleSize!));
        final icon = tester.widget<Icon>(
          find.byKey(const Key('pinned-listing')),
        );
        expect(icon.color, pinnedListingRed);
        final box = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(AdCard),
                matching: find.byType(Container),
              )
              .first,
        );
        final border = box.foregroundDecoration! as BoxDecoration;
        expect(border.border, isA<Border>());
        expect((border.border! as Border).top.color, pinnedListingRed);
        final photo = find.byKey(const Key('listing-card-photo-clip'));
        final photoBounds = tester.getRect(photo);
        final cardBounds = tester.getRect(find.byType(AdCard));
        expect(photoBounds.top - cardBounds.top, 4);
        expect(photoBounds.left - cardBounds.left, 4);
        expect(cardBounds.right - photoBounds.right, 4);
        final photoClip = tester.widget<ClipRRect>(photo);
        expect(photoClip.clipBehavior, Clip.antiAliasWithSaveLayer);
        expect(
          photoClip.borderRadius.resolve(TextDirection.ltr).topLeft,
          const Radius.circular(16),
        );
        expect(tester.takeException(), isNull);

        await pumpCard(tester, ad: plain, theme: theme, locale: locale);
        expect(find.byKey(const Key('pinned-listing')), findsNothing);
        expect(find.text('مثبت'), findsNothing);
        final plainBox = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(AdCard),
                matching: find.byType(Container),
              )
              .first,
        );
        final plainBorder = plainBox.foregroundDecoration! as BoxDecoration;
        expect(
          (plainBorder.border! as Border).top.color,
          isNot(pinnedListingRed),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('a pinned phone card keeps a gap above the bottom of the grid', (
    tester,
  ) async {
    await pumpCard(
      tester,
      ad: pinned,
      theme: AppTheme.light(),
      locale: const Locale('ar'),
      size: const Size(430, 932),
    );
    final card = tester.getRect(find.byType(AdCard));
    final grid = tester.getRect(find.byKey(const Key('phone-listing-grid')));
    expect(card.bottom, lessThan(grid.bottom));
    expect(grid.bottom - card.bottom, greaterThan(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('verification and pin marks stay independent', (tester) async {
    Future<void> expectMarks(
      Ad ad, {
      required bool pin,
      required bool redBorder,
    }) async {
      await pumpCard(
        tester,
        ad: ad,
        theme: AppTheme.light(),
        locale: const Locale('en'),
      );
      expect(
        find.byKey(const Key('pinned-listing')),
        pin ? findsOneWidget : findsNothing,
      );
      expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
      expect(find.text('Verified'), findsNothing);
      expect(find.text('موثق'), findsNothing);
      expect(find.text('Pinned'), findsNothing);
      expect(find.text('مثبت'), pin ? findsOneWidget : findsNothing);
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AdCard),
              matching: find.byType(Container),
            )
            .first,
      );
      final color =
          ((box.foregroundDecoration! as BoxDecoration).border! as Border)
              .top
              .color;
      expect(color, redBorder ? pinnedListingRed : isNot(pinnedListingRed));
      expect(tester.takeException(), isNull);
    }

    await expectMarks(
      Ad(
        id: 'ad-verified-pinned',
        title: 'Blue Camry',
        price: 1500,
        currency: 'KWD',
        cityEn: 'Capital',
        cityAr: 'العاصمة',
        category: AdCategory.vehicles,
        createdAt: DateTime.utc(2026, 1, 1),
        pinned: true,
        sellerVerified: true,
      ),
      pin: true,
      redBorder: true,
    );
    await expectMarks(
      Ad(
        id: 'ad-verified',
        title: 'Blue Camry',
        price: 1500,
        currency: 'KWD',
        cityEn: 'Capital',
        cityAr: 'العاصمة',
        category: AdCategory.vehicles,
        createdAt: DateTime.utc(2026, 1, 1),
        sellerVerified: true,
      ),
      pin: false,
      redBorder: false,
    );
    await expectMarks(pinned, pin: true, redBorder: true);
    await expectMarks(plain, pin: false, redBorder: false);
  });
}
