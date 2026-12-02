import 'dart:ui';

/// One promotion attached to specific products.
class StoreOfferTerms {
  const StoreOfferTerms({
    required this.productIds,
    required this.startsAt,
    this.endsAt,
    this.percentOff,
    this.amountOffFils,
  });

  final Set<String> productIds;
  final DateTime startsAt;
  final DateTime? endsAt;
  final int? percentOff;
  final int? amountOffFils;

  bool appliesTo(String productId, DateTime now) {
    if (!productIds.contains(productId)) return false;
    if (now.isBefore(startsAt)) return false;
    final end = endsAt;
    if (end != null && !now.isBefore(end)) return false;
    return percentOff != null || amountOffFils != null;
  }

  int priceFor(int baseFils) {
    final percent = percentOff;
    if (percent != null) {
      final kept = 100 - percent;
      return ((baseFils * kept) + 50) ~/ 100;
    }
    final amount = amountOffFils;
    if (amount == null) return baseFils;
    final next = baseFils - amount;
    return next < 0 ? 0 : next;
  }
}

/// The lowest live offer. An expired offer never changes the price.
int storePriceFils({
  required int baseFils,
  required String productId,
  required List<StoreOfferTerms> offers,
  required DateTime now,
}) {
  var price = baseFils;
  for (final offer in offers) {
    if (!offer.appliesTo(productId, now)) continue;
    final next = offer.priceFor(baseFils);
    if (next < price) price = next;
  }
  return price;
}

/// A 3:1 crop that stays inside the source image.
Rect bannerCropRect({
  required int width,
  required int height,
  double alignX = 0.5,
  double alignY = 0.5,
}) {
  final safeWidth = width < 1 ? 1 : width;
  final safeHeight = height < 1 ? 1 : height;
  const ratio = 3 / 1;
  final imageRatio = safeWidth / safeHeight;
  final double cropWidth;
  final double cropHeight;
  if (imageRatio > ratio) {
    cropHeight = safeHeight.toDouble();
    cropWidth = cropHeight * ratio;
  } else {
    cropWidth = safeWidth.toDouble();
    cropHeight = cropWidth / ratio;
  }
  final maxX = safeWidth - cropWidth;
  final maxY = safeHeight - cropHeight;
  final dx = alignX.isNaN ? 0.5 : alignX.clamp(0.0, 1.0);
  final dy = alignY.isNaN ? 0.5 : alignY.clamp(0.0, 1.0);
  return Rect.fromLTWH(maxX * dx, maxY * dy, cropWidth, cropHeight);
}

bool canMoveStoreOrder(String from, String to) {
  if (from == to) return true;
  return (from == 'pending' && (to == 'confirmed' || to == 'cancelled')) ||
      (from == 'confirmed' && (to == 'completed' || to == 'cancelled'));
}

/// One request key per attempt. A retry keeps it so the server cannot
/// create a second order after a lost response.
class StoreRequestKey {
  StoreRequestKey(this.value);

  final String value;
  var spent = false;

  String take() {
    spent = true;
    return value;
  }
}
