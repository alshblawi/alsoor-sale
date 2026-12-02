import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/domain/listing_share.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/routing/app_routes.dart';

void main() {
  test('a share link opens the listing path and keeps both urls', () {
    final uri = Uri.parse('https://alsoor.shop/s/ad-12345678');
    expect(listingLocationFromShareUri(uri), AppRoutes.listingPath('ad-12345678'));
    expect(listingIdFromShareUri(Uri.parse('https://alsoor.shop/listings/ad-12345678')), isNull);
    expect(
      listingLocationFromShareUri(Uri.parse('alsoor:///s/ad-12345678')),
      AppRoutes.listingPath('ad-12345678'),
    );
    expect(
      listingLocationFromShareUri(Uri.parse('alsoor://s/ad-12345678')),
      AppRoutes.listingPath('ad-12345678'),
    );

    final ad = Ad(
      id: 'ad-12345678',
      title: 'Mustang',
      price: 6200,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 1, 1),
      description: 'Premium ٢٠١٥\nشرط الفحص بحسب الإعلان.',
    );
    final message = listingShareMessageFor(ad);
    expect(message, contains('Premium ٢٠١٥'));
    expect(message, contains('شرط الفحص.'));
    expect(message, isNot(contains('بحسب الإعلان')));
    expect(message, contains('6,200 KWD'));
    expect(
      message.indexOf(listingShareUrl(ad.id)),
      lessThan(message.indexOf(appStoreUrl)),
    );

    final whatsapp = whatsAppListingUri('+96550001122', message);
    expect(whatsapp.host, 'wa.me');
    expect(whatsapp.path, '/96550001122');
    expect(whatsapp.queryParameters['text'], message);
  });

  test('a listing without a price omits the price line', () {
    final ad = Ad(
      id: 'ad-12345678',
      title: 'Camera',
      price: null,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.electronics,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final lines = listingShareMessageFor(ad).split('\n');
    expect(lines, ['Camera', listingShareUrl(ad.id), appStoreUrl]);
  });
}
