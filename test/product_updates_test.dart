import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/data/banner_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/features/history/application/view_history_controller.dart';
import 'package:foursale_pro/features/home/data/remote_config.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('recently viewed stays newest first without duplicates', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final history = ViewHistoryController(prefs);
    addTearDown(history.dispose);

    await history.record('older');
    await history.record('newer');
    await history.record('older');

    expect(history.entries.map((entry) => entry.id), ['older', 'newer']);
    final again = ViewHistoryController(prefs);
    addTearDown(again.dispose);
    expect(again.entries.map((entry) => entry.id), ['older', 'newer']);

    await again.remove('older');
    expect(again.entries.single.id, 'newer');
    await again.clear();
    expect(again.entries, isEmpty);
  });

  test(
    'account sync merges device history and keeps only that account',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final remote = _MemoryHistory();
      final history = ViewHistoryController(
        prefs,
        remote: remote,
        isSignedIn: () => true,
      );
      addTearDown(history.dispose);

      await history.record('local');
      remote.rows.add(
        ViewedListing(id: 'remote', viewedAt: DateTime.utc(2026, 11, 7, 12)),
      );
      await history.syncAccount();

      expect(remote.userIds, {'local', 'remote'});
      expect(
        history.entries.map((entry) => entry.id),
        containsAll(['local', 'remote']),
      );
      expect(remote.clearedUsers, isEmpty);
    },
  );

  testWidgets(
    'home shows one recommended card plus a peek and the ad contact',
    (tester) async {
      final ads = _Ads()
        ..ads = [_ad('one', 'Blue Camry'), _ad('two', 'Second Car')];
      await pumpApp(tester, size: const Size(430, 900), adsRepository: ads);

      expect(find.text('Vehicles'), findsOneWidget);
      expect(find.text('Want to advertise here?'), findsNothing);
      expect(find.text('69663320'), findsNothing);
      expect(find.byKey(const Key('advertising-space')), findsNothing);
      expect(find.byKey(const Key('advertising-slider')), findsNothing);

      final grid = tester.getRect(find.byKey(const Key('home-carousel-vehicles')));
      final cards = find.byType(AdCard);
      final first = tester.getRect(cards.at(0));
      final second = tester.getRect(cards.at(1));
      expect(first.left, greaterThanOrEqualTo(grid.left - 1));
      expect(second.left, greaterThan(first.right - 1));
      expect(second.right, lessThanOrEqualTo(grid.right + 1));
      expect(first.width, closeTo(second.width, 1));
      expect(first.height, closeTo(second.height, 1));
      expect(first.top, closeTo(second.top, 1));
      final card = tester.widget<AdCard>(cards.first);
      final expected = compactHomeCardHeight(
        tester.element(cards.first),
        card.ad,
        first.width,
      );
      expect(first.height, closeTo(expected, 1));
      final published = tester.getRect(
        find.descendant(
          of: cards.first,
          matching: find.byKey(const Key('listing-published')),
        ),
      );
      expect(published.bottom, lessThanOrEqualTo(first.bottom - 4));
    },
  );

  testWidgets(
    'advertising space comes before recommended and featured is absent',
    (tester) async {
      await pumpApp(tester, bannerRepository: const _OneBanner());

      expect(find.text('Featured Classified Listings'), findsNothing);
      expect(find.text('Want to advertise here?'), findsNothing);
      expect(find.text('Featured ads selected for you'), findsNothing);
      expect(find.text('69663320'), findsNothing);
      expect(find.text('Vehicles'), findsOneWidget);
      expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
      expect(find.byKey(const Key('home-advertising-heading')), findsNothing);
      expect(find.byKey(const Key('home-advertising-contact')), findsNothing);

      final search = tester
          .getTopLeft(find.text('Search cars, apartments, phones…'))
          .dy;
      final slider = tester
          .getTopLeft(find.byKey(const Key('advertising-slider')))
          .dy;
      final recommended = tester
          .getTopLeft(find.text('Vehicles'))
          .dy;

      expect(search, lessThan(slider));
      expect(slider, lessThan(recommended));
    },
  );

  testWidgets('Arabic home shows advertising before recommended', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      bannerRepository: const _OneBanner(),
    );

    expect(find.text('إعلانات مبوبة مميزة'), findsNothing);
    expect(find.text('تبي تعرض إعلانك اهني ؟'), findsNothing);
    expect(find.text('إعلانات مميزة مختارة لك'), findsNothing);
    expect(find.text('69663320'), findsNothing);
    expect(find.text('المركبات'), findsOneWidget);
    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
    expect(find.byKey(const Key('home-advertising-heading')), findsNothing);

    final slider = tester
        .getTopLeft(find.byKey(const Key('advertising-slider')))
        .dy;
    final recommended = tester.getTopLeft(find.text('المركبات')).dy;
    expect(slider, lessThan(recommended));
  });

  testWidgets('the advertising link stays centered on a narrow phone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      size: const Size(320, 700),
      bannerRepository: const _OneBanner(),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Want to advertise here?'), findsNothing);
    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
  });

  testWidgets('Arabic advertising stays on one row on a narrow phone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      size: const Size(320, 700),
      preferences: const {'app.locale': 'ar'},
      bannerRepository: const _OneBanner(),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('تبي تعرض إعلانك اهني ؟'), findsNothing);
    expect(find.byKey(const Key('home-advertising-contact')), findsNothing);
    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
  });

  testWidgets('recommended cards clear the bottom bar after scrolling', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ads = _Ads()
      ..ads = [_ad('one', 'Blue Camry'), _ad('two', 'Second Car')];
    await pumpApp(tester, size: const Size(390, 700), adsRepository: ads);
    expect(tester.takeException(), isNull);
    final vertical = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axis == Axis.vertical,
    );
    final scroll = tester.state<ScrollableState>(vertical.first);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    final cards = find.byType(AdCard);
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    expect(first.height, closeTo(second.height, 1));
    final nav = tester.getRect(find.byType(NavigationBar));
    final grid = tester.getRect(find.byKey(const Key('home-carousel-vehicles')));
    final published = tester.getRect(
      find.descendant(
        of: cards.first,
        matching: find.byKey(const Key('listing-published')),
      ),
    );
    expect(published.bottom, lessThanOrEqualTo(first.bottom - 4));
    expect(published.bottom, lessThan(nav.top));
    expect(grid.bottom, lessThanOrEqualTo(nav.top));
    expect(find.byKey(const Key('pinned-listing')), findsNothing);
  });

  testWidgets('the bottom bar sits low and leaves the home indicator clear', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(430, 932) * 3;
    tester.view.padding = const FakeViewPadding(bottom: 102);
    tester.view.viewPadding = const FakeViewPadding(bottom: 102);
    addTearDown(tester.view.reset);
    await pumpApp(tester, size: const Size(430, 932));

    final bar = tester.getRect(find.byType(NavigationBar));
    expect(bar.bottom, closeTo(890, 1));
    expect(bar.height, lessThan(72));
    final label = tester.getRect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Home'),
      ),
    );
    expect(label.top, greaterThan(bar.top));
    expect(label.bottom, lessThanOrEqualTo(bar.bottom));
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });

  testWidgets('home does not overflow on a small iPhone', (tester) async {
    await pumpApp(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    expect(find.text('Featured Classified Listings'), findsNothing);
    expect(find.text('Want to advertise here?'), findsNothing);
    expect(find.text('Contact Administration'), findsNothing);
    final headline = tester.getSize(find.byKey(const Key('home-headline')));
    expect(headline.width, lessThanOrEqualTo(320));
  });

  testWidgets('Arabic headline stays on one line on a small iPhone', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(320, 568),
      preferences: const {'app.locale': 'ar'},
    );
    expect(tester.takeException(), isNull);
    expect(find.text('مع السور، إعلانك أسهل'), findsOneWidget);
    final headline = tester.getSize(find.byKey(const Key('home-headline')));
    expect(headline.width, lessThanOrEqualTo(320));
  });

  testWidgets('home does not overflow on a large iPhone', (tester) async {
    await pumpApp(tester, size: const Size(430, 932));
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byKey(const Key('home-headline'))).dy,
      lessThan(tester.getTopLeft(find.text('Vehicles')).dy),
    );
  });

  testWidgets('Arabic recommended cards start from the right', (tester) async {
    final ads = _Ads()
      ..ads = [_ad('one', 'Blue Camry'), _ad('two', 'Second Car')];
    await pumpApp(
      tester,
      size: const Size(430, 900),
      preferences: const {'app.locale': 'ar'},
      adsRepository: ads,
    );

    expect(find.text('تبي تعرض إعلانك اهني ؟'), findsNothing);
    final grid = tester.getRect(find.byKey(const Key('home-carousel-vehicles')));
    final first = tester.getRect(find.byType(AdCard).first);
    expect(first.right, closeTo(grid.right, 8));
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('home-carousel-vehicles'))),
      ),
      TextDirection.rtl,
    );
  });

  testWidgets(
    'Arabic recommended cards keep the seller, place, and time inside the card',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in const [Size(320, 700), Size(430, 932)]) {
        final ads = _Ads()
          ..ads = [
            Ad(
              id: 'ar-1',
              title: 'تويوتا كامري ٢٠٢٤ فل كامل بحالة ممتازة للبيع',
              price: 4500,
              currency: 'KWD',
              cityEn: 'Kuwait City',
              cityAr: 'مدينة الكويت',
              category: AdCategory.vehicles,
              createdAt: DateTime.utc(2026, 11, 1),
              sellerName: 'عبدالرحمن الشبلاوي',
            ),
          ];
        await pumpApp(
          tester,
          size: size,
          preferences: const {'app.locale': 'ar'},
          adsRepository: ads,
        );
        expect(tester.takeException(), isNull);
        final vertical = find.byWidgetPredicate(
          (widget) => widget is Scrollable && widget.axis == Axis.vertical,
        );
        final scroll = tester.state<ScrollableState>(vertical.first);
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();

        final cards = find.byType(AdCard);
        final card = tester.getRect(cards.first);
        final seller = tester.getRect(
          find.descendant(
            of: cards.first,
            matching: find.byKey(const Key('listing-seller')),
          ),
        );
        final time = tester.getRect(
          find.descendant(
            of: cards.first,
            matching: find.byKey(const Key('listing-published')),
          ),
        );
        final nav = tester.getRect(find.byType(NavigationBar));
        expect(seller.bottom, lessThanOrEqualTo(card.bottom - 4));
        expect(time.bottom, lessThanOrEqualTo(card.bottom - 4));
        expect(time.bottom, lessThan(nav.top));
        expect(card.bottom, lessThanOrEqualTo(nav.top));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('language switching keeps the screen and scroll position', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(430, 700));
    final page = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axis == Axis.vertical,
    );
    final scroll = tester.state<ScrollableState>(page.first);
    scroll.position.jumpTo(180);
    await tester.pump();
    final scope = AppScope.of(tester.element(find.byType(CustomScrollView)));

    scope.localeController.setLocale(const Locale('ar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('المركبات'), findsOneWidget);
    expect(
      tester.state<ScrollableState>(page.first).position.pixels,
      greaterThan(100),
    );
    expect(
      Directionality.of(tester.element(find.text('المركبات'))),
      TextDirection.rtl,
    );
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .themeAnimationDuration,
      Duration.zero,
    );

    scope.localeController.setLocale(const Locale('en'));
    await tester.pump();
    expect(find.text('Vehicles'), findsOneWidget);
    expect(
      tester.state<ScrollableState>(page.first).position.pixels,
      greaterThan(100),
    );
  });

  testWidgets('recently viewed hides listings that are no longer public', (
    tester,
  ) async {
    final ads = _Ads()..ads = [_ad('live', 'Visible listing')];
    await pumpApp(
      tester,
      adsRepository: ads,
      preferences: {
        'browse.recent_views':
            '[{"id":"missing","at":"2026-11-07T02:00:00.000Z"},{"id":"live","at":"2026-11-07T01:00:00.000Z"}]',
      },
      initialLocation: AppRoutes.recentlyViewed,
    );

    expect(find.text('Visible listing'), findsOneWidget);
    expect(find.text('Vehicles'), findsOneWidget);
    expect(find.text('missing'), findsNothing);

    await tester.tap(find.byKey(const Key('recently-viewed-remove-live')));
    await tester.pumpAndSettle();
    expect(find.text('Visible listing'), findsNothing);
    expect(find.text('Listings you open will appear here.'), findsOneWidget);
  });

  testWidgets(
    'about has no Instagram link and settings stay free of the tour',
    (tester) async {
      await pumpApp(tester, initialLocation: AppRoutes.about);
      expect(find.byKey(const Key('instagram-link')), findsNothing);

      GoRouter.of(
        tester.element(find.byType(Scaffold).first),
      ).go(AppRoutes.menuSettings);
      await tester.pumpAndSettle();
      expect(find.text('Search Tutorial'), findsNothing);
      expect(find.byKey(const Key('tour-card')), findsNothing);
    },
  );

  testWidgets('skipping onboarding opens home without a tutorial', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: const {'app.onboarding.completed': false},
    );
    expect(find.byKey(const Key('onboarding-screen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding-screen')), findsNothing);
    expect(find.byKey(const Key('home-menu')), findsOneWidget);
    expect(find.byKey(const Key('tour-card')), findsNothing);
    expect(find.byKey(const Key('tour-overlay')), findsNothing);
  });

  testWidgets('the homepage slogan can be removed without leaving a gap', (
    tester,
  ) async {
    const search = 'Search cars, apartments, phones…';
    await pumpApp(tester, size: const Size(430, 900));
    expect(find.byKey(const Key('home-headline')), findsOneWidget);
    final shown = tester.getTopLeft(find.text(search)).dy;

    final remote = RemoteConfigController()
      ..config = const RemoteConfig(disabledFeatures: {'home_slogan'});
    await pumpApp(tester, size: const Size(430, 900), remoteConfig: remote);
    expect(find.byKey(const Key('home-headline')), findsNothing);
    expect(find.text('Featured ads selected for you'), findsNothing);
    expect(find.text('Want to advertise here?'), findsNothing);
    expect(tester.getTopLeft(find.text(search)).dy, lessThan(shown));
  });
}

class _MemoryHistory implements ViewHistoryRemote {
  final rows = <ViewedListing>[];
  final userIds = <String>{};
  final clearedUsers = <String>[];

  @override
  Future<void> clear() async => clearedUsers.add('me');

  @override
  Future<List<ViewedListing>> load() async => List.of(rows);

  @override
  Future<void> remove(String id) async {
    rows.removeWhere((entry) => entry.id == id);
  }

  @override
  Future<void> upsert(ViewedListing entry) async {
    userIds.add(entry.id);
    rows.removeWhere((item) => item.id == entry.id);
    rows.add(entry);
  }
}

class _Ads implements AdsRepository {
  List<Ad> ads = const [];

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => ads;

  @override
  Future<List<Ad>> search(String query) async => ads;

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

class _OneBanner implements BannerRepository {
  const _OneBanner();

  @override
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  }) async => const [
    HomeBanner(
      id: 'banner-1',
      imageUrl: 'https://example.com/banner.png',
      linkType: 'none',
    ),
  ];

  @override
  Stream<void> watchHome() => const Stream.empty();

  @override
  Future<void> recordClick(String id) async {}
}

Ad _ad(String id, String title) {
  return Ad(
    id: id,
    title: title,
    price: 25,
    currency: 'KWD',
    cityEn: 'Kuwait',
    cityAr: 'الكويت',
    category: AdCategory.vehicles,
    createdAt: DateTime.utc(2026, 11, 1),
  );
}
