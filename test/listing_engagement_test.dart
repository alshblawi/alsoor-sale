import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/data/listing_insights.dart';
import 'package:foursale_pro/features/ads/data/public_listing.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/domain/listing_view_window.dart';
import 'package:foursale_pro/features/ads/domain/related_listings.dart';
import 'package:foursale_pro/features/ads/domain/relative_time.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/listings/domain/listing_write.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  final now = DateTime.utc(2026, 6, 15, 12);

  test('a viewer counts once inside 24 hours and again after it', () async {
    final ledger = ListingViewLedger();
    final first = await ledger.record(
      listingId: 'ad-1',
      viewerKey: 'u:buyer',
      at: now,
    );
    final repeat = await ledger.record(
      listingId: 'ad-1',
      viewerKey: 'u:buyer',
      at: now.add(const Duration(hours: 23, minutes: 59)),
    );
    final later = await ledger.record(
      listingId: 'ad-1',
      viewerKey: 'u:buyer',
      at: now.add(const Duration(hours: 24)),
    );

    expect(first, isTrue);
    expect(repeat, isFalse);
    expect(later, isTrue);
    expect(ledger.totals['ad-1'], 2);
    expect(
      isDuplicateListingView(
        previous: now,
        at: now.add(const Duration(hours: 23, minutes: 59)).toLocal(),
      ),
      isTrue,
    );
  });

  test('overlapping calls for one viewer increment the total once', () async {
    final ledger = ListingViewLedger();
    final results = await Future.wait([
      ledger.record(listingId: 'ad-1', viewerKey: 's:guest', at: now),
      ledger.record(listingId: 'ad-1', viewerKey: 's:guest', at: now),
    ]);

    expect(results.where((counted) => counted), hasLength(1));
    expect(ledger.totals['ad-1'], 1);
  });

  test('another viewer counts and the owner does not', () async {
    final ledger = ListingViewLedger();
    await ledger.record(listingId: 'ad-1', viewerKey: 'u:buyer', at: now);
    await ledger.record(listingId: 'ad-1', viewerKey: 's:guest', at: now);
    final owner = await ledger.record(
      listingId: 'ad-1',
      viewerKey: 'u:seller',
      at: now,
      isOwner: true,
    );

    expect(owner, isFalse);
    expect(ledger.totals['ad-1'], 2);
  });

  test('publication time uses created_at in Arabic and English', () {
    final published = now.subtract(const Duration(minutes: 5));
    expect(
      relativePublicationTime(
        publishedAt: published,
        now: now,
        languageCode: 'en',
      ),
      '5 minutes ago',
    );
    expect(
      relativePublicationTime(
        publishedAt: published,
        now: now,
        languageCode: 'ar',
      ),
      'قبل 5 دقائق',
    );
    expect(
      relativePublicationTime(
        publishedAt: now.subtract(const Duration(hours: 2)),
        now: now,
        languageCode: 'ar',
      ),
      'قبل ساعتين',
    );
    expect(
      relativePublicationTime(
        publishedAt: now.subtract(const Duration(days: 3)),
        now: now,
        languageCode: 'ar',
      ),
      'قبل 3 أيام',
    );
    expect(
      relativePublicationTime(
        publishedAt: now.subtract(const Duration(minutes: 11)),
        now: now,
        languageCode: 'ar',
      ),
      'قبل 11 دقيقة',
    );
    expect(
      relativePublicationTime(
        publishedAt: DateTime.utc(2026, 6, 15, 9).toLocal(),
        now: DateTime.utc(2026, 6, 15, 12),
        languageCode: 'en',
      ),
      '3 hours ago',
    );
  });

  test('related listings stay in the leaf category and country', () {
    const category = 'vehicles-cars';
    final query = RelatedListingQuery(
      listingId: 'current',
      categoryId: category,
      countryId: 'kuwait',
      now: now,
      limit: 12,
    );
    final rows = [
      for (var index = 0; index < 13; index++)
        _row(
          'car-$index',
          category,
          'kuwait',
          now.add(Duration(minutes: index)),
        ),
      _row(
        'self',
        category,
        'kuwait',
        now.add(const Duration(days: 1)),
        id: 'current',
      ),
      _row(
        'bike',
        'vehicles-motorcycles',
        'kuwait',
        now.add(const Duration(days: 2)),
      ),
      _row('abroad', category, 'saudi', now.add(const Duration(days: 2))),
      _row('sold', category, 'kuwait', now, status: 'sold'),
      _row(
        'expired',
        category,
        'kuwait',
        now,
        expires: now.subtract(const Duration(hours: 1)),
      ),
      _row('reserved', category, 'kuwait', now, status: 'reserved'),
    ];

    final selected = query.select(rows);

    expect(selected, hasLength(12));
    expect(selected.first['id'], 'car-12');
    expect(selected.any((row) => row['id'] == 'car-0'), isFalse);
    expect(selected.every((row) => row['category_id'] == category), isTrue);
    expect(selected.any((row) => row['id'] == 'current'), isFalse);
    expect(selected.any((row) => row['id'] == 'bike'), isFalse);
    expect(selected.any((row) => row['id'] == 'abroad'), isFalse);
  });

  test('a parsed listing keeps its number, views, and original time', () {
    final ad = parsePublicListing(
      {
        'id': 'ad-1',
        'title': 'Blue Camry',
        'status': 'active',
        'expires_at': '2026-06-20T00:00:00Z',
        'created_at': '2026-06-01T08:30:00Z',
        'edited_at': '2026-06-10T08:30:00Z',
        'listing_number': 42,
        'listing_stats': {'view_count': 7},
        'categories': {'slug': 'vehicles-cars'},
      },
      publicUrl: (bucket, path) => path,
      now: now,
    );

    expect(ad?.listingNumber, 42);
    expect(ad?.viewCount, 7);
    expect(ad?.createdAt.toUtc(), DateTime.utc(2026, 6, 1, 8, 30));
    expect(ad?.subcategorySlug, 'vehicles-cars');
  });

  test('creating or editing a listing does not send its number or time', () {
    final created = listingInsertRow(
      categoryId: 'cat',
      countryId: 'kw',
      cityId: 'city',
      title: 'Desk',
      description: 'Wood',
      priceKwd: 10,
      attributes: const {},
      contactPhone: '+96550000000',
    );
    final edited = listingUpdateRow(
      title: 'Desk',
      description: 'Wood',
      priceKwd: 12,
      cityId: 'city',
      contactPhone: '+96550000000',
      latitude: null,
      longitude: null,
      categoryId: 'other-cat',
    );

    expect(listingPayloadKeepsIdentity(created), isTrue);
    expect(listingPayloadKeepsIdentity(edited), isTrue);
    expect(edited['category_id'], 'other-cat');
    expect(created.containsKey('created_at'), isFalse);
    expect(edited.containsKey('listing_number'), isFalse);
  });

  testWidgets('cards show the publication time and not the view total', (
    tester,
  ) async {
    final ad = _ad().copyWith(
      createdAt: DateTime.now().subtract(
        const Duration(minutes: 5, seconds: 20),
      ),
      viewCount: 9,
      listingNumber: 15,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AdCard(ad: ad)),
      ),
    );
    await tester.pump();

    expect(find.text('5 minutes ago'), findsOneWidget);
    expect(find.text('9 views'), findsNothing);
    expect(find.text('Listing number 15'), findsNothing);
  });

  testWidgets(
    'details record one view and show number, views, and similar ads',
    (tester) async {
      final current = _ad();
      final related = _ad().copyWith(id: 'ad-2', title: 'Nearby Camry');
      final ads = _InsightsAds(current, [related]);

      await pumpApp(
        tester,
        adsRepository: ads,
        initialLocation: AppRoutes.listingPath(current.id),
      );
      await tester.pumpAndSettle();

      expect(ads.viewCalls, 1);
      expect(
        tester.widget<Text>(find.byKey(const Key('listing-number'))).data,
        '18',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('listing-views'))).data,
        '4',
      );
      expect(find.text('Similar Listings'), findsOneWidget);
      expect(find.text('Nearby Camry'), findsOneWidget);
      expect(find.byKey(const Key('similar-listings')), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(ads.viewCalls, 1);
    },
  );

  testWidgets('details hide similar listings when none match', (tester) async {
    final current = _ad();
    final ads = _InsightsAds(current, const []);
    await pumpApp(
      tester,
      adsRepository: ads,
      initialLocation: AppRoutes.listingPath(current.id),
    );
    await tester.pumpAndSettle();

    expect(find.text('Similar Listings'), findsNothing);
    expect(find.byKey(const Key('similar-listings')), findsNothing);
  });
}

Map<String, dynamic> _row(
  String title,
  String categoryId,
  String countryId,
  DateTime created, {
  String? id,
  String status = 'active',
  DateTime? expires,
}) {
  return {
    'id': id ?? title,
    'title': title,
    'category_id': categoryId,
    'country_id': countryId,
    'status': status,
    'created_at': created.toIso8601String(),
    'expires_at': (expires ?? created.add(const Duration(days: 7)))
        .toIso8601String(),
  };
}

Ad _ad() {
  return Ad(
    id: 'ad-1',
    title: 'Blue Camry',
    description: 'Clean car',
    price: 1500,
    currency: 'KWD',
    cityEn: 'Capital',
    cityAr: 'العاصمة',
    category: AdCategory.vehicles,
    subcategorySlug: 'vehicles-cars',
    createdAt: DateTime.utc(2026, 6, 1, 8, 30),
    listingNumber: 18,
    viewCount: 4,
  );
}

class _InsightsAds implements AdsRepository, ListingInsights {
  _InsightsAds(this.ad, this.related);

  final Ad ad;
  final List<Ad> related;
  var viewCalls = 0;

  @override
  Future<void> recordView(String listingId) async {
    if (listingId == ad.id) viewCalls += 1;
  }

  @override
  Future<List<Ad>> relatedListings(Ad ad) async => related;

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
  Future<Ad?> fetchById(String id) async => id == ad.id ? ad : null;

  @override
  Future<void> startChat(String listingId) async {}
}

extension on Ad {
  Ad copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    int? viewCount,
    int? listingNumber,
  }) {
    return Ad(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description,
      price: price,
      currency: currency,
      cityEn: cityEn,
      cityAr: cityAr,
      category: category,
      subcategorySlug: subcategorySlug,
      createdAt: createdAt ?? this.createdAt,
      imageUrls: imageUrls,
      viewCount: viewCount ?? this.viewCount,
      listingNumber: listingNumber ?? this.listingNumber,
    );
  }
}
