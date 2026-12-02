import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/stores/domain/store_money.dart';
import 'package:foursale_pro/features/stores/domain/store_pricing.dart';

void main() {
  test('KWD text keeps three decimal fils', () {
    expect(kwdToFils('2.500'), 2500);
    expect(kwdToFils('0.5'), 500);
    expect(kwdToFils('2.5001'), isNull);
    expect(filsToKwd(2000), '2.000');
  });

  test('a live percentage wins and an expired offer is ignored', () {
    final now = DateTime.utc(2026, 11, 17, 12);
    final price = storePriceFils(
      baseFils: 2500,
      productId: 'notebook',
      now: now,
      offers: [
        StoreOfferTerms(
          productIds: {'notebook'},
          startsAt: now.subtract(const Duration(days: 1)),
          endsAt: now.add(const Duration(days: 1)),
          percentOff: 20,
        ),
        StoreOfferTerms(
          productIds: {'notebook'},
          startsAt: now.subtract(const Duration(days: 10)),
          endsAt: now.subtract(const Duration(days: 1)),
          percentOff: 50,
        ),
      ],
    );
    expect(price, 2000);
  });

  test('a fixed discount cannot go below zero', () {
    final now = DateTime.utc(2026, 11, 17);
    final price = storePriceFils(
      baseFils: 400,
      productId: 'card',
      now: now,
      offers: [
        StoreOfferTerms(
          productIds: {'card'},
          startsAt: now.subtract(const Duration(hours: 1)),
          amountOffFils: 900,
        ),
      ],
    );
    expect(price, 0);
  });

  test('the banner crop stays at 3:1 inside the image', () {
    final wide = bannerCropRect(width: 900, height: 200);
    expect(wide.width / wide.height, closeTo(3, 0.001));
    expect(wide.height, 200);
    final tall = bannerCropRect(width: 300, height: 900, alignY: 1);
    expect(tall.width / tall.height, closeTo(3, 0.001));
    expect(tall.bottom, closeTo(900, 0.001));
  });

  test('completed orders cannot return to pending', () {
    expect(canMoveStoreOrder('pending', 'confirmed'), isTrue);
    expect(canMoveStoreOrder('confirmed', 'completed'), isTrue);
    expect(canMoveStoreOrder('completed', 'pending'), isFalse);
    expect(canMoveStoreOrder('cancelled', 'confirmed'), isFalse);
  });
}
