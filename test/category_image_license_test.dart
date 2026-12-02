import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/categories/presentation/category_icon_scales.dart';
import 'package:foursale_pro/features/categories/presentation/category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/generated_category_photos.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_glyph.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_image_card.dart';

void main() {
  final manifestFile = File('assets/categories/IMAGE_LICENSES.json');

  test('every category is in the license manifest exactly once', () {
    final rows = _rows(manifestFile);
    final expected = {
      for (final category in AdCategory.values) category.slug,
      for (final subcategory in AdSubcategory.values) subcategory.slug,
    };
    expect(rows.map((row) => row['slug']), expected);
    expect(rows, hasLength(332));
  });

  test(
    'generated images are unique pngs and are not labeled as downloaded photos',
    () {
      final rows = _rows(manifestFile);
      final generated = [
        for (final row in rows)
          if (row['status'] == 'generated') row,
      ];
      expect(
        generated.map((row) => row['slug'] as String).toSet(),
        generatedCategoryPhotoSlugs,
      );
      final disc = rows.singleWhere(
        (row) => row['slug'] == 'electronics-video-games',
      );
      expect(disc['status'], 'generated');
      expect(disc['source'], 'ai-generated');
      expect(disc['reason'], contains('Not a downloaded photograph'));
      expect(
        File('assets/categories/electronics-video-games.png').existsSync(),
        isTrue,
      );
      expect(
        File('assets/categories/electronics-video-games.jpg').existsSync(),
        isFalse,
      );
      final hashes = <String>{};
      for (final row in generated) {
        final slug = row['slug'] as String;
        expect(row['source'], 'ai-generated', reason: slug);
        expect(
          row['reason'],
          contains('Not a downloaded photograph'),
          reason: slug,
        );
        final file = File('assets/categories/$slug.png');
        expect(file.existsSync(), isTrue, reason: slug);
        expect(
          File('assets/categories/$slug.jpg').existsSync(),
          isFalse,
          reason: slug,
        );
        expect(hashes.add(_hash(file)), isTrue, reason: slug);
        expect(
          categoryPhotoAsset(slug),
          categoryUsesSharedOtherIcon(slug: slug)
              ? categoryOtherIconAsset
              : 'assets/categories/$slug.png',
          reason: slug,
        );
        final framed = categoryUsesSharedOtherIcon(slug: slug)
            ? categoryOtherIconAsset
            : 'assets/categories/$slug.png';
        expect(
          categoryIconContentScales.containsKey(framed),
          isTrue,
          reason: slug,
        );
        expect(
          categoryIconContentScale(framed),
          inInclusiveRange(0.75, 2.2),
          reason: slug,
        );
      }
    },
  );

  test('every category maps to its own generated png', () {
    final rows = _rows(manifestFile);
    expect(rows.map((row) => row['status']), everyElement('generated'));
    for (final category in AdCategory.values) {
      expect(
        categoryPhotoAsset(category.slug),
        'assets/categories/${category.slug}.png',
      );
    }
    for (final subcategory in AdSubcategory.values) {
      expect(
        categoryPhotoAsset(subcategory.slug),
        categoryUsesSharedOtherIcon(slug: subcategory.slug)
            ? categoryOtherIconAsset
            : 'assets/categories/${subcategory.slug}.png',
        reason: subcategory.slug,
      );
    }
  });

  testWidgets('the replacement category icons load on the shared plate', (
    tester,
  ) async {
    const slugs = [
      'electronics-playstation',
      'electronics-xbox',
      'electronics-computer-accessories',
      'electronics-computer-components',
      'electronics-computers',
      'electronics-desktops',
      'electronics-video-games',
      'vehicles-rentals',
    ];
    for (final slug in slugs) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 160,
                child: CategoryImageCard(slug: slug, title: slug, onTap: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: slug);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        categoryUsesSharedOtherIcon(slug: slug)
            ? categoryOtherIconAsset
            : 'assets/categories/$slug.png',
        reason: slug,
      );
      expect(image.fit, BoxFit.contain, reason: slug);
    }
  });

  testWidgets('a licensed product photo stays visible in light and dark', (
    tester,
  ) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(theme.brightness),
          theme: theme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 160,
                child: CategoryImageCard(
                  slug: 'electronics-iphone',
                  title: 'iPhone',
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('iPhone'), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as AssetImage;
      expect(provider.assetName, 'assets/categories/electronics-iphone.png');
      expect(image.fit, BoxFit.contain);
      final plate = tester.widget<ColoredBox>(
        find.byKey(const Key('category-photo-plate')),
      );
      expect(plate.color, Colors.transparent);
    }
  });

  testWidgets('dark mode uses one plate for every category icon', (
    tester,
  ) async {
    const slugs = [
      'vehicles',
      'electronics',
      'electronics-iphone',
      'electronics-computers',
      'electronics-playstation',
      'vehicles-rentals',
    ];
    for (final brightness in Brightness.values) {
      for (final slug in slugs) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('$brightness-$slug'),
            theme: brightness == Brightness.dark
                ? AppTheme.dark()
                : AppTheme.light(),
            home: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 160,
                  child: Column(
                    children: [
                      CategoryImageCard(slug: slug, title: slug, onTap: () {}),
                      CategoryPhoto(slug: slug),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final plates = tester.widgetList<ColoredBox>(
          find.byKey(const Key('category-photo-plate')),
        );
        expect(plates, hasLength(2), reason: slug);
        for (final plate in plates) {
          expect(
            plate.color,
            Colors.transparent,
            reason: '$slug $brightness',
          );
        }
      }
    }
    expect(
      categoryPhotoPlate(Brightness.light, generated: true),
      categoryPhotoPlateLight,
    );
    expect(
      categoryPhotoPlate(Brightness.light, generated: false),
      categoryPhotoPlateLight,
    );
  });
}

List<Map<String, Object?>> _rows(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  return [
    for (final row in decoded as List) Map<String, Object?>.from(row as Map),
  ];
}

String _hash(File file) {
  final bytes = file.readAsBytesSync();
  var hash = 0;
  for (final byte in bytes) {
    hash = (hash * 33 + byte) & 0x7fffffff;
  }
  return '$hash:${bytes.length}';
}
