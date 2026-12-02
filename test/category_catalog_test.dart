import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/advertising_banner_section.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/domain/category_groups.dart';
import 'package:foursale_pro/features/categories/domain/category_hub.dart';
import 'package:foursale_pro/features/categories/presentation/category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_image_card.dart';
import 'package:foursale_pro/features/listings/domain/category_fields.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  test('electronics is grouped and the other catalogs stay specific', () {
    final sections = categoryHubSections(AdCategory.electronics)!;
    expect(sections.map((section) => section.nameEn), [
      'Mobile phones',
      'Computers & Tablets',
      'Cameras',
      'Games',
      'Other electronics',
    ]);
    expect(
      sections.first.tiles.map((tile) => tile.nameEn),
      containsAll(['iPhone', 'Samsung Galaxy', 'Huawei', 'Xiaomi']),
    );
    expect(
      sections.expand((section) => section.tiles).map((tile) => tile.slug),
      isNot(contains('electronics-headphones')),
    );
    expect(
      AdSubcategory.forParent(AdCategory.electronics).map((item) => item.slug),
      isNot(contains('electronics-headphones')),
    );
    expect(
      AdSubcategory.parentOf('electronics-headphones'),
      AdCategory.electronics,
    );
    expect(
      directChildSlugs('electronics'),
      isNot(contains('electronics-headphones')),
    );
    expect(
      categoryHubTiles(AdCategory.contracting).map((tile) => tile.nameEn),
      containsAll(['Pest Control', 'Plumbing', 'Building Materials']),
    );
    expect(
      categoryHubTiles(AdCategory.services).map((tile) => tile.slug),
      containsAll([
        'services-domestic-labor',
        'services-medical',
        'services-cleaning',
      ]),
    );
    expect(
      categoryHubTiles(AdCategory.camping).map((tile) => tile.nameEn),
      containsAll(['Tents', 'Generators', 'Charcoal']),
    );
    expect(
      categoryHubTiles(AdCategory.sports).map((tile) => tile.nameEn),
      containsAll(['Gyms', 'Bicycles', 'Football']),
    );

    final phone = _keys('electronics-iphone');
    expect(
      phone,
      containsAll(['storage', 'ram', 'color', 'battery_condition']),
    );
    expect(phone, isNot(contains('processor')));
    expect(phone, isNot(contains('service_area')));

    final laptop = _keys('electronics-laptops');
    expect(laptop, containsAll(['processor', 'ram', 'storage', 'graphics']));
    expect(laptop, isNot(contains('battery_condition')));

    final camera = _keys('electronics-professional-cameras');
    expect(
      camera,
      containsAll(['screen_resolution', 'lens_compatibility', 'camera_type']),
    );
    expect(camera, isNot(contains('ram')));

    final playstation = _keys('electronics-playstation');
    expect(playstation, containsAll(['platform', 'edition']));
    expect(playstation, isNot(contains('ram')));

    final handheld = _keys('electronics-desktops');
    expect(handheld, containsAll(['platform', 'edition', 'storage']));
    expect(handheld, isNot(contains('processor')));
    expect(handheld, isNot(contains('graphics')));

    final appliance = _keys('electronics-appliances');
    expect(appliance, containsAll(['manufacturer', 'capacity', 'dimensions']));
    expect(appliance, isNot(contains('storage')));

    expect(categoryAttributeCatalog('electronics-phone-numbers'), isNull);
    expect(categoryAttributeCatalog('electronics-wanted'), isNull);
    expect(
      categoryListingNoticeFor('electronics-gaming-accounts'),
      CategoryListingNotice.accountSafety,
    );
    expect(_keys('electronics-gaming-accounts'), ['platform']);
    expect(_keys('electronics-gaming-accounts'), isNot(contains('license')));

    final plumbing = _keys('contracting-plumbing');
    expect(
      plumbing,
      containsAll(['service_area', 'pricing_method', 'materials_supplied']),
    );
    expect(plumbing, isNot(contains('storage')));
    expect(plumbing, isNot(contains('manufacturer')));

    final medical = _keys('services-medical');
    expect(
      medical,
      containsAll(['service_location', 'pricing_method', 'service_duration']),
    );
    expect(medical, isNot(contains('license')));
    expect(medical, isNot(contains('verified')));
    expect(
      categoryListingNoticeFor('services-medical'),
      CategoryListingNotice.sensitiveService,
    );
    expect(
      categoryListingNoticeFor('services-domestic-labor'),
      CategoryListingNotice.sensitiveService,
    );

    expect(_keys('camping-generators'), contains('power_rating'));
    expect(_keys('camping-charcoal'), isNot(contains('power_rating')));
    expect(
      _keys('camping-tents'),
      containsAll(['offer_type', 'capacity', 'rental_duration']),
    );
    expect(_keys('sports-gyms'), contains('membership_type'));
    expect(_keys('sports-bicycles'), containsAll(['manufacturer', 'size']));
    expect(_keys('sports-bicycles'), isNot(contains('membership_type')));

    final sql = File(
      'supabase/migrations/20261111140000_category_groups.sql',
    ).readAsStringSync().toLowerCase();
    expect(sql.contains('update public.listings'), isFalse);
    expect(sql, contains('electronics-iphone'));
    expect(sql, contains('contracting-pest-control'));
    expect(sql, contains('services-medical'));
    expect(sql, contains('camping-generators'));
    expect(sql, contains('sports-gyms'));
  });

  testWidgets('electronics shows grouped flags and no home slider', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(390, 844),
      initialLocation: AppRoutes.category(AdCategory.electronics.slug),
    );
    expect(find.byType(AdvertisingBannerSection), findsNothing);
    expect(find.text('Mobile phones'), findsOneWidget);
    expect(find.text('iPhone'), findsOneWidget);
    expect(find.text('Computers & Tablets'), findsOneWidget);
    final phones = tester.getTopLeft(find.text('Mobile phones')).dy;
    final iphone = tester.getTopLeft(find.text('iPhone')).dy;
    final computers = tester.getTopLeft(find.text('Computers & Tablets')).dy;
    expect(phones, lessThan(iphone));
    expect(iphone, lessThan(computers));
    expect(tester.takeException(), isNull);
  });

  test('the generic phones leaf keeps its slug and becomes Other', () {
    final section = categoryHubSections(
      AdCategory.electronics,
    )!.firstWhere((section) => section.id == 'electronics-mobile');
    final bySlug = {for (final tile in section.tiles) tile.slug: tile};
    expect(bySlug.keys.toList(), [
      'electronics-iphone',
      'electronics-samsung',
      'electronics-huawei',
      'electronics-xiaomi',
      'electronics-phone-accessories',
      'electronics-phones',
    ]);
    expect(bySlug['electronics-phones']!.nameEn, 'Other');
    expect(bySlug['electronics-phones']!.nameAr, 'أخرى');
    expect(bySlug['electronics-iphone']!.nameEn, 'iPhone');
    expect(bySlug['electronics-iphone']!.nameAr, 'آيفون');
    expect(bySlug['electronics-samsung']!.nameEn, 'Samsung Galaxy');
    expect(bySlug['electronics-samsung']!.nameAr, 'سامسونج جالكسي');
    expect(bySlug['electronics-huawei']!.nameEn, 'Huawei');
    expect(bySlug['electronics-huawei']!.nameAr, 'هواوي');
    expect(bySlug['electronics-xiaomi']!.nameEn, 'Xiaomi');
    expect(bySlug['electronics-xiaomi']!.nameAr, 'شاومي');
    expect(
      bySlug['electronics-phone-accessories']!.nameEn,
      'Mobile Accessories',
    );
    expect(
      bySlug['electronics-phone-accessories']!.nameAr,
      'إكسسوارات الهواتف',
    );
    final leaf = AdSubcategory.values.singleWhere(
      (item) => item.slug == 'electronics-phones',
    );
    expect(leaf.nameEn, 'Other');
    expect(leaf.nameAr, 'أخرى');
    final sql = File(
      'supabase/migrations/20261116110000_rename_generic_phones_leaf.sql',
    ).readAsStringSync();
    expect(sql, contains("where slug = 'electronics-phones'"));
    expect(sql.toLowerCase(), isNot(contains('insert into')));
    expect(sql.toLowerCase(), isNot(contains('update public.listings')));
  });

  testWidgets('the replacement phones icon decodes', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Image(image: AssetImage(categoryOtherIconAsset))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Other opens the existing phones category in both languages', (
    tester,
  ) async {
    for (final locale in ['en', 'ar']) {
      await pumpApp(
        tester,
        size: const Size(390, 1200),
        preferences: {'app.locale': locale},
        initialLocation: AppRoutes.category(AdCategory.electronics.slug),
      );
      final label = locale == 'ar' ? 'أخرى' : 'Other';
      final photo = find.byKey(
        const Key('category-hub-electronics-phones'),
        skipOffstage: false,
      );
      await tester.scrollUntilVisible(
        photo,
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      CategoryImageCard? card;
      Element? labelElement;
      tester.element(photo).visitAncestorElements((ancestor) {
        final widget = ancestor.widget;
        if (widget is! CategoryImageCard) return true;
        card = widget;
        void visit(Element node) {
          final child = node.widget;
          if (child is Text && child.data == label) labelElement = node;
          node.visitChildElements(visit);
        }

        visit(ancestor);
        return false;
      });
      expect(card?.slug, 'electronics-phones');
      expect(card?.title, label);
      expect(labelElement, isNotNull);
      final labelBox = labelElement!.renderObject! as RenderBox;
      var labelCenter = labelBox.localToGlobal(
        labelBox.size.center(Offset.zero),
      );
      if (labelCenter.dy < 180) {
        await tester.drag(
          find.byType(Scrollable).first,
          Offset(0, 220 - labelCenter.dy),
        );
        await tester.pump();
        labelCenter = (labelElement!.renderObject! as RenderBox).localToGlobal(
          (labelElement!.renderObject! as RenderBox).size.center(Offset.zero),
        );
      }
      await tester.tapAt(labelCenter);
      final image = tester.widget<Image>(
        find.descendant(
          of: photo,
          matching: find.byType(Image, skipOffstage: false),
          skipOffstage: false,
        ),
      );
      expect((image.image as AssetImage).assetName, categoryOtherIconAsset);
      expect(image.fit, BoxFit.contain);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final screen = tester.widget<CategoryAdsScreen>(
        find.byType(CategoryAdsScreen),
      );
      expect(screen.slug, AdCategory.electronics.slug);
      expect(screen.subcategorySlug, 'electronics-phones');
      final location = GoRouter.of(
        tester.element(find.byType(CategoryAdsScreen)),
      ).state.uri;
      expect(
        location.path,
        AppRoutes.categoryFeed(AdCategory.electronics.slug),
      );
      expect(location.queryParameters['subcategory'], 'electronics-phones');
      expect(find.text(label), findsWidgets);
    }
  });

  test('gaming logos stay on the same slugs and discs use the new name', () {
    final tiles = gamesHubTiles;
    final bySlug = {for (final tile in tiles) tile.slug: tile};
    final slugs = tiles.map((tile) => tile.slug).toList();
    expect(
      slugs.indexOf('electronics-nintendo-switch'),
      slugs.indexOf('electronics-playstation') + 1,
    );
    expect(bySlug['electronics-playstation']!.nameEn, 'PS');
    expect(bySlug['electronics-playstation']!.nameAr, 'بلايستيشن');
    expect(bySlug['electronics-nintendo-switch']!.nameEn, 'Switch');
    expect(bySlug['electronics-nintendo-switch']!.nameAr, 'سويتش');
    expect(bySlug['electronics-xbox']!.nameEn, 'Xbox');
    expect(bySlug['electronics-gaming']!.nameEn, 'Other');
    expect(bySlug['electronics-gaming']!.nameAr, 'أخرى');
    expect(categoryPhotoAsset('electronics-gaming'), categoryOtherIconAsset);
    expect(
      bySlug['electronics-playstation']!.imageSlug,
      'electronics-playstation',
    );
    expect(
      bySlug['electronics-nintendo-switch']!.imageSlug,
      'electronics-nintendo-switch',
    );
    expect(bySlug['electronics-xbox']!.imageSlug, 'electronics-xbox');
    expect(
      bySlug['electronics-gaming-accounts']!.imageSlug,
      'electronics-gaming-accounts',
    );
    expect(
      bySlug['electronics-gaming-cards']!.imageSlug,
      'electronics-gaming-cards',
    );
    expect(
      AdSubcategory.parentOf('electronics-playstation'),
      AdCategory.electronics,
    );
    expect(bySlug['electronics-video-games']!.nameEn, 'Game Discs');
    expect(bySlug['electronics-video-games']!.nameAr, 'أشرطة العاب');
    expect(bySlug['electronics-gaming-accounts']!.nameAr, 'حسابات ألعاب');
    final stored = AdSubcategory.values.firstWhere(
      (item) => item.slug == 'electronics-video-games',
    );
    expect(stored.slug, 'electronics-video-games');
    expect(stored.nameEn, 'Game Discs');
    expect(stored.nameAr, 'أشرطة العاب');
    expect(
      categoryPhotoAsset('electronics-playstation'),
      'assets/categories/electronics-playstation.png',
    );
    expect(
      categoryPhotoAsset('electronics-xbox'),
      'assets/categories/electronics-xbox.png',
    );
    expect(
      categoryPhotoAsset('electronics-video-games'),
      'assets/categories/electronics-video-games.png',
    );
    final rename = File(
      'supabase/migrations/20261113260000_arabic_category_labels.sql',
    ).readAsStringSync();
    expect(rename, contains("slug = 'electronics-video-games'"));
    expect(rename, contains('أشرطة العاب'));
    expect(rename.toLowerCase().contains('delete from'), isFalse);
  });

  testWidgets('gaming categories show the disc name and brand assets', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(390, 844),
      preferences: const {'app.locale': 'ar', 'app.theme': 'light'},
      initialLocation: AppRoutes.category(AdCategory.electronics.slug),
    );
    await tester.scrollUntilVisible(
      find.text('أشرطة العاب'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('أشرطة العاب'), findsOneWidget);
    expect(find.text('الألعاب'), findsWidgets);
    expect(find.text('بلايستيشن'), findsOneWidget);
    expect(find.text('سويتش'), findsOneWidget);
    expect(find.text('إكس بوكس'), findsOneWidget);
    expect(find.text('أخرى'), findsWidgets);
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .whereType<AssetImage>()
        .map((image) => image.assetName)
        .toSet();
    expect(assets, contains(categoryOtherIconAsset));
    expect(assets, contains('assets/categories/electronics-playstation.png'));
    expect(
      assets,
      contains('assets/categories/electronics-nintendo-switch.png'),
    );
    expect(assets, contains('assets/categories/electronics-xbox.png'));
    expect(assets, contains('assets/categories/electronics-video-games.png'));
    expect(tester.takeException(), isNull);
  });

  test('fashion opens three groups and toys stay a separate category', () {
    expect(fashionLandingTiles.map((tile) => tile.slug), [
      'fashion-men',
      'fashion-women',
      'fashion-children',
    ]);
    expect(
      categoryGroupTiles('fashion-children')!.map((tile) => tile.slug),
      isNot(contains('fashion-toys')),
    );
    expect(
      categoryGroupTiles('fashion-men')!.map((tile) => tile.slug),
      contains('fashion-dishdasha'),
    );
    expect(AdCategory.fromSlug('fashion-toys'), AdCategory.childrensToys);
    expect(AdCategory.fromSlug('games'), isNull);
    expect(
      AdSubcategory.parentOf('electronics-playstation'),
      AdCategory.electronics,
    );
    expect(
      curatedHubTiles(AdCategory.sports)!.map((tile) => tile.slug),
      contains('sports-physiotherapy'),
    );
    expect(
      categoryPhotoAsset('vehicles-shipping'),
      'assets/categories/vehicles-shipping.png',
    );
    expect(
      categoryPhotoAsset('fashion-men'),
      'assets/categories/fashion-men.png',
    );
  });

  testWidgets('fashion shows only men, women, and kids', (tester) async {
    await pumpApp(
      tester,
      size: const Size(390, 844),
      preferences: const {'app.locale': 'ar', 'app.theme': 'light'},
      initialLocation: AppRoutes.category(AdCategory.fashionFamily.slug),
    );
    expect(find.text('الرجال'), findsOneWidget);
    expect(find.text('النساء'), findsOneWidget);
    expect(find.text('الأطفال'), findsOneWidget);
    expect(find.text('دشداشة'), findsNothing);
    expect(find.text('ملابس أطفال'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('الرجال'));
    await tester.pumpAndSettle();
    expect(find.text('دشداشة'), findsOneWidget);
    expect(find.text('فساتين'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

List<String> _keys(String slug) {
  return categoryAttributeCatalog(slug)!.map((field) => field.key).toList();
}
