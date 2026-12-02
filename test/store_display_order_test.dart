import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/stores/domain/store_models.dart';
import 'package:foursale_pro/features/stores/domain/store_order.dart';

void main() {
  test('stores sort by display order then id, never by name', () {
    final stores = [
      _store(id: 'b', name: 'Amber', displayOrder: 1),
      _store(id: 'a', name: 'Zebra', displayOrder: 1),
      _store(id: 'c', name: 'متجر', displayOrder: 2),
    ];
    final ordered = [...stores]..sort(compareStoresByDisplayOrder);
    expect(ordered.map((store) => store.id), ['a', 'b', 'c']);
  });

  test('moving a store shifts the positions in between', () {
    final stores = [
      for (final id in ['a', 'b', 'c', 'd', 'e'])
        _store(id: id, name: id, displayOrder: 0),
    ];
    expect(
      moveStorePosition(stores, (store) => store.id, 'e', 2).map((store) => store.id),
      ['a', 'e', 'b', 'c', 'd'],
    );
    expect(
      moveStorePosition(stores, (store) => store.id, 'b', 5).map((store) => store.id),
      ['a', 'c', 'd', 'e', 'b'],
    );
  });
}

DigitalStore _store({
  required String id,
  required String name,
  required int displayOrder,
}) {
  return DigitalStore(
    id: id,
    ownerId: '',
    slug: id,
    name: name,
    description: '',
    themeColor: '#000000',
    contactNote: '',
    status: 'active',
    isOpen: true,
    displayOrder: displayOrder,
  );
}
