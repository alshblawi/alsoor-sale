/// One stored price change for a listing.
class PricePoint {
  const PricePoint({
    required this.oldPrice,
    required this.newPrice,
    required this.changedAt,
  });

  final num? oldPrice;
  final num? newPrice;
  final DateTime changedAt;

  /// Negative when the price went down.
  num? get delta => priceDelta(oldPrice, newPrice);
}

num? priceDelta(num? oldPrice, num? newPrice) {
  if (oldPrice == null || newPrice == null) return null;
  return newPrice - oldPrice;
}
