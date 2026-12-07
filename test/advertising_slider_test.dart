import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/data/banner_repository.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/advertising_banner_section.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/chats/data/chat_repository.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  testWidgets('a slide keeps a 3:1 frame and the phone line is gone', (
    tester,
  ) async {
    await _pump(tester, preferences: preferences, banners: [_banner('one')]);

    expect(find.text('69663320'), findsNothing);
    expect(find.byKey(const Key('advertising-space')), findsNothing);
    final frame = tester.getSize(find.byKey(const Key('advertising-frame')));
    expect(frame.width / frame.height, closeTo(3.0, 0.08));
  });

  testWidgets('multi-banner peeks use 2/3 viewport and stay equal in light/dark', (
    tester,
  ) async {
    Future<Rect> pumpTheme(ThemeData theme) async {
      await _pump(
        tester,
        preferences: preferences,
        banners: [_banner('one'), _banner('two'), _banner('three')],
        theme: theme,
      );
      await tester.pumpAndSettle();
      final pageView = tester.widget<PageView>(
        find.byKey(const Key('advertising-slider')),
      );
      expect(pageView.controller?.viewportFraction, closeTo(2 / 3, 0.001));
      return tester.getRect(find.byKey(const Key('advertising-frame')));
    }

    final light = await pumpTheme(AppTheme.light(const Locale('en')));
    final dark = await pumpTheme(AppTheme.dark(const Locale('en')));
    expect(dark.width, closeTo(light.width, 0.5));
    expect(dark.height, closeTo(light.height, 0.5));
    expect(dark.left, closeTo(light.left, 0.5));
    expect(light.width / light.height, closeTo(3.0, 0.08));
  });

  testWidgets('no active banners hides the carousel', (tester) async {
    await _pump(tester, preferences: preferences, banners: const []);
    expect(find.byKey(const Key('advertising-slider')), findsNothing);
    expect(find.byKey(const Key('advertising-frame')), findsNothing);
  });

  testWidgets('banners advance every 5 seconds, pause, then loop', (
    tester,
  ) async {
    await _pump(
      tester,
      preferences: preferences,
      banners: [_banner('one'), _banner('two')],
      interval: AdvertisingBannerSection.slideEvery,
    );

    expect(_dot(tester, 0), greaterThan(_dot(tester, 1)));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('advertising-slider'))),
    );
    await tester.pump(AdvertisingBannerSection.slideEvery);
    expect(_dot(tester, 0), greaterThan(_dot(tester, 1)));

    await gesture.up();
    await tester.pump(AdvertisingBannerSection.slideEvery);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_dot(tester, 1), greaterThan(_dot(tester, 0)));

    await tester.pump(AdvertisingBannerSection.slideEvery);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_dot(tester, 0), greaterThan(_dot(tester, 1)));
  });

  testWidgets('one banner does not auto-slide and disposal cancels the timer', (
    tester,
  ) async {
    await _pump(
      tester,
      preferences: preferences,
      banners: [_banner('one')],
      interval: AdvertisingBannerSection.slideEvery,
    );
    expect(find.byKey(const Key('advertising-dot-0')), findsOneWidget);
    expect(find.byKey(const Key('advertising-dot-1')), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    expect(find.byKey(const Key('advertising-dot-0')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('home reloads a banner saved after the first empty result', (
    tester,
  ) async {
    final refresh = ListingsRefresh();
    final source = _MutableBanners();
    await _pump(
      tester,
      preferences: preferences,
      banners: const [],
      refresh: refresh,
      repository: source,
    );
    expect(find.byKey(const Key('advertising-slider')), findsNothing);

    source.banners = [_banner('vyron')];
    refresh.changed();
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
    expect(find.byKey(const Key('advertising-retry')), findsNothing);
  });

  testWidgets('a failed banner query can be retried', (tester) async {
    final source = _MutableBanners()..fail = true;
    await _pump(
      tester,
      preferences: preferences,
      banners: const [],
      repository: source,
    );
    expect(find.byKey(const Key('advertising-retry')), findsOneWidget);
    expect(find.byKey(const Key('advertising-slider')), findsNothing);

    source.fail = false;
    source.banners = [_banner('vyron')];
    await tester.tap(find.byKey(const Key('advertising-retry')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
    expect(find.text('Could not load'), findsNothing);
  });

  testWidgets('an open home shows the first banner without a manual refresh', (
    tester,
  ) async {
    final source = _MutableBanners();
    await _pump(
      tester,
      preferences: preferences,
      banners: const [],
      repository: source,
    );
    expect(find.byKey(const Key('advertising-slider')), findsNothing);

    source.banners = [_banner('vyron')];
    source.changes.add(null);
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
  });

  testWidgets('disabling the live banner hides it while home stays open', (
    tester,
  ) async {
    final source = _MutableBanners()..banners = [_banner('vyron')];
    await _pump(
      tester,
      preferences: preferences,
      banners: source.banners,
      repository: source,
    );
    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);

    source.banners = const [];
    source.changes.add(null);
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('advertising-slider')), findsNothing);
  });

  testWidgets('returning to the foreground reloads an already open home', (
    tester,
  ) async {
    final source = _MutableBanners();
    await _pump(
      tester,
      preferences: preferences,
      banners: const [],
      repository: source,
    );

    source.banners = [_banner('vyron')];
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('advertising-slider')), findsOneWidget);
  });

  testWidgets(
    'a website banner opens the saved address and a blank one does not',
    (tester) async {
      Uri? opened;
      AdvertisingBannerSection.debugLaunch = (uri) async {
        opened = uri;
        return true;
      };
      addTearDown(() => AdvertisingBannerSection.debugLaunch = null);

      await _pump(
        tester,
        preferences: preferences,
        banners: [
          const HomeBanner(
            id: 'site',
            imageUrl: 'https://example.com/site.png',
            linkType: 'url',
            linkValue: 'http://alsoor.shop/offer',
          ),
        ],
      );

      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNotNull);
      await tester.tap(find.byType(InkWell));
      await tester.pump();
      expect(opened.toString(), 'http://alsoor.shop/offer');
    },
  );

  testWidgets('a banner with no link has no tap action', (tester) async {
    await _pump(tester, preferences: preferences, banners: [_banner('plain')]);
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
  });

  testWidgets('a website that cannot be opened shows an error', (tester) async {
    AdvertisingBannerSection.debugLaunch = (_) async => false;
    addTearDown(() => AdvertisingBannerSection.debugLaunch = null);
    await _pump(
      tester,
      preferences: preferences,
      banners: [
        const HomeBanner(
          id: 'broken',
          imageUrl: 'https://example.com/broken.png',
          linkType: 'url',
          linkValue: 'https://alsoor.shop/missing',
        ),
      ],
    );

    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(find.text('This link could not be opened.'), findsOneWidget);
  });

  test('replacing an image at the same path changes the cached address', () {
    const path = 'https://example.com/banner-images/home/banner.jpg';
    final first = versionedBannerUrl(path, '2026-11-09T12:00:00Z');
    final second = versionedBannerUrl(path, '2026-11-09T12:05:00Z');
    expect(first, isNot(second));
    expect(first, contains('v=2026-11-09T12%3A00%3A00Z'));
    expect(bannerWebsiteUri('http://alsoor.shop'), isNotNull);
    expect(bannerWebsiteUri('https://alsoor.shop/a'), isNotNull);
    expect(bannerWebsiteUri('javascript:alert(1)'), isNull);
    expect(
      bannerAcceptsTap(
        const HomeBanner(id: 'n', imageUrl: 'x', linkType: 'none'),
      ),
      isFalse,
    );
    expect(
      bannerAcceptsTap(
        const HomeBanner(
          id: 'listing',
          imageUrl: 'x',
          linkType: 'listing',
          linkValue: '11111111-1111-1111-1111-111111111111',
        ),
      ),
      isTrue,
    );
  });
}

double _dot(WidgetTester tester, int index) {
  return tester.getSize(find.byKey(Key('advertising-dot-$index'))).width;
}

HomeBanner _banner(String id) {
  return HomeBanner(
    id: id,
    imageUrl: 'https://example.com/$id.png',
    linkType: 'none',
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required SharedPreferences preferences,
  required List<HomeBanner> banners,
  Duration? interval,
  ListingsRefresh? refresh,
  BannerRepository? repository,
  ThemeData? theme,
}) async {
  final auth = AuthController(const UnconfiguredAuthRepository());
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(const Locale('en')),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: AppScope(
        dependencies: AppDependencies(
          localeController: LocaleController(preferences),
          themeController: ThemeController(preferences),
          adsRepository: const EmptyAdsRepository(),
          listingsRefresh: refresh ?? ListingsRefresh(),
          authController: auth,
          listingsRepository: const UnavailableListingsRepository(),
          accountRepository: const UnavailableAccountRepository(),
          chatRepository: const UnavailableChatRepository(),
          bannerRepository: repository ?? _Banners(banners),
        ),
        child: Scaffold(
          body: AdvertisingBannerSection(autoSlideInterval: interval),
        ),
      ),
    ),
  );
  await tester.pump();
}

class _MutableBanners implements BannerRepository {
  List<HomeBanner> banners = const [];
  var fail = false;
  final changes = StreamController<void>.broadcast();

  @override
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  }) async {
    if (fail) throw Exception('banner query failed');
    return banners;
  }

  @override
  Stream<void> watchHome() => changes.stream;

  @override
  Future<void> recordClick(String id) async {}
}

class _Banners implements BannerRepository {
  const _Banners(this.banners);

  final List<HomeBanner> banners;

  @override
  Future<List<HomeBanner>> fetchHome({
    String? languageCode,
    String? countryId,
    bool onCategories = false,
  }) async => banners;

  @override
  Stream<void> watchHome() => const Stream.empty();

  @override
  Future<void> recordClick(String id) async {}
}
