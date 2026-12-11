import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/admin/administrator_directory.dart';
import 'core/notifications/push_service.dart';
import 'core/config/supabase_config.dart';
import 'core/di/app_scope.dart';
import 'core/localization/locale_controller.dart';
import 'core/theme/theme_controller.dart';
import 'features/location/application/browse_country.dart';
import 'features/splash/application/app_preload.dart';
import 'features/splash/application/startup_progress.dart';
import 'features/splash/application/startup_timing.dart';
import 'features/splash/presentation/splash_view.dart';
import 'features/account/application/app_review.dart';
import 'features/account/data/account_repository.dart';
import 'features/chats/data/chat_repository.dart';
import 'features/chats/data/supabase_chat_repository.dart';
import 'features/find_it/data/find_it_repository.dart';
import 'features/find_it/data/supabase_find_it_repository.dart';
import 'features/car_businesses/data/car_business_repository.dart';
import 'features/stores/data/store_repository.dart';
import 'features/stores/data/supabase_store_repository.dart';
import 'features/account/data/supabase_account_repository.dart';
import 'features/admin/data/admin_repository.dart';
import 'features/admin/data/market_admin_repository.dart';
import 'features/ads/application/compare_tray.dart';
import 'features/ads/application/listings_refresh.dart';
import 'features/ads/application/watermark_scale.dart';
import 'features/ads/data/ads_repository.dart';
import 'features/ads/data/fullscreen_ad.dart';
import 'features/ads/data/listing_quota.dart';
import 'features/ads/data/listing_sync.dart';
import 'features/ads/domain/listing_share.dart';
import 'features/stories/data/story_sync.dart';
import 'features/ads/data/supabase_ads_repository.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/domain/signup_verification.dart';
import 'routing/app_routes.dart';
import 'features/auth/application/verification_sync.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'features/auth/domain/auth_links.dart';
import 'features/ads/data/banner_repository.dart';
import 'features/categories/data/category_image_catalog.dart';
import 'features/categories/data/supabase_category_images.dart';
import 'features/history/application/view_history_controller.dart';
import 'features/history/data/supabase_view_history.dart';
import 'features/listings/data/listings_repository.dart';
import 'features/listings/data/market_catalog_store.dart';
import 'features/safety/data/safety_repository.dart';
import 'features/safety/data/supabase_safety_repository.dart';
import 'features/listings/data/supabase_listings_repository.dart';
import 'features/home/data/home_snapshot.dart';
import 'features/home/data/homepage_copy.dart';
import 'features/home/data/remote_config.dart';
import 'features/home/data/supabase_homepage_copy.dart';
import 'features/ads/data/public_image_store.dart';
import 'features/stories/data/official_story_repository.dart';
import 'features/onboarding/application/onboarding_controller.dart';
import 'features/profile/data/verification_repository.dart';

const _startupChannel = MethodChannel('alsoor/startup');

Future<void> _signalNativeFirstFrame() async {
  try {
    await _startupChannel.invokeMethod<void>('flutterFirstFrame');
  } catch (_) {
    // Native host may not register the channel (tests / web).
  }
}

Future<void> main() async {
  StartupTiming.start();
  StartupTiming.mark('main');
  WidgetsFlutterBinding.ensureInitialized();
  StartupTiming.mark('binding_ready');
  PaintingBinding.instance.imageCache.maximumSize = 300;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 80 << 20;

  // Decode orbit icons in parallel — do NOT await before runApp (that delayed
  // the first Flutter frame by ~100–140ms and extended the blank window).
  // Rings + brand paint on frame 1; icons attach via OrbitIconStore when ready.
  if (!kIsWeb) {
    unawaited(OrbitIconStore.warm());
    unawaited(_warmSplashRemainder());
  }

  // Resolve language before the first frame. Fresh install → Arabic.
  // A stored preference (canonical or legacy) stays authoritative.
  // Optional capture overrides:
  //   --dart-define=SPLASH_LANG=ar|en  (splash lock only)
  //   --dart-define=SET_LOCALE=ar|en   (persist + splash lock, for QA)
  const forcedSplashLang = String.fromEnvironment('SPLASH_LANG');
  const setLocaleDefine = String.fromEnvironment('SET_LOCALE');
  // Persist QA locale first when requested, then resolve splash language.
  if (setLocaleDefine == 'ar' || setLocaleDefine == 'en') {
    try {
      final preferences = await SharedPreferences.getInstance().timeout(
        const Duration(milliseconds: 60),
      );
      await preferences.setString(LocaleController.storageKey, setLocaleDefine);
    } catch (_) {}
  }
  if (forcedSplashLang == 'ar' || forcedSplashLang == 'en') {
    SplashView.languageCode = forcedSplashLang;
  } else if (SplashView.languageCode != 'ar' &&
      SplashView.languageCode != 'en') {
    // Default Arabic immediately, then try a very short prefs read so an
    // existing English user is still honored without blocking cold start.
    SplashView.languageCode = defaultSplashLanguage();
    try {
      final preferences = await SharedPreferences.getInstance().timeout(
        const Duration(milliseconds: 60),
      );
      _applySplashLanguage(preferences);
    } catch (_) {
      SplashView.languageCode = defaultSplashLanguage();
    }
  }

  StartupTiming.mark(
    'runApp',
    extra: 'lang=${SplashView.languageCode} '
        'icons=${OrbitIconStore.icons.length}',
  );
  runApp(const StartupApp());
}

/// Product default for splash when nothing is saved. Never follows the device.
String defaultSplashLanguage() => 'ar';

Future<void> _warmSplashRemainder() async {
  Future<void> warmAsset(String asset) async {
    try {
      await rootBundle.load(asset);
    } catch (_) {}
  }

  // Finish icon decode if the brief pre-runApp wait timed out.
  try {
    await OrbitIconStore.warm().timeout(const Duration(milliseconds: 800));
  } catch (_) {}
  try {
    await Future.wait([
      warmAsset('assets/fonts/Tajawal-Bold.ttf'),
      warmAsset('assets/fonts/Tajawal-Medium.ttf'),
      warmAsset('assets/fonts/Tajawal-Regular.ttf'),
    ]).timeout(const Duration(milliseconds: 800));
  } catch (_) {}
}

void _applySplashLanguage(SharedPreferences preferences) {
  for (final key in <String>[
    LocaleController.storageKey,
    ...LocaleController.legacyStorageKeys,
  ]) {
    final saved = preferences.getString(key)?.trim().toLowerCase();
    if (saved == 'ar' || saved == 'en') {
      SplashView.languageCode = saved;
      return;
    }
  }
  SplashView.languageCode = defaultSplashLanguage();
}

/// Shows the splash on the first frame while the existing startup work runs.
class StartupApp extends StatefulWidget {
  const StartupApp({super.key});

  @override
  State<StartupApp> createState() => _StartupAppState();
}

class _StartupAppState extends State<StartupApp> {
  final StartupProgress _progress = StartupProgress();
  Widget _child = const ColoredBox(color: SplashView.sky);
  var _ready = false;

  @override
  void initState() {
    super.initState();
    // The splash paints on the first frame. Startup begins after that frame
    // so Supabase and the network do not delay the animation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupTiming.mark(
        'first_frame',
        extra: 'lang=${SplashView.languageCode} '
            'icons=${OrbitIconStore.icons.length}',
      );
      // Drop the native white splashScreenView as soon as Flutter has painted
      // — do not wait for the slower iOS didRender callback (~2s on debug sim).
      unawaited(_signalNativeFirstFrame());
      if (!mounted) return;
      unawaited(_open());
    });
  }

  Future<void> _open() async {
    final app = await _createApp(_progress);
    if (!mounted) return;
    setState(() {
      _child = app;
      _ready = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppBoot(hold: !_ready, progress: _progress, child: _child);
  }
}

Future<Widget> _createApp(StartupProgress progress) async {
  final preferencesFuture = SharedPreferences.getInstance();
  final supabaseFuture = _initializeSupabase(SupabaseConfig.fromEnvironment());
  final snapshotFuture = HomeSnapshot.restore();
  final preferences = await preferencesFuture;
  await HomepageHeadlines.restore(preferences);
  _applySplashLanguage(preferences);
  progress.mark(StartupProgress.services, 0.35);
  final supabaseReady = await supabaseFuture.timeout(
    const Duration(seconds: 4),
    onTimeout: () => false,
  );
  await snapshotFuture;
  unawaited(PublicImageStore.warm(HomeSnapshot.imageUrls));
  final client = supabaseReady ? Supabase.instance.client : null;
  if (client != null) {
    unawaited(
      AdministratorDirectory.refresh(
        client,
      ).timeout(const Duration(seconds: 4), onTimeout: () {}),
    );
  }
  final onboarding = OnboardingController(preferences);
  if (!onboarding.shouldShow) {
    unawaited(onboarding.acknowledgeExistingInstall());
  }
  // Defer notification permission until splash finishes so the dialog
  // cannot cover or interrupt the first-frame animation.
  unawaited(_startPushAfterSplash(client));
  final authRepository = client == null
      ? const UnconfiguredAuthRepository()
      : SupabaseAuthRepository(client);
  final authController = AuthController(authRepository);
  if (client != null) {
    VerificationSync.attach(client, authController);
    unawaited(FullscreenAdSession.prepare(client));
    unawaited(OfficialIdentity.refresh(client));
    unawaited(
      Future<void>.delayed(const Duration(seconds: 3), () {
        return MarketCatalogStore.refresh(client);
      }),
    );
  }
  final listingsRepository = client == null
      ? const UnavailableListingsRepository()
      : SupabaseListingsRepository(client);
  final adsRepository = client == null
      ? const EmptyAdsRepository()
      : SupabaseAdsRepository(client);
  final listingsRefresh = ListingsRefresh();
  await WatermarkScale.instance.restore(preferences);
  if (client != null) {
    final listings = ListingSync(client: client, refresh: listingsRefresh);
    final stories = StorySync(client: client);
    ListingRealtime.pauseSockets = () {
      unawaited(listings.stop());
      unawaited(stories.stop());
    };
    ListingRealtime.resumeSockets = () {
      listings.start();
      stories.start();
    };
    listings.start();
    stories.start();
  }
  final browseCountry = BrowseCountryController(preferences);
  if (adsRepository is SupabaseAdsRepository) {
    final ads = adsRepository;
    listingsRefresh.addListener(ads.invalidatePublicListings);
    ads.applyCountry(browseCountry.countryId);
    browseCountry.addListener(() {
      ads.applyCountry(browseCountry.countryId);
      listingsRefresh.changed();
    });
  }
  final accountRepository = client == null
      ? const UnavailableAccountRepository()
      : SupabaseAccountRepository(client);
  final chatRepository = client == null
      ? const UnavailableChatRepository()
      : SupabaseChatRepository(client);
  final findItRepository = client == null
      ? const UnavailableFindItRepository()
      : SupabaseFindItRepository(client);
  final storeRepository = client == null
      ? const UnavailableStoreRepository()
      : SupabaseStoreRepository(client);
  final carBusinesses = client == null
      ? const UnavailableCarBusinessRepository()
      : SupabaseCarBusinessRepository(client);
  final categoryImages = client == null
      ? null
      : CategoryImageCatalog(
          load: () => loadCategoryImages(client),
          loadNames: () => loadCategoryNames(client),
        );
  categoryImages?.startPeriodicRefresh();
  final locale = LocaleController(preferences);
  progress.mark(StartupProgress.services);
  progress.mark(StartupProgress.session);
  final remoteConfig = RemoteConfigController(
    repository: client == null ? null : SupabaseRemoteConfigRepository(client),
  );
  unawaited(remoteConfig.refresh());
  final banners = client == null
      ? const EmptyBannerRepository()
      : SupabaseBannerRepository(client);
  unawaited(
    AppPreload.start(
      progress: progress,
      languageCode: SplashView.languageCode ?? 'ar',
      countryId: browseCountry.countryId,
      ads: adsRepository is SupabaseAdsRepository ? adsRepository : null,
      banners: banners,
      categories: categoryImages,
      listings: listingsRepository is SupabaseListingsRepository
          ? listingsRepository
          : null,
      account: accountRepository is SupabaseAccountRepository
          ? accountRepository
          : null,
      chats: chatRepository is SupabaseChatRepository ? chatRepository : null,
      signedIn: authController.isSignedIn,
    ),
  );

  final pending = SignupVerificationStore.read(preferences);
  String? resumeVerification;
  if (authController.isSignedIn) {
    if (pending != null) await SignupVerificationStore.clear(preferences);
  } else if (pending != null && pending.shouldResume) {
    resumeVerification = AppRoutes.verifyEmailFor(pending.email);
  }

  String? sharedListing;
  try {
    // Short timeout — deep links must not delay the splash→home handoff.
    sharedListing = listingLocationFromShareUri(
      await AppLinks().getInitialLink().timeout(
        const Duration(milliseconds: 200),
      ),
    );
  } catch (_) {}

  return FourSaleApp(
    initialLocation: sharedListing ?? resumeVerification,
    dependencies: AppDependencies(
      localeController: locale,
      themeController: ThemeController(preferences),
      adsRepository: adsRepository,
      listingsRefresh: listingsRefresh,
      authController: authController,
      listingsRepository: listingsRepository,
      accountRepository: accountRepository,
      chatRepository: chatRepository,
      safetyRepository: client == null
          ? const UnavailableSafetyRepository()
          : SupabaseSafetyRepository(client),
      adminRepository: client == null
          ? const UnavailableAdminRepository()
          : SupabaseAdminRepository(client),
      marketAdmin: client == null
          ? const UnavailableMarketAdminRepository()
          : SupabaseMarketAdminRepository(client),
      bannerRepository: banners,
      categoryImages: categoryImages,
      browseCountry: browseCountry,
      compareTray: CompareTray(),
      onboarding: onboarding,
      viewHistory: ViewHistoryController(
        preferences,
        remote: client == null ? null : SupabaseViewHistory(client),
        auth: authController,
        isSignedIn: () => authController.isSignedIn,
      ),
      verificationRepository: client == null
          ? const UnavailableVerificationRepository()
          : SupabaseVerificationRepository(client),
      homepageCopyRepository: client == null
          ? const UnavailableHomepageCopyRepository()
          : SupabaseHomepageCopyRepository(client),
      remoteConfig: remoteConfig,
      verificationAdmin: client == null
          ? const UnavailableVerificationAdminRepository()
          : SupabaseVerificationAdminRepository(client),
      readAppStoreId: client == null ? null : () => readIosAppStoreId(client),
      findItRepository: findItRepository,
      storeRepository: storeRepository,
      carBusinesses: carBusinesses,
    ),
  );
}

/// Initializes Supabase only when a valid client configuration was provided.
///
/// Sessions are stored by supabase_flutter and restored on the next launch.
/// `forsale://auth/callback` is the only deep link exchanged for a session.
/// Any failure is logged and the app continues to start without Supabase.
Future<void> _startPushAfterSplash(SupabaseClient? client) async {
  try {
    if (!LaunchSequence.splashFinished.value) {
      final done = Completer<void>();
      void onSplash() {
        if (!LaunchSequence.splashFinished.value) return;
        LaunchSequence.splashFinished.removeListener(onSplash);
        if (!done.isCompleted) done.complete();
      }

      LaunchSequence.splashFinished.addListener(onSplash);
      await done.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          LaunchSequence.splashFinished.removeListener(onSplash);
        },
      );
    }
    await PushService.start(client);
  } catch (error) {
    debugPrint('Push startup failed: $error');
  }
}

Future<bool> _initializeSupabase(SupabaseConfig config) async {
  final issue = config.issue;
  if (issue != null) {
    if (issue != SupabaseConfigIssue.notProvided) {
      debugPrint('Supabase disabled: ${issue.name}.');
    } else if (kDebugMode) {
      debugPrint(
        'Supabase not configured. Run with '
        '--dart-define-from-file=config/supabase.json to enable it.',
      );
    }
    return false;
  }

  try {
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.publishableKey,
      debug: kDebugMode,
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        detectSessionInUri: true,
        persistSession: true,
        detectSessionInUriPredicate: AuthLinks.isAuthCallback,
      ),
    );
    return true;
  } catch (error) {
    debugPrint('Supabase initialization failed: $error');
    return false;
  }
}
