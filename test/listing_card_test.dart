import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/heic_listing_image.dart';
import 'package:foursale_pro/features/ads/presentation/listing_photo_viewer.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_hub_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/features/search/presentation/search_screen.dart';

import 'helpers/pump_app.dart';

void main() {
  final camry = Ad(
    id: 'ad-1',
    title: 'Blue Camry',
    description: 'Clean car',
    price: 1500,
    currency: 'KWD',
    cityEn: 'Capital',
    cityAr: 'العاصمة',
    category: AdCategory.vehicles,
    createdAt: DateTime.utc(2026, 1, 1),
    imageUrls: const ['https://example.test/camry.jpg'],
  );

  testWidgets('image cache width rejects non-finite sizes', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (builderContext) {
            context = builderContext;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(listingCacheWidth(context, 200), 600);
    expect(listingCacheWidth(context, double.infinity), 1200);
    expect(listingCacheWidth(context, double.nan), 1200);
    expect(listingCacheWidth(context, 0), 1200);
    expect(listingCacheWidth(context, -20), 1200);
    expect(listingCacheWidth(context, 1000000), 1600);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a full-width listing card lays out its photo', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: AdCard(ad: camry, width: double.infinity),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('Blue Camry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a photo ad renders on home and in its category', (tester) async {
    final ads = ScriptedAds()..ads = [camry];

    await pumpApp(tester, adsRepository: ads);
    expect(find.byType(AdCard), findsWidgets);
    expect(find.text('Blue Camry'), findsWidgets);
    expect(find.byType(ErrorWidget), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Categories'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vehicles').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(CategoryHubScreen), findsOneWidget);
    GoRouter.of(
      tester.element(find.byType(CategoryHubScreen)),
    ).go(AppRoutes.categoryFeed(AdCategory.vehicles.slug));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryAdsScreen), findsOneWidget);
    expect(find.byType(AdCard), findsWidgets);
    expect(find.text('Blue Camry'), findsWidgets);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a photo ad renders in search', (tester) async {
    final ads = ScriptedAds()..ads = [camry];

    await pumpApp(tester, adsRepository: ads);
    await tester.tap(find.text('Search cars, apartments, phones…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Camry');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.byType(AdCard), findsWidgets);
    expect(find.text('Blue Camry'), findsWidgets);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a category shows only its own ads, newest first', (
    tester,
  ) async {
    final newer = Ad(
      id: 'ad-2',
      title: 'New Truck',
      description: 'Just listed',
      price: 4000,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 6, 1),
    );
    final phone = Ad(
      id: 'ad-3',
      title: 'Old Phone',
      description: 'Other category',
      price: 80,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.electronics,
      createdAt: DateTime.utc(2026, 8, 1),
    );
    final ads = ScriptedAds()..ads = [camry, phone, newer];

    await pumpApp(tester, adsRepository: ads);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Categories'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vehicles').hitTestable());
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.byType(CategoryHubScreen)),
    ).go(AppRoutes.categoryFeed(AdCategory.vehicles.slug));
    await tester.pumpAndSettle();

    final cards = find.descendant(
      of: find.byType(CategoryAdsScreen),
      matching: find.byType(AdCard),
    );
    expect(tester.widget<AdCard>(cards.at(0)).ad.title, 'New Truck');
    expect(tester.widget<AdCard>(cards.at(1)).ad.title, 'Blue Camry');
    expect(
      find.descendant(
        of: find.byType(CategoryAdsScreen),
        matching: find.text('Old Phone'),
      ),
      findsNothing,
    );
  });

  test('the thumbnail is the first displayable upload', () {
    final mixed = Ad(
      id: 'mixed',
      title: 'Camry',
      price: 1500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 2, 2),
      imageUrls: const [
        'https://example.test/cover.heic',
        '  ',
        'assets/categories/vehicles-cars.jpg',
        'https://example.test/camry.jpg',
        'https://example.test/interior.png',
      ],
    );
    final heicOnly = Ad(
      id: 'heic',
      title: 'Camry',
      price: 1500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 2, 2),
      imageUrls: const ['https://example.test/only.heic'],
    );

    expect(mixed.imageUrl, 'https://example.test/cover.heic');
    expect(heicOnly.imageUrl, 'https://example.test/only.heic');
    expect(camry.imageUrl, 'https://example.test/camry.jpg');
  });

  testWidgets('category cards show the upload, or the ALSOOR logo', (
    tester,
  ) async {
    final bike = Ad(
      id: 'bike',
      title: 'Night bike',
      price: 400,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      subcategorySlug: 'vehicles-motorcycles',
      createdAt: DateTime.utc(2026, 2, 1),
      imageUrls: const ['https://example.test/bike.heic'],
    );
    final car = Ad(
      id: 'car',
      title: 'Blue Camry',
      price: 1500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      subcategorySlug: 'vehicles-cars',
      createdAt: DateTime.utc(2026, 2, 2),
      imageUrls: const [
        'https://example.test/cover.heic',
        'https://example.test/camry.jpg',
      ],
    );
    final previousPreview = listingHeicPreview;
    listingHeicPreview = (url, {maxEdge}) async => _png;
    addTearDown(() => listingHeicPreview = previousPreview);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              AdCard(ad: bike),
              AdCard(ad: car),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final bikeCard = find.widgetWithText(AdCard, 'Night bike');
    final carCard = find.widgetWithText(AdCard, 'Blue Camry');
    expect(
      find.descendant(of: bikeCard, matching: find.byType(NetworkListingImage)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<NetworkListingImage>(
            find.descendant(
              of: bikeCard,
              matching: find.byType(NetworkListingImage),
            ),
          )
          .url,
      'https://example.test/bike.heic',
    );
    expect(
      find.descendant(
        of: bikeCard,
        matching: find.byKey(const Key('listing-logo-fallback')),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: carCard, matching: find.byType(NetworkListingImage)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<NetworkListingImage>(
            find.descendant(
              of: carCard,
              matching: find.byType(NetworkListingImage),
            ),
          )
          .url,
      'https://example.test/cover.heic',
    );
    expect(
      _assetNames(
        tester,
      ).where((name) => name.startsWith('assets/categories/')),
      isEmpty,
    );
    expect(_assetNames(tester), contains('assets/icons/alsoor_sale_icon.png'));
  });
}

final _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

Iterable<String> _assetNames(WidgetTester tester) {
  return tester
      .widgetList<Image>(find.byType(Image))
      .map((image) => image.image)
      .whereType<AssetImage>()
      .map((image) => image.assetName);
}

class ScriptedAds implements AdsRepository {
  List<Ad> ads = const [];

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async =>
      ads.take(limit).toList();

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async =>
      ads.take(limit).toList();

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => ads.where((ad) => ad.category == category).toList();

  @override
  Future<List<Ad>> search(String query) async {
    final needle = query.toLowerCase();
    return ads.where((ad) => ad.title.toLowerCase().contains(needle)).toList();
  }

  @override
  Future<Ad?> fetchById(String id) async {
    for (final ad in ads) {
      if (ad.id == id) return ad;
    }
    return null;
  }

  @override
  Future<void> startChat(String listingId) async {}
}
