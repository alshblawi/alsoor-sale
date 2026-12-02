import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/search/domain/nearby_listings.dart';

Ad _ad(String id, AdCategory category, {double? latitude, double? longitude}) {
  return Ad(
    id: id,
    title: id,
    price: 10,
    currency: 'KWD',
    cityEn: 'Kuwait City',
    cityAr: 'مدينة الكويت',
    category: category,
    createdAt: DateTime.utc(2026, 11, 1),
    latitude: latitude,
    longitude: longitude,
  );
}

void main() {
  test('nearby keeps saved pins and drops listings without coordinates', () {
    final ads = [
      _ad('near', AdCategory.vehicles, latitude: 29.34, longitude: 48.00),
      _ad('far', AdCategory.vehicles, latitude: 25.20, longitude: 55.27),
      _ad('missing', AdCategory.electronics),
      _ad('service', AdCategory.services, latitude: 29.33, longitude: 47.99),
    ];
    final pins = nearbyAds(
      ads,
      latitude: 29.3759,
      longitude: 47.9774,
      radiusKm: 10,
      categorySlug: 'vehicles',
    );
    expect(pins.map((ad) => ad.id), ['near']);
    expect(
      nearbyAds(
        ads,
        latitude: 29.3759,
        longitude: 47.9774,
        radiusKm: 25,
      ).map((ad) => ad.id),
      ['near', 'service'],
    );
    expect(
      nearbyAds(ads, radiusKm: 25).map((ad) => ad.id),
      isEmpty,
    );
    expect(
      nearbyAds(
        ads,
        latitude: 29.3759,
        longitude: 47.9774,
        radiusKm: 25,
        query: 'service',
      ).map((ad) => ad.id),
      ['service'],
    );
  });
}
