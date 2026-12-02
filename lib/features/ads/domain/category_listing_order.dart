import 'ad.dart';

/// Pinned listings stay ahead of regular ones.
///
/// Each group keeps [sort]. Price rows without a price stay at the end of
/// their group. Year and mileage keep the order already returned for that
/// group, because those values are not copied onto the card.
List<Ad> orderCategoryListings(List<Ad> ads, String sort) {
  final seen = <String>{};
  final unique = <Ad>[
    for (final ad in ads)
      if (ad.id.isEmpty || seen.add(ad.id)) ad,
  ];
  final pins = [for (final ad in unique) if (ad.pinned) ad];
  final rest = [for (final ad in unique) if (!ad.pinned) ad];
  _sortGroup(pins, sort);
  _sortGroup(rest, sort);
  return [...pins, ...rest];
}

void _sortGroup(List<Ad> ads, String sort) {
  if (sort == 'year_asc' ||
      sort == 'year_desc' ||
      sort == 'mileage_asc' ||
      sort == 'mileage_desc') {
    return;
  }
  ads.sort((a, b) {
    final compared = switch (sort) {
      'oldest' => a.createdAt.compareTo(b.createdAt),
      'price_asc' => _price(a, highWhenMissing: true).compareTo(
        _price(b, highWhenMissing: true),
      ),
      'price_desc' => _price(b, highWhenMissing: false).compareTo(
        _price(a, highWhenMissing: false),
      ),
      _ => b.createdAt.compareTo(a.createdAt),
    };
    if (compared != 0) return compared;
    return a.id.compareTo(b.id);
  });
}

num _price(Ad ad, {required bool highWhenMissing}) {
  final price = ad.onBid ? ad.currentOffer ?? ad.price : ad.price;
  if (price == null) return highWhenMissing ? 1e18 : -1e18;
  return price;
}
