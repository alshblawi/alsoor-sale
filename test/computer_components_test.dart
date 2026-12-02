import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/domain/category_groups.dart';
import 'package:foursale_pro/features/categories/domain/category_hub.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/presentation/category_hub_screen.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_image_card.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:foursale_pro/features/listings/domain/category_fields.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/scripted_chat_repository.dart';

void main() {
  test(
    'computer components sit under computers without renaming neighbors',
    () {
      final computers = categoryHubSections(
        AdCategory.electronics,
      )!.firstWhere((section) => section.id == 'electronics-computers-group');
      expect(computers.tiles.map((tile) => tile.slug), [
        'electronics-pcs',
        'electronics-tablets',
        'electronics-laptops',
        'electronics-desktops',
        'electronics-computer-accessories',
        'electronics-computers',
      ]);
      expect(computers.nameEn, 'Computers & Tablets');
      expect(computers.nameAr, 'الكمبيوترات والأجهزة اللوحية');
      final accessories = computers.tiles.firstWhere(
        (tile) => tile.slug == 'electronics-computer-accessories',
      );
      expect(accessories.nameEn, 'Computer Accessories');
      expect(accessories.nameAr, 'مستلزمات الكمبيوتر');
      expect(
        nestedCategoryParent('electronics-monitors'),
        'electronics-computer-accessories',
      );
      expect(
        AdSubcategory.values
            .singleWhere((item) => item.slug == 'electronics-monitors')
            .nameAr,
        'شاشات',
      );
      expect(
        directChildSlugs('electronics-computer-accessories'),
        accessoryChildOrder,
      );
      final components = AdSubcategory.values.singleWhere(
        (item) => item.slug == computerComponentsSlug,
      );
      expect(components.nameEn, 'Computer Components & Accessories');
      expect(components.nameAr, 'قطع الكمبيوتر');
      final parent = computers.tiles.last;
      expect(parent.slug, 'electronics-computers');
      expect(parent.nameEn, 'Other');
      expect(parent.nameAr, 'أخرى');
      expect(parent.imageSlug, 'electronics-computers');
      expect(computerComponentTiles, hasLength(15));
      expect(computerComponentTiles.map((tile) => tile.nameEn), [
        'RAM',
        'Motherboards',
        'Headphones & Headsets',
        'Storage Drives',
        'Graphics Cards',
        'USB Flash Drives',
        'Processors',
        'Power Supplies',
        'PC Cases',
        'PC Cooling',
        'Keyboards & Mice',
        'Computer Monitors',
        'Cables',
        'Network & Wi-Fi Adapters',
        'Other',
      ]);
      expect(
        computerComponentTiles.map((tile) => tile.imageSlug),
        computerComponentTiles.map((tile) => tile.slug),
      );

      final chips = feedSubcategorySlugs(
        AdCategory.electronics,
        'electronics-computer-accessories',
      );
      expect(chips.first, 'electronics-computer-accessories');
      expect(chips.skip(1), accessoryChildOrder);
      expect(
        feedSubcategorySlugs(AdCategory.electronics, computerComponentsSlug),
        isEmpty,
      );
      expect(
        feedSubcategorySlugs(AdCategory.electronics, 'electronics-iphone'),
        isEmpty,
      );
      expect(
        feedSubcategorySlugs(AdCategory.electronics, 'electronics-pc-ram'),
        isEmpty,
      );

      for (final slug in computerComponentSlugs) {
        expect(acceptedChildSlug('electronics', slug), slug);
        expect(AdSubcategory.parentOf(slug), AdCategory.electronics);
        expect(categoryAttributeCatalog(slug)!.map((field) => field.key), [
          'manufacturer',
          'model',
          'warranty',
        ]);
        expect(browseFilterKeys(slug), ['manufacturer', 'model']);
        expect(browseFilterKeys(slug), isNot(contains('mileage_km')));
        expect(browseFilterKeys(slug), isNot(contains('make')));
      }

      final sql = File(
        'supabase/migrations/20261112150000_computer_components.sql',
      ).readAsStringSync().toLowerCase();
      expect(sql.contains('update public.listings'), isFalse);
      expect(sql.contains('delete from'), isFalse);
      expect(sql, contains('on conflict (slug) do nothing'));
      expect(sql.contains('electronics-computer-accessories'), isFalse);

      final move = File(
        'supabase/migrations/20261117180000_accessory_leaves.sql',
      ).readAsStringSync().toLowerCase();
      expect(move.contains('delete from'), isFalse);
      expect(move, contains('electronics-phones-other'));
      expect(move, contains('electronics-phones'));
      expect(move, contains('is_active = false'));
      expect(move, contains('electronics-pc-microphones'));
      expect(move.contains('electronics-headphones'), isFalse);
    },
  );

  testWidgets('category labels sit below the photo and wrap', (tester) async {
    const title = 'Computer Components & Accessories';
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(theme.brightness),
          theme: theme,
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 78,
                child: CategoryImageCard(
                  slug: 'electronics-computer-components',
                  assetSlug: 'electronics-computers',
                  title: title,
                  onTap: _noop,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final image = tester.getRect(find.byType(AspectRatio));
      final label = tester.getRect(
        find.byKey(const Key('category-name-label')),
      );
      expect(label.top, greaterThanOrEqualTo(image.bottom));
      expect(label.width, lessThanOrEqualTo(78));
      expect(find.text(title), findsOneWidget);
      expect(
        tester.widget(find.byKey(const Key('category-name-label'))),
        isA<Text>(),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 78,
                child: CategoryImageCard(
                  slug: 'electronics-pc-network',
                  assetSlug: 'electronics-computers',
                  title: 'كروت شبكة وواي فاي',
                  onTap: _noop,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('كروت شبكة وواي فاي'), findsOneWidget);
  });

  testWidgets('computer accessories show component cards once', (tester) async {
    for (final locale in ['ar', 'en']) {
      for (final theme in ['light', 'dark']) {
        await _pumpFeed(
          tester,
          locale: locale,
          theme: theme,
          subcategory: 'electronics-computer-accessories',
          cards: true,
        );
        expect(
          find.byKey(const Key('category-hub-electronics-pc-ram')),
          findsOneWidget,
        );
        expect(find.text(locale == 'ar' ? 'أخرى' : 'Other'), findsOneWidget);
        expect(find.text('iPhone'), findsNothing);
        expect(find.text('آيفون'), findsNothing);
        expect(find.byType(ChoiceChip), findsNothing);
      }
    }
  });
}

Future<void> _pumpFeed(
  WidgetTester tester, {
  required String locale,
  required String theme,
  required String subcategory,
  bool cards = false,
}) async {
  SharedPreferences.setMockInitialValues({
    'app.locale': locale,
    'app.theme': theme,
  });
  final preferences = await SharedPreferences.getInstance();
  final language = Locale(locale);
  final brightness = theme == 'dark'
      ? AppTheme.dark(language)
      : AppTheme.light(language);
  await tester.pumpWidget(
    AppScope(
      dependencies: AppDependencies(
        localeController: LocaleController(preferences),
        themeController: ThemeController(preferences),
        adsRepository: const EmptyAdsRepository(),
        listingsRefresh: ListingsRefresh(),
        authController: AuthController(const UnconfiguredAuthRepository()),
        listingsRepository: const UnavailableListingsRepository(),
        accountRepository: const UnavailableAccountRepository(),
        chatRepository: ScriptedChatRepository(),
      ),
      child: MaterialApp(
        locale: language,
        theme: brightness,
        darkTheme: brightness,
        themeMode: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: cards
            ? CategoryChildGrid(key: ValueKey('$locale-$theme-$subcategory'), slug: subcategory)
            : CategoryAdsScreen(
                key: ValueKey('$locale-$theme-$subcategory'),
                slug: AdCategory.electronics.slug,
                subcategorySlug: subcategory,
              ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void _noop() {}
