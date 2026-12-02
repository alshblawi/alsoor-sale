import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/categories/data/category_image_catalog.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/presentation/category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_image_card.dart';

void main() {
  tearDown(resetRemoteCategoryIconNames);

  test('renamed generic leaves use the shared Other icon', () {
    for (final slug in [
      'electronics-computers',
      'electronics-cameras',
      'electronics-gaming',
    ]) {
      final stored = AdSubcategory.values.singleWhere(
        (item) => item.slug == slug,
      );
      expect(stored.nameEn, 'Other');
      expect(stored.nameAr, 'أخرى');
      expect(categoryPhotoAsset(slug), categoryOtherIconAsset);
    }
    final handheld = AdSubcategory.values.singleWhere(
      (item) => item.slug == 'electronics-desktops',
    );
    expect(handheld.nameEn, 'Handheld Gaming Consoles');
    expect(handheld.nameAr, 'أجهزة الألعاب المحمولة');
    expect(
      categoryPhotoAsset('electronics-desktops'),
      'assets/categories/electronics-desktops.png',
    );
    expect(
      categoryPhotoAsset('electronics-computer-accessories'),
      'assets/categories/electronics-computer-accessories.png',
    );
    expect(
      categoryPhotoAsset('electronics-security-cameras'),
      'assets/categories/electronics-security-cameras.png',
    );
    expect(
      categoryPhotoAsset('electronics-playstation'),
      'assets/categories/electronics-playstation.png',
    );
    final sql = File(
      'supabase/migrations/20261117000000_category_leaf_renames.sql',
    ).readAsStringSync().toLowerCase();
    expect(sql, contains("slug = 'electronics-desktops'"));
    expect(sql, contains('electronics-computers'));
    expect(sql, isNot(contains('insert into public.categories')));
    expect(sql, isNot(contains('delete from public.listings')));
    expect(sql, contains('set category_id = computers.id'));
  });

  test('the existing Other subcategory uses the shared icon', () {
    final leaf = AdSubcategory.values.singleWhere(
      (item) => item.slug == 'electronics-phones',
    );
    expect(leaf.nameEn, otherCategoryNameEn);
    expect(leaf.nameAr, otherCategoryNameAr);
    expect(categoryPhotoAsset(leaf.slug), categoryOtherIconAsset);
    expect(
      categoryPhotoAsset('electronics-iphone'),
      'assets/categories/electronics-iphone.png',
    );
    expect(
      categoryPhotoAsset('electronics-phones-other'),
      'assets/categories/electronics-phones-other.png',
    );
  });

  test('a newly named Other subcategory needs no icon mapping', () {
    const created = AdSubcategory(
      slug: 'future-other',
      parent: AdCategory.electronics,
      nameEn: 'Other',
      nameAr: 'أخرى',
    );
    expect(
      AdSubcategory.values.map((item) => item.slug),
      isNot(contains(created.slug)),
    );
    expect(
      categoryPhotoAsset(
        created.slug,
        nameEn: created.nameEn,
        nameAr: created.nameAr,
      ),
      categoryOtherIconAsset,
    );
    expect(
      categoryPhotoAsset('future-english', label: created.labelFor('en')),
      categoryOtherIconAsset,
    );
    expect(
      categoryPhotoAsset('future-arabic', label: created.labelFor('ar')),
      categoryOtherIconAsset,
    );
    expect(
      categoryPhotoAsset(
        'future-phones',
        nameEn: 'Other Mobile Phones',
        nameAr: 'هواتف أخرى',
      ),
      isNull,
    );
  });

  test(
    'a refreshed Supabase category named Other ignores its own image',
    () async {
      final catalog = CategoryImageCatalog(
        load: () async => {
          'admin-other': 'https://cdn.test/custom.jpg',
          'vehicles': 'https://cdn.test/vehicles.jpg',
        },
        loadNames: () async => {
          'admin-other': const CategoryIconNames(
            nameEn: 'Other',
            nameAr: 'أخرى',
          ),
          'vehicles': const CategoryIconNames(
            nameEn: 'Vehicles',
            nameAr: 'المركبات',
          ),
        },
      );
      addTearDown(catalog.dispose);

      await catalog.refresh();
      expect(categoryPhotoAsset('admin-other'), categoryOtherIconAsset);
      expect(catalog.urlFor('admin-other'), isNull);
      expect(catalog.urlFor('vehicles'), 'https://cdn.test/vehicles.jpg');
      expect(categoryPhotoAsset('vehicles'), 'assets/categories/vehicles.png');

      catalog.replaceForTest({});
      await catalog.refresh(force: true);
      expect(categoryPhotoAsset('admin-other'), categoryOtherIconAsset);
    },
  );

  testWidgets('new Other cards show the shared icon in both themes', (
    tester,
  ) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      for (final title in ['Other', 'أخرى']) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${theme.brightness}-$title'),
            theme: theme,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 160,
                  child: CategoryImageCard(
                    slug: 'created-$title',
                    title: title,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final image = tester.widget<Image>(find.byType(Image));
        expect((image.image as AssetImage).assetName, categoryOtherIconAsset);
        expect(image.fit, BoxFit.contain);
        expect(
          tester
              .widget<ColoredBox>(find.byKey(const Key('category-photo-plate')))
              .color,
          Colors.transparent,
        );
      }
    }
  });
}

void resetRemoteCategoryIconNames() {
  replaceRemoteCategoryIconNames(const {});
}
