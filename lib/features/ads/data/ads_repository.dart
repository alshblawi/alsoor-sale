import '../../categories/domain/ad_category.dart';
import '../domain/ad.dart';
import '../domain/ad_page.dart';

abstract interface class AdsRepository {
  Future<List<Ad>> fetchNewest({int limit = 20});

  Future<List<Ad>> fetchRecommended({int limit = 20});

  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  });

  Future<List<Ad>> search(String query);

  /// One active listing, or null when it is not public.
  Future<Ad?> fetchById(String id);

  /// Opens the existing listing conversation for the signed-in buyer.
  Future<void> startChat(String listingId);
}

/// Public listings an administrator has pinned, newest pin first.
abstract interface class PinnedListings {
  Future<List<Ad>> fetchPinned({int limit = 12});
}

/// Homepage carousel pages. Other screens keep their own queries.
abstract interface class HomeSectionPages {
  Future<KeysetPage> homeSectionPage({
    Set<String> rootSlugs = const {},
    bool pinnedOnly = false,
    DateTime? afterAt,
    String? afterId,
  });
}

/// Which of [ids] are still public listings that can be recommended.
///
/// A missing id was deleted or is no longer eligible. This check does not
/// delete, restore, or unpin anything.
abstract interface class RecommendationPresence {
  Future<Set<String>> liveRecommendationIds(Iterable<String> ids);
}

/// Placeholder used until a backend is connected. It intentionally returns no
/// ads so the UI never shows fabricated listings.
class EmptyAdsRepository implements AdsRepository {
  const EmptyAdsRepository();

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => const [];

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => const [];

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => const [];

  @override
  Future<List<Ad>> search(String query) async => const [];

  @override
  Future<Ad?> fetchById(String id) async => null;

  @override
  Future<void> startChat(String listingId) async {}
}
