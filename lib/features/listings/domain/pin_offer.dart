/// A paid homepage pin. The crossed-out amount is the display price.
/// Payment is paused, so choosing a plan does not start a purchase.
class PinPlan {
  const PinPlan({
    required this.days,
    required this.productId,
    required this.wasPrice,
    required this.price,
    required this.percentOff,
  });

  final int days;
  final String productId;

  /// Latin digits, including while the app is in Arabic.
  final String wasPrice;
  final String price;
  final int percentOff;
}

const pinPlans = <PinPlan>[
  PinPlan(
    days: 7,
    productId: 'com.alsoor.app.pin.7d',
    wasPrice: 'KD 3.000',
    price: 'KD 0.500',
    percentOff: 83,
  ),
  PinPlan(
    days: 14,
    productId: 'com.alsoor.app.pin.14d',
    wasPrice: 'KD 6.000',
    price: 'KD 1.000',
    percentOff: 83,
  ),
  PinPlan(
    days: 30,
    productId: 'com.alsoor.app.pin.30d',
    wasPrice: 'KD 10.000',
    price: 'KD 2.000',
    percentOff: 80,
  ),
];

/// The seller wants the listing published with no pin.
class ListingPinDeclined {
  const ListingPinDeclined();
}

/// The seller chose a plan and wants to pay.
class ListingPinSelected {
  const ListingPinSelected(this.plan);

  final PinPlan plan;
}
