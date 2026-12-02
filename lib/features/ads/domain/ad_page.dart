import 'ad.dart';

/// One keyset page. [hasMore] is true when the server filled the page size.
class AdPage {
  const AdPage(this.ads, {required this.hasMore});

  final List<Ad> ads;
  final bool hasMore;
}

/// Homepage carousel page. [cursorAt] and [cursorId] continue the same order.
class KeysetPage {
  const KeysetPage(
    this.ads, {
    required this.hasMore,
    this.cursorAt,
    this.cursorId,
    this.confirmed = true,
  });

  final List<Ad> ads;
  final bool hasMore;
  final DateTime? cursorAt;
  final String? cursorId;

  /// False when rows came back but none could be read. That is not proof
  /// the section has no listings.
  final bool confirmed;
}

/// Page size for public listing feeds, category grids, and search.
const int listingPageSize = 20;
