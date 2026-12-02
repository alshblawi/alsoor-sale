import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/domain/category_listing_order.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

Ad _ad({
  required String id,
  required bool pinned,
  required DateTime createdAt,
  num? price,
}) {
  return Ad(
    id: id,
    title: id,
    price: price,
    currency: 'KWD',
    cityEn: '',
    cityAr: '',
    category: AdCategory.vehicles,
    createdAt: createdAt,
    pinned: pinned,
  );
}

void main() {
  test('pinned listings stay first inside the selected price order', () {
    final ordered = orderCategoryListings([
      _ad(
        id: 'regular-cheap',
        pinned: false,
        createdAt: DateTime.utc(2026, 1, 2),
        price: 10,
      ),
      _ad(
        id: 'pinned-dear',
        pinned: true,
        createdAt: DateTime.utc(2026, 1, 1),
        price: 90,
      ),
      _ad(
        id: 'regular-dear',
        pinned: false,
        createdAt: DateTime.utc(2026, 1, 3),
        price: 80,
      ),
      _ad(
        id: 'pinned-cheap',
        pinned: true,
        createdAt: DateTime.utc(2026, 1, 4),
        price: 20,
      ),
      _ad(
        id: 'pinned-cheap',
        pinned: true,
        createdAt: DateTime.utc(2026, 1, 4),
        price: 20,
      ),
    ], 'price_asc');
    expect(ordered.map((ad) => ad.id), [
      'pinned-cheap',
      'pinned-dear',
      'regular-cheap',
      'regular-dear',
    ]);
  });
}
