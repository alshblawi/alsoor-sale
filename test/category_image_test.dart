import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/admin/presentation/category_image_admin.dart';
import 'package:foursale_pro/features/categories/data/category_image_catalog.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/category_image_rules.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_tile.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  test('category images accept only jpg, png, and webp up to 5 MB', () {
    expect(categoryImageIssue(bytes: 20, mime: 'image/jpeg'), isNull);
    expect(categoryImageIssue(bytes: 20, mime: 'image/png'), isNull);
    expect(categoryImageIssue(bytes: 20, mime: 'image/webp'), isNull);
    expect(categoryImageIssue(bytes: 20, mime: 'image/gif'), 'type');
    expect(
      categoryImageIssue(bytes: categoryImageMaxBytes + 1, mime: 'image/jpeg'),
      'size',
    );
    expect(categoryImageMimeForName('photo.JPEG'), 'image/jpeg');
    expect(categoryImageMimeForName('photo.heic'), isNull);
    const id = '11111111-1111-4111-8111-111111111111';
    expect(
      categoryImagePathAllowed(
        id,
        '$id/22222222-2222-4222-8222-222222222222.jpg',
      ),
      isTrue,
    );
    expect(categoryImagePathAllowed(id, 'other/$id.jpg'), isFalse);
    expect(categoryImagePathAllowed(id, '$id/../secret.jpg'), isFalse);
  });

  test(
    'a failed refresh keeps the last image and a new path replaces it',
    () async {
      var calls = 0;
      var now = DateTime.utc(2026);
      final catalog = CategoryImageCatalog(
        load: () async {
          calls += 1;
          if (calls == 1) return {'vehicles': 'https://cdn.test/one.jpg'};
          if (calls == 2) throw StateError('offline');
          return {'vehicles': 'https://cdn.test/two.jpg'};
        },
        clock: () => now,
      );
      addTearDown(catalog.dispose);

      await catalog.refresh();
      expect(catalog.urlFor('vehicles'), 'https://cdn.test/one.jpg');
      await catalog.refresh();
      expect(calls, 1);
      now = now.add(const Duration(minutes: 3));
      await catalog.refresh();
      expect(catalog.urlFor('vehicles'), 'https://cdn.test/one.jpg');
      await catalog.refresh(force: true);
      expect(catalog.urlFor('vehicles'), 'https://cdn.test/two.jpg');
      expect(catalog.urlFor('missing'), isNull);
    },
  );

  test('category image search keeps the parent and child hierarchy', () {
    const rows = [
      CategoryImageRecord(
        id: 'parent',
        slug: 'vehicles',
        nameEn: 'Vehicles',
        nameAr: 'المركبات',
      ),
      CategoryImageRecord(
        id: 'child',
        slug: 'vehicles-new-cars',
        nameEn: 'New Cars',
        nameAr: 'سيارات جديدة',
        parentId: 'parent',
        parentName: 'Vehicles',
      ),
    ];
    final found = visibleCategoryImages(rows, 'new');
    expect(found.map((row) => row.slug), ['vehicles-new-cars']);
    expect(visibleCategoryImages(rows, '').first.slug, 'vehicles');
  });

  testWidgets('a remote category image replaces the bundled photograph', (
    tester,
  ) async {
    final catalog = CategoryImageCatalog();
    addTearDown(catalog.dispose);
    catalog.replaceForTest({'vehicles': 'https://cdn.test/vehicles.jpg'});
    await pumpApp(
      tester,
      size: const Size(390, 844),
      categoryImages: catalog,
      preferences: const {'browse.guest.category': 'vehicles'},
      initialLocation: AppRoutes.categories,
    );
    expect(find.byKey(const Key('continue-browsing')), findsNothing);

    final remote = tester
        .widgetList<Image>(find.byType(Image))
        .where((image) => image.image is NetworkImage);
    expect(remote, hasLength(1));
    expect(
      (remote.single.image as NetworkImage).url,
      'https://cdn.test/vehicles.jpg',
    );

    catalog.replaceForTest({});
    await tester.pump();
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .where((image) => image.image is NetworkImage),
      isEmpty,
    );
    expect(find.byType(CategoryTile), findsNWidgets(AdCategory.values.length));
    await tester.pump();
    final pending = tester.takeException();
    expect(pending, anyOf(isNull, isA<NetworkImageLoadException>()));
  });
}
