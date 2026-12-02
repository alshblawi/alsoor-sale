import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/domain/category_groups.dart';
import 'package:foursale_pro/features/categories/domain/category_hub.dart';
import 'package:foursale_pro/features/categories/presentation/category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_group_heading.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  test('a selected category shows only its own children', () {
    expect(directChildSlugs('electronics-iphone'), isEmpty);
    expect(directChildSlugs('electronics-samsung'), isEmpty);
    expect(directChildSlugs('electronics-xiaomi'), isEmpty);
    expect(
      feedSubcategorySlugs(AdCategory.electronics, 'electronics-iphone'),
      isEmpty,
    );
    expect(
      feedSubcategorySlugs(AdCategory.electronics, 'electronics-samsung'),
      isEmpty,
    );
    expect(
      feedSubcategorySlugs(AdCategory.electronics, 'electronics-xiaomi'),
      isEmpty,
    );

    final phones = feedSubcategorySlugs(AdCategory.electronics, null);
    expect(phones.first, isNull);
    expect(phones, contains('electronics-iphone'));
    expect(phones, contains('electronics-samsung'));
    expect(phones, contains('electronics-xiaomi'));
    expect(phones, contains('electronics-pcs'));
    expect(phones, isNot(contains(computerComponentsSlug)));
    expect(phones, isNot(contains('electronics-monitors')));
    expect(phones, isNot(contains('electronics-pc-ram')));
    expect(phones, isNot(contains('electronics-pc-graphics')));

    final accessories = feedSubcategorySlugs(
      AdCategory.electronics,
      'electronics-computer-accessories',
    );
    expect(accessories.first, 'electronics-computer-accessories');
    expect(accessories.skip(1), accessoryChildOrder);
    expect(accessories, isNot(contains('electronics-iphone')));
    expect(accessories, isNot(contains(computerComponentsSlug)));
    expect(accessories.toSet(), hasLength(accessories.length));

    for (final tile in computerComponentTiles) {
      final visible = accessoryChildOrder.contains(tile.slug);
      expect(
        feedSubcategorySlugs(AdCategory.electronics, tile.slug),
        isEmpty,
        reason: tile.slug,
      );
      expect(
        nestedCategoryParent(tile.slug),
        'electronics-computer-accessories',
      );
      expect(categoryScopeSlugs(tile.slug), [tile.slug]);
      expect(
        categoryPhotoAsset(tile.slug),
        tile.nameEn == 'Other'
            ? categoryOtherIconAsset
            : 'assets/categories/${tile.slug}.png',
      );
      expect(visible || preservedAccessorySlugs.contains(tile.slug), isTrue);
    }
    expect(
      categoryScopeSlugs('electronics-computer-accessories'),
      containsAll([
        'electronics-computer-accessories',
        ...accessoryChildOrder,
        ...preservedAccessorySlugs,
      ]),
    );

    final agriculture = directChildSlugs('agriculture');
    expect(agriculture, contains('contracting-garden-design'));
    expect(agriculture, isNot(contains('contracting-landscaping')));
    expect(
      agricultureHubTiles.map((tile) => tile.slug),
      isNot(contains('contracting-landscaping')),
    );

    for (final category in AdCategory.values) {
      final open = feedSubcategorySlugs(category, null);
      if (directChildSlugs(category.slug).isEmpty) {
        expect(open, isEmpty, reason: category.slug);
        continue;
      }
      expect(open.first, isNull, reason: category.slug);
      expect(
        open.skip(1),
        directChildSlugs(category.slug),
        reason: category.slug,
      );
      for (final child in open.skip(1)) {
        expect(child, isNotNull);
        final nested = feedSubcategorySlugs(category, child);
        final grandchildren = directChildSlugs(child!);
        if (grandchildren.isEmpty) {
          expect(nested, isEmpty, reason: child);
        } else {
          expect(nested.first, child, reason: child);
          expect(nested.skip(1), grandchildren, reason: child);
        }
      }
    }

    final leaves = [
      for (final item in AdSubcategory.values)
        if (directChildSlugs(item.slug).isEmpty) item.slug,
    ];
    expect(leaves, contains('electronics-iphone'));
    expect(leaves, contains('vehicles-used-cars'));
    expect(leaves.length, greaterThan(20));
  });

  testWidgets('phone feeds do not offer sibling brands', (tester) async {
    for (final locale in ['ar', 'en']) {
      for (final theme in ['light', 'dark']) {
        await pumpApp(
          tester,
          size: const Size(430, 900),
          preferences: {'app.locale': locale, 'app.theme': theme},
          initialLocation: AppRoutes.categoryFeed(
            AdCategory.electronics.slug,
            subcategory: 'electronics-iphone',
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('subcategory-all')), findsNothing);
        expect(
          find.byKey(const Key('subcategory-electronics-samsung')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('subcategory-electronics-xiaomi')),
          findsNothing,
        );
        expect(find.byKey(const Key('open-filters')), findsNothing);
        expect(find.byKey(const Key('category-sort')), findsOneWidget);
        expect(find.text(locale == 'ar' ? 'آيفون' : 'iPhone'), findsWidgets);
      }
    }
  });

  testWidgets('group headings are boxed and category names are plain text', (
    tester,
  ) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        final label = direction == TextDirection.rtl
            ? 'الهواتف'
            : 'Mobile phones';
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${theme.brightness.name}-${direction.name}'),
            theme: theme,
            darkTheme: theme,
            themeMode: theme.brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            home: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 280,
                    child: CategoryGroupHeading(label: label),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final box = tester.widget<DecoratedBox>(
          find.byKey(const Key('category-group-heading')),
        );
        final decoration = box.decoration as BoxDecoration;
        expect(decoration.border, isNotNull);
        expect(decoration.boxShadow, isNull);
        expect(decoration.borderRadius, BorderRadius.circular(8));
        final fill = decoration.color!;
        if (theme.brightness == Brightness.dark) {
          expect(fill, const Color(0xFF18181B));
        } else {
          expect(fill, const Color(0xFFFFFFFF));
        }
        final bounds = tester.getRect(
          find.byKey(const Key('category-group-heading')),
        );
        final text = tester.getRect(find.text(label));
        expect(text.width, lessThan(bounds.width));
        final slot = tester.getRect(find.byType(SizedBox).first);
        expect(bounds.width, lessThan(slot.width - 24));
        expect(bounds.height, lessThan(56));
        if (direction == TextDirection.rtl) {
          expect(bounds.right, closeTo(slot.right, 1));
          expect(
            text.right,
            closeTo(bounds.right - CategoryGroupHeading.horizontalPadding, 1),
          );
        } else {
          expect(bounds.left, closeTo(slot.left, 1));
          expect(
            text.left,
            closeTo(bounds.left + CategoryGroupHeading.horizontalPadding, 1),
          );
        }
      }
    }
  });
}
