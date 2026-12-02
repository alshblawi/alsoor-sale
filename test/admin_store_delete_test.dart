import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/features/admin/presentation/admin_stores_screen.dart';
import 'package:foursale_pro/features/stores/data/store_repository.dart';
import 'package:foursale_pro/features/stores/domain/store_models.dart';
import 'package:foursale_pro/features/stores/presentation/store_widgets.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('permanent deletion asks, then removes only the chosen store', (
    tester,
  ) async {
    final stores = _AdminStores();
    await pumpApp(
      tester,
      router: _router(),
      storeRepository: stores,
      preferences: const {'app.locale': 'ar'},
      size: const Size(440, 956),
    );
    await tester.pumpAndSettle();

    expect(find.text('حذف المتجر'), findsNWidgets(2));
    expect(find.text('Harbor'), findsOneWidget);
    expect(find.text('North Shop'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-store-delete-store-a')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-store-delete-dialog')), findsOneWidget);
    expect(find.text('حذف المتجر نهائياً'), findsOneWidget);
    expect(
      find.text(
        'هل أنت متأكد من حذف هذا المتجر نهائياً؟ لا يمكن التراجع عن هذا الإجراء.',
      ),
      findsOneWidget,
    );
    expect(find.text('إلغاء'), findsOneWidget);
    expect(find.text('حذف نهائي'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-store-delete-cancel')));
    await tester.pumpAndSettle();
    expect(stores.deleted, isEmpty);
    expect(find.text('Harbor'), findsOneWidget);
    expect(find.text('North Shop'), findsOneWidget);

    final before = StoreDirectoryRefresh.tick.value;
    await tester.tap(find.byKey(const Key('admin-store-delete-store-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-store-delete-confirm')));
    await tester.pumpAndSettle();

    expect(stores.deleted, ['store-a']);
    expect(StoreDirectoryRefresh.tick.value, before + 1);
    expect(find.text('Harbor'), findsNothing);
    expect(find.text('North Shop'), findsOneWidget);
    expect(find.text('حذف المتجر'), findsOneWidget);
  });

  testWidgets('hiding a store does not delete it', (tester) async {
    final stores = _AdminStores();
    await pumpApp(
      tester,
      router: _router(),
      storeRepository: stores,
      preferences: const {'app.locale': 'ar'},
      size: const Size(440, 956),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('admin-store-status-hidden-store-a')),
    );
    await tester.pumpAndSettle();

    expect(stores.deleted, isEmpty);
    expect(stores.published, [(id: 'store-a', published: false)]);
    expect(find.text('Harbor'), findsOneWidget);
    expect(find.text('North Shop'), findsOneWidget);
    expect(
      find.byKey(const Key('admin-store-status-published-store-a')),
      findsOneWidget,
    );
  });
}

GoRouter _router() {
  return GoRouter(
    initialLocation: '/admin-stores',
    routes: [
      GoRoute(
        path: '/admin-stores',
        builder: (_, _) => const AdminStoresScreen(),
      ),
    ],
  );
}

class _AdminStores extends UnavailableStoreRepository {
  final deleted = <String>[];
  final published = <({String id, bool published})>[];
  final _rows = <DigitalStore>[
    const DigitalStore(
      id: 'store-a',
      ownerId: '',
      slug: 'harbor',
      name: 'Harbor',
      description: '',
      themeColor: '#000000',
      logoPath: 'store-a/logo-a.png',
      contactNote: '',
      status: 'active',
      isOpen: true,
      storeType: 'external',
      websiteUrl: 'https://harbor.example/shop',
    ),
    const DigitalStore(
      id: 'store-b',
      ownerId: '',
      slug: 'north',
      name: 'North Shop',
      description: '',
      themeColor: '#000000',
      logoPath: 'store-b/logo-b.png',
      contactNote: '',
      status: 'active',
      isOpen: true,
      storeType: 'external',
      websiteUrl: 'https://north.example/shop',
    ),
  ];

  @override
  Future<List<DigitalStore>> adminStores() async => List.of(_rows);

  @override
  Future<List<StoreReport>> reports() async => const [];

  @override
  Future<void> deleteStore(String id) async {
    deleted.add(id);
    _rows.removeWhere((store) => store.id == id);
  }

  @override
  Future<void> saveExternalStore({
    String? id,
    required String name,
    required String websiteUrl,
    required bool published,
    int displayOrder = 0,
    List<int>? logoBytes,
    String? logoContentType,
    String? logoPath,
  }) async {
    this.published.add((id: id ?? '', published: published));
    final index = _rows.indexWhere((store) => store.id == id);
    if (index < 0) return;
    final current = _rows[index];
    _rows[index] = DigitalStore(
      id: current.id,
      ownerId: current.ownerId,
      slug: current.slug,
      name: current.name,
      description: current.description,
      themeColor: current.themeColor,
      logoPath: current.logoPath,
      contactNote: current.contactNote,
      status: published ? 'active' : 'suspended',
      isOpen: current.isOpen,
      storeType: current.storeType,
      websiteUrl: current.websiteUrl,
      displayOrder: current.displayOrder,
    );
  }
}
