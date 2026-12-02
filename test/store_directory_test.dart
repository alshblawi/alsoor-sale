import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/features/stores/data/store_repository.dart';
import 'package:foursale_pro/features/stores/domain/store_models.dart';
import 'package:foursale_pro/features/stores/presentation/store_widgets.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('the digital stores category lists published external stores', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.category('digital-stores'),
      storeRepository: _Stores(),
      preferences: const {'app.locale': 'en'},
      size: const Size(440, 956),
    );

    expect(find.text('Digital Stores'), findsWidgets);
    expect(find.text('North Shop'), findsNothing);
    expect(find.text('Harbor'), findsOneWidget);
    expect(find.byKey(const Key('store-card-harbor')), findsOneWidget);
    final tile = tester.getSize(find.byKey(const Key('store-card-harbor')));
    expect(tile.width, inInclusiveRange(70, 140));
    expect(
      find.descendant(
        of: find.byKey(const Key('store-card-harbor')),
        matching: find.byType(StoreFrameImage),
      ),
      findsOneWidget,
    );
    final paddings = tester.widgetList<Padding>(
      find.descendant(
        of: find.byKey(const Key('store-card-harbor')),
        matching: find.byType(Padding),
      ),
    );
    expect(
      paddings.where((padding) => padding.padding == const EdgeInsets.all(6)),
      isEmpty,
    );
    final card = tester.getRect(find.byKey(const Key('store-card-harbor')));
    final name = tester.getRect(find.text('Harbor'));
    expect(name.height, greaterThan(8));
    expect(name.bottom, lessThanOrEqualTo(card.bottom + 1));
  });

  testWidgets('an external store tile does not open the product catalog', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.category('digital-stores'),
      storeRepository: _ExternalStores(),
      preferences: const {'app.locale': 'en'},
      size: const Size(440, 956),
    );

    await tester.tap(find.byKey(const Key('store-card-external')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final router = GoRouter.of(
      tester.element(find.byKey(const Key('store-card-external'))),
    );
    expect(router.state.uri.path, AppRoutes.category('digital-stores'));
    expect(find.text('Visit website'), findsNothing);
  });

  testWidgets('retired store routes return to the directory', (tester) async {
    await pumpApp(
      tester,
      initialLocation: '/stores/north',
      storeRepository: _Stores(),
      preferences: const {'app.locale': 'en'},
      size: const Size(440, 956),
    );
    expect(find.text('Digital Stores'), findsWidgets);
    expect(find.text('Harbor'), findsOneWidget);
  });

  testWidgets('the directory shows the lowest display order first', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.category('digital-stores'),
      storeRepository: _OrderedStores(),
      preferences: const {'app.locale': 'en'},
      size: const Size(800, 956),
    );

    final keys = [
      'store-card-amber-a',
      'store-card-amber-b',
      'store-card-zebra',
      'store-card-cedar',
    ];
    final lefts = [
      for (final key in keys) tester.getTopLeft(find.byKey(Key(key))).dx,
    ];
    expect(lefts[0], lessThan(lefts[1]));
    expect(lefts[1], lessThan(lefts[2]));
    expect(lefts[2], lessThan(lefts[3]));
  });

  testWidgets('Arabic places position 1 at the top right of a four-column grid', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.category('digital-stores'),
      storeRepository: _RankedStores(),
      preferences: const {'app.locale': 'ar'},
      size: const Size(400, 1200),
    );

    final first = tester.getTopLeft(find.byKey(const Key('store-card-s1')));
    final fourth = tester.getTopLeft(find.byKey(const Key('store-card-s4')));
    final fifth = tester.getTopLeft(find.byKey(const Key('store-card-s5')));
    expect(first.dx, greaterThan(fourth.dx));
    expect(fifth.dy, greaterThan(first.dy));
    expect((fifth.dx - first.dx).abs(), lessThan(8));
  });
}

class _Stores extends UnavailableStoreRepository {
  @override
  Future<List<DigitalStore>> listPublic({
    String query = '',
    int offset = 0,
  }) async {
    return const [
      DigitalStore(
        id: 'store-1',
        ownerId: 'owner-1',
        slug: 'north',
        name: 'North Shop',
        description: 'Notes and files',
        themeColor: '#000000',
        contactNote: '',
        status: 'active',
        isOpen: true,
      ),
      DigitalStore(
        id: 'store-3',
        ownerId: '',
        slug: 'harbor',
        name: 'Harbor',
        description: '',
        themeColor: '#000000',
        logoPath: 'store-3/logo-a.png',
        contactNote: '',
        status: 'active',
        isOpen: true,
        storeType: 'external',
        websiteUrl: 'https://harbor.example/shop',
      ),
    ];
  }
}

class _OrderedStores extends UnavailableStoreRepository {
  @override
  Future<List<DigitalStore>> listPublic({
    String query = '',
    int offset = 0,
  }) async {
    return [
      _directoryStore(id: 'store-c', slug: 'cedar', name: 'Cedar', order: 2),
      _directoryStore(id: 'store-b', slug: 'amber-b', name: 'Amber', order: 0),
      _directoryStore(id: 'store-z', slug: 'zebra', name: 'Zebra', order: 1),
      _directoryStore(id: 'store-a', slug: 'amber-a', name: 'Amber', order: 0),
    ];
  }
}

class _RankedStores extends UnavailableStoreRepository {
  @override
  Future<List<DigitalStore>> listPublic({
    String query = '',
    int offset = 0,
  }) async {
    return [
      for (var index = 5; index >= 1; index--)
        _directoryStore(
          id: 's$index',
          slug: 's$index',
          name: 'متجر $index',
          order: index,
        ),
    ];
  }
}

DigitalStore _directoryStore({
  required String id,
  required String slug,
  required String name,
  required int order,
}) {
  return DigitalStore(
    id: id,
    ownerId: '',
    slug: slug,
    name: name,
    description: '',
    themeColor: '#000000',
    logoPath: '$id/logo.png',
    contactNote: '',
    status: 'active',
    isOpen: true,
    storeType: 'external',
    websiteUrl: 'https://$slug.example/shop',
    displayOrder: order,
  );
}

class _ExternalStores extends UnavailableStoreRepository {
  @override
  Future<List<DigitalStore>> listPublic({
    String query = '',
    int offset = 0,
  }) async {
    return const [
      DigitalStore(
        id: 'store-2',
        ownerId: 'owner-2',
        slug: 'external',
        name: 'External Shop',
        description: 'A website',
        themeColor: '#000000',
        logoPath: 'store-2/logo-a.png',
        contactNote: '',
        status: 'active',
        isOpen: true,
        storeType: 'external',
        websiteUrl: 'https://shop.example/path',
      ),
    ];
  }
}
