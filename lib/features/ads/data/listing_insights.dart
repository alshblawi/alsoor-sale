import '../domain/ad.dart';

/// Listing details that read and record engagement.
///
/// Card feeds do not use this. A repository without it still opens details.
abstract interface class ListingInsights {
  /// Asks the server to count one view. The server keeps the 24-hour rule.
  Future<void> recordView(String listingId);

  /// Active listings in the same leaf subcategory, at most 12.
  Future<List<Ad>> relatedListings(Ad ad);
}
