import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/home/application/recommended_rotation.dart';
import 'package:foursale_pro/features/home/data/home_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Ad ad(
    String id, {
    bool sold = false,
    bool pinned = false,
    AdCategory category = AdCategory.electronics,
  }) {
    return Ad(
      id: id,
      title: 'Listing $id',
      price: 10,
      currency: 'KWD',
      cityEn: 'Kuwait City',
      cityAr: 'مدينة الكويت',
      category: category,
      createdAt: DateTime.utc(2026, 11, 1),
      sold: sold,
      pinned: pinned,
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HomeSnapshot.ads.clear();
    RecommendedRotation.debugClearRemoved();
  });

  test('home recommendations keep electronics and skip other categories', () async {
    final prefs = await SharedPreferences.getInstance();
    final vehicle = Ad(
      id: 'car',
      title: 'Listing car',
      price: 10,
      currency: 'KWD',
      cityEn: 'Kuwait City',
      cityAr: 'مدينة الكويت',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 11, 1),
    );
    final repo = _Pool([vehicle, for (var i = 1; i <= 6; i++) ad('$i')]);
    final shown = await RecommendedRotation.load(
      repository: repo,
      now: DateTime.utc(2026, 11, 13, 8),
      preferences: prefs,
    );
    expect(shown.map((item) => item.id), ['1', '2', '3', '4', '5']);
    expect(shown.every((item) => item.category == AdCategory.electronics), isTrue);
  });

  test('a batch is five unique active ads and replaces the previous five', () {
    final pool = [
      for (var i = 1; i <= 10; i++) ad('$i'),
      ad('1'),
      ad('sold', sold: true),
    ];
    final first = nextRecommendedBatch(eligible: pool, previousIds: const []);
    expect(first.map((item) => item.id), ['1', '2', '3', '4', '5']);

    final second = nextRecommendedBatch(
      eligible: pool,
      previousIds: first.map((item) => item.id).toList(),
    );
    expect(second.map((item) => item.id), ['6', '7', '8', '9', '10']);
    expect(second.map((item) => item.id), isNot(contains('sold')));
    expect(second.map((item) => item.id).toSet(), hasLength(second.length));
  });

  test('a repeated home snapshot skips the second file write', () async {
    final sample = ad('1');
    HomeSnapshot.ads
      ..clear()
      ..add(sample);
    HomeSnapshot.debugWrites = 0;
    await HomeSnapshot.rememberAds([sample]);
    expect(HomeSnapshot.debugWrites, 0);
  });

  test('a new launch avoids the previous five', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = _Pool([for (var i = 1; i <= 8; i++) ad('$i')]);
    final start = DateTime.utc(2026, 11, 13, 8);
    final first = await RecommendedRotation.load(
      repository: repo,
      now: start,
      preferences: prefs,
    );
    expect(first.map((item) => item.id), ['1', '2', '3', '4', '5']);

    RecommendedRotation.debugNewLaunch();
    final second = await RecommendedRotation.load(
      repository: repo,
      now: start.add(const Duration(minutes: 5)),
      preferences: prefs,
    );
    expect(second.map((item) => item.id), ['6', '7', '8', '1', '2']);
    expect(repo.calls, 2);
    expect(prefs.getStringList(RecommendedRotation.seenKey), [
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '1',
      '2',
    ]);
  });

  test('different sellers are spread before a seller is repeated', () {
    Ad owned(String id, String owner) {
      return Ad(
        id: id,
        title: 'Listing $id',
        price: 10,
        currency: 'KWD',
        cityEn: 'Kuwait City',
        cityAr: 'مدينة الكويت',
        category: id.startsWith('b')
            ? AdCategory.vehicles
            : AdCategory.electronics,
        createdAt: DateTime.utc(2026, 11, 1),
        ownerId: owner,
      );
    }

    final chosen = nextRecommendedBatch(
      eligible: [
        owned('a1', 'seller-a'),
        owned('a2', 'seller-a'),
        owned('b1', 'seller-b'),
        owned('c1', 'seller-c'),
      ],
      previousIds: const [],
      count: 3,
    );
    expect(chosen.map((item) => item.id), ['a1', 'b1', 'c1']);
  });

  test('fewer than five eligible ads are shown once each', () {
    final shown = nextRecommendedBatch(
      eligible: [ad('1'), ad('1'), ad('2', sold: true)],
      previousIds: const ['1'],
    );
    expect(shown.map((item) => item.id), ['1']);
  });

  test('the six-hour schedule survives a restart', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = _Pool([for (var i = 1; i <= 10; i++) ad('$i')]);
    final start = DateTime.utc(2026, 11, 13, 8);

    final first = await RecommendedRotation.load(
      repository: repo,
      now: start,
      preferences: prefs,
    );
    expect(first.map((item) => item.id), ['1', '2', '3', '4', '5']);
    expect(repo.calls, 1);

    expect(HomeSnapshot.ads.map((item) => item.id), ['1', '2', '3', '4', '5']);
    expect(prefs.getString(RecommendedRotation.countryKey), isNull);
    expect(
      prefs.getInt(RecommendedRotation.refreshedAtKey),
      start.millisecondsSinceEpoch,
    );
    final again = await RecommendedRotation.load(
      repository: repo,
      now: start.add(const Duration(hours: 5, minutes: 59)),
      preferences: prefs,
    );
    expect(again.map((item) => item.id), ['1', '2', '3', '4', '5']);
    expect(repo.calls, 1);

    RecommendedRotation.forget('2');
    final withoutDeleted = await RecommendedRotation.load(
      repository: repo,
      now: start.add(const Duration(hours: 5, minutes: 59)),
      preferences: prefs,
    );
    expect(withoutDeleted.map((item) => item.id), ['1', '3', '4', '5']);
    expect(repo.calls, 1);

    final rotated = await RecommendedRotation.load(
      repository: repo,
      now: start.add(const Duration(hours: 6)),
      preferences: prefs,
    );
    expect(rotated.map((item) => item.id), ['6', '7', '8', '9', '10']);
    expect(repo.calls, 2);
    expect(
      prefs.getInt(RecommendedRotation.refreshedAtKey),
      start.add(const Duration(hours: 6)).millisecondsSinceEpoch,
    );
  });

  test(
    'a pin change leaves the home row and does not fill it with pinned ads',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = _PresencePool([for (var i = 1; i <= 8; i++) ad('$i')]);
      final start = DateTime.utc(2026, 11, 13, 8);
      await RecommendedRotation.load(
        repository: repo,
        now: start,
        preferences: prefs,
      );
      repo.ads[1] = ad('2', pinned: true);
      repo.ads[5] = ad('6', pinned: true);
      repo.ads[0] = Ad(
        id: '1',
        title: 'Updated 1',
        price: 10,
        currency: 'KWD',
        cityEn: 'Kuwait City',
        cityAr: 'مدينة الكويت',
        category: AdCategory.electronics,
        createdAt: DateTime.utc(2026, 11, 1),
        sellerName: 'Noura',
        sellerVerified: true,
      );
      RecommendedRotation.noteRemoteChange();
      final shown = await RecommendedRotation.load(
        repository: repo,
        now: start.add(const Duration(hours: 1)),
        preferences: prefs,
      );
      expect(shown.map((item) => item.id), ['1', '3', '4', '5', '7']);
      expect(shown.map((item) => item.id), isNot(contains('2')));
      expect(shown.map((item) => item.id), isNot(contains('6')));
      expect(shown.first.title, 'Updated 1');
      expect(shown.first.sellerVerified, isTrue);
      expect(
        prefs.getInt(RecommendedRotation.refreshedAtKey),
        start.millisecondsSinceEpoch,
      );
      expect(repo.calls, 2);
    },
  );

  test('a deleted advertisement drops out of the cached home batch', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = _PresencePool([for (var i = 1; i <= 5; i++) ad('$i')]);
    final start = DateTime.utc(2026, 11, 13, 8);
    await RecommendedRotation.load(
      repository: repo,
      now: start,
      preferences: prefs,
    );
    expect(repo.calls, 1);

    repo.absent = {'2', '4'};
    HomeSnapshot.ads.add(ad('9', sold: true));
    final kept = await RecommendedRotation.load(
      repository: repo,
      now: start.add(const Duration(hours: 1)),
      preferences: prefs,
    );
    expect(kept.map((item) => item.id), ['1', '3', '5']);
    expect(repo.calls, 1);
    expect(HomeSnapshot.ads.map((item) => item.id), ['1', '3', '5']);
    expect(prefs.getStringList(RecommendedRotation.idsKey), ['1', '3', '5']);
    expect(
      prefs.getInt(RecommendedRotation.refreshedAtKey),
      start.millisecondsSinceEpoch,
    );
  });

  test('an empty listings table clears the cached home batch', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = _PresencePool([for (var i = 1; i <= 5; i++) ad('$i')]);
    final start = DateTime.utc(2026, 11, 13, 8);
    await RecommendedRotation.load(
      repository: repo,
      now: start,
      preferences: prefs,
    );
    repo.absent = {'1', '2', '3', '4', '5'};
    repo.ads.clear();
    final cleared = await RecommendedRotation.load(
      repository: repo,
      now: start.add(const Duration(minutes: 10)),
      preferences: prefs,
    );
    expect(cleared, isEmpty);
    expect(HomeSnapshot.ads, isEmpty);
    expect(repo.calls, 2);
  });

  test(
    'a failed eligibility check does not treat the saved batch as valid',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = _PresencePool([for (var i = 1; i <= 5; i++) ad('$i')]);
      final start = DateTime.utc(2026, 11, 13, 8);
      await RecommendedRotation.load(
        repository: repo,
        now: start,
        preferences: prefs,
      );
      RecommendedRotation.forget('2');
      repo.fail = true;
      repo.failFetch = true;
      await expectLater(
        RecommendedRotation.load(
          repository: repo,
          now: start.add(const Duration(hours: 1)),
          preferences: prefs,
        ),
        throwsA(isA<StateError>()),
      );
      expect(repo.calls, 2);
      expect(
        prefs.getStringList(RecommendedRotation.idsKey),
        isNot(contains('2')),
      );
      expect(HomeSnapshot.ads.map((item) => item.id), isNot(contains('2')));
      expect(
        prefs.getInt(RecommendedRotation.refreshedAtKey),
        start.millisecondsSinceEpoch,
      );
    },
  );

  test(
    'a failed eligibility check uses the live feed instead of the saved batch',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = _PresencePool([for (var i = 1; i <= 5; i++) ad('$i')]);
      final start = DateTime.utc(2026, 11, 13, 8);
      await RecommendedRotation.load(
        repository: repo,
        now: start,
        preferences: prefs,
      );
      repo.fail = true;
      repo.ads.removeWhere((item) => item.id == '4' || item.id == '5');
      final refreshed = await RecommendedRotation.load(
        repository: repo,
        now: start.add(const Duration(hours: 1)),
        preferences: prefs,
      );
      expect(refreshed.map((item) => item.id), ['1', '2', '3']);
      expect(repo.calls, 2);
      expect(HomeSnapshot.ads.map((item) => item.id), ['1', '2', '3']);
      expect(prefs.getStringList(RecommendedRotation.idsKey), ['1', '2', '3']);
    },
  );

  testWidgets('home shows every eligible vehicle listing', (tester) async {
    final repo = _Pool([
      for (var i = 1; i <= 8; i++) ad('$i', category: AdCategory.vehicles),
      ad('sold', sold: true, category: AdCategory.vehicles),
    ]);
    await pumpApp(tester, adsRepository: repo);
    expect(tester.takeException(), isNull);
    final row = find.byKey(const Key('home-carousel-vehicles'));
    expect(row, findsOneWidget);
    expect(find.byKey(const Key('home-two-column')), findsNothing);
    final seen = <String>{};
    for (var step = 0; step < 12; step++) {
      for (final text in tester.widgetList<Text>(
        find.descendant(of: row, matching: find.byType(Text)),
      )) {
        final value = text.data;
        if (value != null && value.startsWith('Listing ')) seen.add(value);
      }
      await tester.drag(row, const Offset(-220, 0));
      await tester.pumpAndSettle();
    }
    expect(seen, {
      for (var i = 1; i <= 8; i++) 'Listing $i',
    });
    expect(seen, isNot(contains('Listing sold')));
    expect(repo.calls, greaterThanOrEqualTo(1));
  });

  testWidgets('returning to home reloads the electronics carousel', (
    tester,
  ) async {
    final repo = _Pool([
      for (var i = 1; i <= 5; i++) ad('$i', category: AdCategory.vehicles),
    ]);
    await pumpApp(tester, adsRepository: repo);
    expect(find.text('Listing 1'), findsWidgets);
    final before = repo.calls;
    expect(before, greaterThanOrEqualTo(1));

    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Listing 1'), findsWidgets);
    expect(find.text('Listing 2'), findsWidgets);
    expect(repo.calls, greaterThan(before));
  });

  testWidgets(
    'a failed refresh keeps the listings already on screen',
    (tester) async {
      final refresh = ListingsRefresh();
      final repo = _Pool([
        for (var i = 1; i <= 5; i++) ad('$i', category: AdCategory.vehicles),
      ]);
      await pumpApp(tester, adsRepository: repo, listingsRefresh: refresh);
      expect(find.text('Listing 1'), findsWidgets);

      RecommendedRotation.forget('1');
      repo.fail = true;
      repo.failFetch = true;
      refresh.changed();
      await tester.pumpAndSettle();

      expect(find.text('Listing 1'), findsWidgets);
      expect(find.text('Listing 2'), findsWidgets);
      expect(find.text('Ads could not be loaded'), findsNothing);
    },
  );

  testWidgets('an empty refresh keeps the listings already on screen', (
    tester,
  ) async {
    final refresh = ListingsRefresh();
    final repo = _Pool([
      for (var i = 1; i <= 5; i++) ad('$i', category: AdCategory.vehicles),
    ]);
    await pumpApp(tester, adsRepository: repo, listingsRefresh: refresh);
    expect(find.text('Listing 1'), findsWidgets);
    expect(find.text('Listing 2'), findsWidgets);

    repo.ads.clear();
    refresh.changed();
    await tester.pumpAndSettle();

    expect(find.text('Listing 1'), findsWidgets);
    expect(find.text('Listing 2'), findsWidgets);
    expect(find.text('No recommendations yet'), findsNothing);
    expect(find.text('Ads could not be loaded'), findsNothing);
  });

  testWidgets(
    'pinned listings stay visible when a refresh comes back empty',
    (tester) async {
      final refresh = ListingsRefresh();
      final pinned = Ad(
        id: 'pin',
        title: 'Pinned special',
        price: 10,
        currency: 'KWD',
        cityEn: 'Kuwait City',
        cityAr: 'مدينة الكويت',
        category: AdCategory.electronics,
        createdAt: DateTime.utc(2026, 11, 1),
        pinned: true,
      );
      final repo = _PinnedPool(
        [
          for (var i = 1; i <= 6; i++)
            ad('$i', category: AdCategory.vehicles),
        ],
        [pinned],
      );
      await pumpApp(tester, adsRepository: repo, listingsRefresh: refresh);
      expect(find.text('Pinned special'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Pinned Listings')).dy,
        lessThan(tester.getTopLeft(find.text('Vehicles')).dy),
      );

      repo.pinned.clear();
      refresh.changed();
      await tester.pumpAndSettle();
      expect(find.text('Pinned Listings'), findsOneWidget);
      expect(find.text('Pinned special'), findsOneWidget);
      expect(find.text('Vehicles'), findsOneWidget);
      expect(find.text('Listing 1'), findsWidgets);
    },
  );
}

class _PinnedPool extends _Pool implements PinnedListings {
  _PinnedPool(super.ads, this.pinned);

  final List<Ad> pinned;

  @override
  Future<List<Ad>> fetchPinned({int limit = 12}) async {
    return pinned.take(limit).toList();
  }
}

class _PresencePool extends _Pool {
  _PresencePool(super.ads);
}

class _Pool extends EmptyAdsRepository implements RecommendationPresence {
  _Pool(List<Ad> ads) : ads = List<Ad>.of(ads);

  final List<Ad> ads;
  var calls = 0;
  Set<String> absent = {};
  var fail = false;
  var failFetch = false;

  @override
  Future<Set<String>> liveRecommendationIds(Iterable<String> ids) async {
    if (fail) throw StateError('offline');
    return {
      for (final id in ids)
        if (!absent.contains(id)) id,
    };
  }

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async {
    calls += 1;
    if (failFetch) throw StateError('offline');
    return ads.take(limit).toList();
  }

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async {
    calls += 1;
    if (failFetch) throw StateError('offline');
    return [
      for (final item in ads)
        if (item.category == category) item,
    ].take(limitDefault).toList();
  }

  static const limitDefault = 20;
}
