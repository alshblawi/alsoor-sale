import '../../ads/data/ads_repository.dart';
import '../../ads/domain/ad.dart';
import '../../ads/domain/ad_page.dart';
import '../../categories/domain/ad_category.dart';

/// Homepage families after the pinned row.
///
/// Recommended has no category filter. Electronics and vehicles include
/// every nested category under that root. Services stay available to other
/// screens and are not a homepage row.
const homeElectronicsCategories = {AdCategory.electronics};

const homeVehicleCategories = {AdCategory.vehicles};

const homeServiceCategories = {AdCategory.services, AdCategory.contracting};

/// Keeps [current] when a refresh comes back empty.
///
/// A first read may be empty. A later empty read never replaces listings
/// that are already on screen. New cards are added beside the ones already
/// shown.
List<Ad> retainHomeAds(List<Ad> current, List<Ad> incoming) {
  if (incoming.isEmpty) return current;
  if (current.isEmpty) return List<Ad>.of(incoming);
  return mergeHomeAds(current, incoming);
}

/// Appends [incoming] cards that are not already in [current].
List<Ad> mergeHomeAds(List<Ad> current, Iterable<Ad> incoming) {
  final seen = {for (final ad in current) ad.id};
  return [
    ...current,
    for (final ad in incoming)
      if (ad.id.isNotEmpty && seen.add(ad.id)) ad,
  ];
}

/// One homepage carousel page.
///
/// Supabase walks every matching listing with a keyset cursor. Other
/// repositories return their existing first read and stop, which keeps
/// tests and offline fakes on a single page.
Future<KeysetPage> loadHomeSection(
  AdsRepository repository, {
  required Set<AdCategory> categories,
  bool pinnedOnly = false,
  DateTime? afterAt,
  String? afterId,
}) async {
  if (repository is HomeSectionPages) {
    return (repository as HomeSectionPages).homeSectionPage(
      rootSlugs: {for (final category in categories) category.slug},
      pinnedOnly: pinnedOnly,
      afterAt: afterAt,
      afterId: afterId,
    );
  }
  if (afterAt != null || afterId != null) {
    return const KeysetPage([], hasMore: false);
  }
  if (pinnedOnly) {
    if (repository is! PinnedListings) {
      return const KeysetPage([], hasMore: false);
    }
    final ads = await (repository as PinnedListings).fetchPinned(limit: 200);
    return KeysetPage(
      [
        for (final ad in ads)
          if (ad.pinned && !ad.sold && ad.id.isNotEmpty) ad,
      ],
      hasMore: false,
    );
  }
  if (categories.isEmpty) {
    final ads = await repository.fetchRecommended(limit: 200);
    return KeysetPage(
      [
        for (final ad in ads)
          if (!ad.sold && !ad.pinned && ad.id.isNotEmpty) ad,
      ],
      hasMore: false,
    );
  }
  if (categories.length == 1 &&
      categories.single == AdCategory.electronics) {
    final ads = await repository.fetchRecommended(limit: 200);
    return KeysetPage(
      [
        for (final ad in ads)
          if (ad.category == AdCategory.electronics && !ad.sold && !ad.pinned)
            ad,
      ],
      hasMore: false,
    );
  }
  final ads = await loadHomeCategory(repository, categories);
  return KeysetPage(
    [for (final ad in ads) if (!ad.pinned) ad],
    hasMore: false,
  );
}

/// Newest listings in [categories], one card per listing.
///
/// Callers that return every category are filtered here, so a vehicle never
/// lands in the services row.
Future<List<Ad>> loadHomeCategory(
  AdsRepository repository,
  Set<AdCategory> categories,
) async {
  final pages = await Future.wait([
    for (final category in categories) repository.fetchByCategory(category),
  ]);
  final seen = <String>{};
  final ads = <Ad>[
    for (final page in pages)
      for (final ad in page)
        if (categories.contains(ad.category) && !ad.sold && seen.add(ad.id))
          ad,
  ];
  ads.sort((a, b) {
    final left = a.rankedAt ?? a.createdAt;
    final right = b.rankedAt ?? b.createdAt;
    return right.compareTo(left);
  });
  return ads;
}
