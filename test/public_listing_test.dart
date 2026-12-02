import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/data/public_listing.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';

import 'helpers/pump_app.dart';

void main() {
  const now = '2026-06-01T00:00:00Z';
  final clock = DateTime.parse(now);

  test('active listings keep photos in order and an optional video', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-1',
        'title': 'Blue Camry',
        'description': 'Clean car',
        'price_kwd': '1500.000',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'latitude': 29.376,
        'longitude': 47.978,
        'cities': {'name_en': 'Capital', 'name_ar': 'العاصمة'},
        'categories': {'slug': 'vehicles'},
        'listing_media': [
          {
            'media_type': 'image',
            'storage_path': 'ad-1/second.jpg',
            'position': 1,
          },
          {
            'media_type': 'image',
            'storage_path': 'ad-1/first.jpg',
            'position': 0,
          },
          {
            'media_type': 'video',
            'storage_path': 'ad-1/clip.mp4',
            'position': null,
          },
        ],
      },
      publicUrl: (bucket, path) => '$bucket/$path',
      now: clock,
    );

    expect(ad, isNotNull);
    expect(ad!.price, 1500);
    expect(ad.imageUrls, [
      'listing-images/ad-1/first.jpg',
      'listing-images/ad-1/second.jpg',
    ]);
    expect(ad.imageUrl, 'listing-images/ad-1/first.jpg');
    expect(ad.videoUrl, 'listing-videos/ad-1/clip.mp4');
    expect(ad.latitude, 29.376);
    expect(ad.cityFor('ar'), 'العاصمة');
    expect(ad.category, AdCategory.vehicles);
    expect(ad.subcategorySlug, isNull);
    expect(ad.contactPhone, isNull);
    expect(ad.sellerName, isEmpty);
  });

  test('a published gcc number and public seller name are kept', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-2',
        'title': 'Blue Camry',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'owner_id': 'seller-1',
        'contact_phone': '+96551234567',
        'contact_phone_published': true,
        'categories': {'slug': 'vehicles'},
        'profiles': {'display_name': 'Nora', 'bio': 'Cars'},
      },
      publicUrl: (bucket, path) => path,
      now: clock,
    );

    expect(ad?.contactPhone, '+96551234567');
    expect(ad?.sellerName, 'Nora');
    expect(ad?.sellerBio, 'Cars');
    expect(ad?.ownerId, 'seller-1');
  });

  test('an unpublished number stays off the listing', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-3',
        'title': 'Blue Camry',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'contact_phone': '+96551234567',
        'contact_phone_published': false,
        'categories': {'slug': 'vehicles'},
      },
      publicUrl: (bucket, path) => path,
      now: clock,
    );

    expect(ad?.contactPhone, isNull);
  });

  test('detail attributes and a safe avatar are kept', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-4',
        'title': 'Blue Camry',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'attributes': {'make': 'toyota', 'mileage_km': ''},
        'categories': {
          'slug': 'vehicles',
          'category_attributes': [
            {
              'key': 'make',
              'label_en': 'Make',
              'label_ar': 'الشركة المصنعة',
              'sort_order': 1,
            },
          ],
        },
        'profiles': {
          'display_name': 'Nora',
          'avatar_path': 'seller-1/photo.jpg',
        },
        'companies': {'name_en': 'Nora Cars', 'name_ar': 'سيارات نورة'},
      },
      publicUrl: (bucket, path) => '$bucket/$path',
      now: clock,
    );

    expect(ad?.sellerAvatarUrl, 'avatars/seller-1/photo.jpg');
    expect(ad?.companyNameFor('ar'), 'سيارات نورة');
    expect(ad?.specs.single.valueEn, 'Toyota');
    expect(
      parsePublicListing(
        {
          'id': 'ad-5',
          'title': 'Blue Camry',
          'status': 'active',
          'expires_at': '2026-06-08T00:00:00Z',
          'created_at': now,
          'categories': {'slug': 'vehicles'},
          'profiles': {'avatar_path': '../secret'},
        },
        publicUrl: (bucket, path) => '$bucket/$path',
        now: clock,
      )?.sellerAvatarUrl,
      isNull,
    );
  });

  test('the feed keeps the advertiser photo, including HEIC', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-photos',
        'title': 'Blue Camry',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'categories': {'slug': 'vehicles-cars'},
        'listing_media': [
          {
            'media_type': 'image',
            'storage_path': 'ad-photos/cover.heic',
            'position': 0,
            'mime_type': 'image/heic',
          },
          {
            'media_type': 'image',
            'storage_path': '   ',
            'position': 1,
            'mime_type': 'image/jpeg',
          },
          {
            'media_type': 'image',
            'storage_path': 'ad-photos/showroom.jpg',
            'position': 2,
            'mime_type': 'image/jpeg',
          },
          {
            'media_type': 'image',
            'storage_path': 'ad-photos/detail.png',
            'position': 3,
            'mime_type': 'image/png',
          },
          {
            'media_type': 'video',
            'storage_path': 'ad-photos/clip.mp4',
            'mime_type': 'video/mp4',
          },
        ],
      },
      publicUrl: (bucket, path) => '$bucket/$path',
      now: clock,
    );

    expect(ad?.imageUrls, [
      'listing-images/ad-photos/cover.heic',
      'listing-images/ad-photos/showroom.jpg',
      'listing-images/ad-photos/detail.png',
    ]);
    expect(ad?.imageUrl, 'listing-images/ad-photos/cover.heic');
    expect(isHeicListingUrl(ad!.imageUrl!), isTrue);
    expect(
      parsePublicListing(
        {
          'id': 'ad-heic',
          'title': 'Blue Camry',
          'status': 'active',
          'expires_at': '2026-06-08T00:00:00Z',
          'created_at': now,
          'categories': {'slug': 'vehicles'},
          'listing_media': [
            {
              'media_type': 'image',
              'storage_path': 'ad-heic/only',
              'position': 0,
              'mime_type': 'image/heic',
            },
          ],
        },
        publicUrl: (bucket, path) => '$bucket/$path',
        now: clock,
      )?.imageUrl,
      'listing-images/ad-heic/only',
    );
    expect(isDisplayableListingPhoto('photo.webp', 'image/webp'), isTrue);
    expect(isDisplayableListingPhoto('photo.heic', 'image/heic'), isTrue);
    expect(isDisplayableListingPhoto('photo.heic', ''), isTrue);
    expect(isDisplayableListingPhoto('../secret.jpg', 'image/jpeg'), isFalse);
  });

  test('a subcategory listing stays public under its parent category', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-cars',
        'title': 'Blue Camry',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'categories': {'slug': 'vehicles-cars'},
      },
      publicUrl: (bucket, path) => path,
      now: clock,
    );

    expect(ad?.category, AdCategory.vehicles);
    expect(AdSubcategory.parentOf('vehicles-motorcycles'), AdCategory.vehicles);
    final bike = parsePublicListing(
      {
        'id': 'ad-bike',
        'title': 'Night bike',
        'status': 'active',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'categories': {'slug': 'vehicles-motorcycles'},
      },
      publicUrl: (bucket, path) => path,
      now: clock,
    );
    expect(bike!.category, AdCategory.vehicles);
    expect(bike.subcategorySlug, 'vehicles-motorcycles');
    expect(bike.imageUrl, isNull);
    expect(
      parsePublicListing(
        {
          'id': 'ad-unknown',
          'title': 'Hidden',
          'status': 'active',
          'expires_at': '2026-06-08T00:00:00Z',
          'created_at': now,
          'categories': {'slug': 'not-a-category'},
        },
        publicUrl: (bucket, path) => path,
        now: clock,
      ),
      isNull,
    );
  });

  test('drafts, reserved ads, and expired ads stay out of the public feed', () {
    Ad? parse(String status, String expires) {
      return parsePublicListing(
        {
          'id': 'ad-1',
          'title': 'Hidden',
          'status': status,
          'expires_at': expires,
          'created_at': now,
          'categories': {'slug': 'electronics'},
        },
        publicUrl: (bucket, path) => path,
        now: clock,
      );
    }

    expect(parse('draft', '2026-06-08T00:00:00Z'), isNull);
    expect(parse('reserved', '2026-06-08T00:00:00Z'), isNull);
    expect(parse('sold', '2026-06-08T00:00:00Z'), isNull);
    expect(parse('active', '2026-05-01T00:00:00Z'), isNull);
  });

  test('a recently sold listing stays public and is marked sold', () {
    final recent = parsePublicListing(
      {
        'id': 'ad-1',
        'title': 'Sold lamp',
        'status': 'sold',
        'sold_at': '2026-05-20T00:00:00Z',
        'expires_at': '2026-05-01T00:00:00Z',
        'created_at': now,
        'categories': {'slug': 'electronics'},
      },
      publicUrl: (bucket, path) => path,
      now: clock,
    );
    final stale = parsePublicListing(
      {
        'id': 'ad-1',
        'title': 'Old sale',
        'status': 'sold',
        'sold_at': '2026-04-01T00:00:00Z',
        'expires_at': '2026-06-08T00:00:00Z',
        'created_at': now,
        'categories': {'slug': 'electronics'},
      },
      publicUrl: (bucket, path) => path,
      now: clock,
    );

    expect(recent?.sold, isTrue);
    expect(recent?.title, 'Sold lamp');
    expect(stale, isNull);
  });

  testWidgets('a published ad appears on home and opens its details', (
    tester,
  ) async {
    final camry = Ad(
      id: 'ad-1',
      title: 'Blue Camry',
      description: 'Clean car',
      price: 1500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 1, 1),
      latitude: 29.37,
      longitude: 47.97,
    );
    final ads = _ScriptedAds();
    final refresh = ListingsRefresh();

    await pumpApp(tester, adsRepository: ads, listingsRefresh: refresh);
    expect(find.text('No recommendations yet'), findsOneWidget);

    ads.ads = [camry];
    refresh.published();
    await tester.pumpAndSettle();

    expect(find.text('Blue Camry'), findsWidgets);
    await tester.tap(find.text('Blue Camry').first);
    await tester.pumpAndSettle();

    expect(find.text('Clean car'), findsOneWidget);
    expect(find.byKey(const Key('listing-price')), findsOneWidget);
    expect(find.byKey(const Key('listing-map')), findsOneWidget);
    expect(find.text('Video'), findsNothing);
  });
}

class _ScriptedAds implements AdsRepository {
  List<Ad> ads = const [];

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async =>
      ads.take(limit).toList();

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async =>
      ads.take(limit).toList();

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => ads.where((ad) => ad.category == category).toList();

  @override
  Future<List<Ad>> search(String query) async {
    final needle = query.toLowerCase();
    return ads.where((ad) => ad.title.toLowerCase().contains(needle)).toList();
  }

  @override
  Future<Ad?> fetchById(String id) async {
    for (final ad in ads) {
      if (ad.id == id) return ad;
    }
    return null;
  }

  @override
  Future<void> startChat(String listingId) async {}
}
