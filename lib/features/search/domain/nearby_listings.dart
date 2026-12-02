import '../../ads/domain/ad.dart';
import 'smart_query.dart';

const nearbyRadiiKm = [1, 5, 10, 25];

/// Listings that already store a map pin, inside [radiusKm] of the user.
///
/// A missing pin is left out. This never invents a coordinate.
List<Ad> nearbyAds(
  List<Ad> ads, {
  double? latitude,
  double? longitude,
  required int radiusKm,
  String? categorySlug,
  String query = '',
}) {
  final originReady = latitude != null && longitude != null;
  if (!originReady) return const [];
  return [
    for (final ad in ads)
      if (_hasSavedPin(ad) &&
          _matchesCategory(ad, categorySlug) &&
          _matchesQuery(ad, query) &&
          distanceKm(latitude, longitude, ad.latitude!, ad.longitude!) <=
              radiusKm)
        ad,
  ];
}

bool _hasSavedPin(Ad ad) {
  final latitude = ad.latitude;
  final longitude = ad.longitude;
  if (latitude == null || longitude == null) return false;
  return latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}

bool _matchesCategory(Ad ad, String? categorySlug) {
  if (categorySlug == null || categorySlug.isEmpty) return true;
  return ad.category.slug == categorySlug;
}

bool _matchesQuery(Ad ad, String query) {
  final words = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty);
  if (words.isEmpty) return true;
  final haystack = '${ad.title} ${ad.description}'.toLowerCase();
  return words.every(haystack.contains);
}
