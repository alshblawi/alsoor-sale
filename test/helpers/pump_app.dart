import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/app.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/ads/application/compare_tray.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/data/banner_repository.dart';
import 'package:foursale_pro/features/categories/data/category_image_catalog.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/chats/data/chat_repository.dart';
import 'package:foursale_pro/features/find_it/data/find_it_repository.dart';
import 'package:foursale_pro/features/stores/data/store_repository.dart';
import 'package:foursale_pro/features/history/application/view_history_controller.dart';
import 'package:foursale_pro/features/home/data/homepage_copy.dart';
import 'package:foursale_pro/features/home/data/remote_config.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/location/application/browse_country.dart';
import 'package:foursale_pro/features/onboarding/application/onboarding_controller.dart';
import 'package:foursale_pro/features/profile/data/verification_repository.dart';
import 'package:foursale_pro/features/onboarding/domain/onboarding_gate.dart';
import 'package:foursale_pro/features/safety/data/safety_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scripted_chat_repository.dart';

/// Pumps the full app at a phone-like width with a tall viewport so that
/// the whole Home screen is laid out.
///
/// Auth defaults to a signed-out client with no Supabase configuration.
/// Passing [authRepository] does not perform a sign-in.
Future<SharedPreferences> pumpApp(
  WidgetTester tester, {
  Map<String, Object> preferences = const {},
  Size size = const Size(430, 2400),
  AuthRepository? authRepository,
  ListingsRepository? listingsRepository,
  AdsRepository? adsRepository,
  BannerRepository? bannerRepository,
  CategoryImageCatalog? categoryImages,
  AccountRepository? accountRepository,
  AdminRepository? adminRepository,
  ChatRepository? chatRepository,
  FindItRepository? findItRepository,
  StoreRepository? storeRepository,
  SafetyRepository? safetyRepository,
  VerificationRepository? verificationRepository,
  VerificationAdminRepository? verificationAdmin,
  HomepageCopyRepository? homepageCopyRepository,
  RemoteConfigController? remoteConfig,
  CompareTray? compareTray,
  ListingsRefresh? listingsRefresh,
  BrowseCountryController? browseCountry,
  bool rememberCountry = false,
  bool website = false,
  String? initialLocation,
  GoRouter? router,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  HomepageHeadlines.debugReset();
  // Widget tests that already completed onboarding default to English so
  // existing English string finders keep working. Do NOT inject app.locale on
  // first-launch fixtures — OnboardingGate treats app.locale as prior usage.
  // Product cold-start still defaults to Arabic when prefs are empty.
  final firstLaunch = preferences[OnboardingGate.completedKey] == false;
  final hasLocalePref =
      preferences.containsKey(LocaleController.storageKey) ||
      preferences.keys.any(LocaleController.legacyStorageKeys.contains);
  SharedPreferences.setMockInitialValues({
    if (!firstLaunch) OnboardingGate.completedKey: true,
    if (!firstLaunch && !hasLocalePref) LocaleController.storageKey: 'en',
    ...preferences,
  });
  final prefs = await SharedPreferences.getInstance();
  final onboarding = OnboardingController(prefs);
  final authController = AuthController(
    authRepository ?? const UnconfiguredAuthRepository(),
  );
  final ads = adsRepository ?? const EmptyAdsRepository();

  await tester.pumpWidget(
    FourSaleApp(
      router: router,
      initialLocation: initialLocation,
      website: website,
      dependencies: AppDependencies(
        localeController: LocaleController(prefs),
        themeController: ThemeController(prefs),
        onboarding: onboarding,
        adsRepository: ads,
        listingsRefresh: listingsRefresh ?? ListingsRefresh(),
        authController: authController,
        viewHistory: ViewHistoryController(
          prefs,
          auth: authController,
          isSignedIn: () => authController.isSignedIn,
        ),
        browseCountry:
            browseCountry ??
            (rememberCountry ? BrowseCountryController(prefs) : null),
        listingsRepository:
            listingsRepository ?? const UnavailableListingsRepository(),
        accountRepository:
            accountRepository ?? const UnavailableAccountRepository(),
        adminRepository: adminRepository ?? const UnavailableAdminRepository(),
        chatRepository: chatRepository ?? ScriptedChatRepository(),
        findItRepository:
            findItRepository ?? const UnavailableFindItRepository(),
        storeRepository: storeRepository ?? const UnavailableStoreRepository(),
        safetyRepository:
            safetyRepository ?? const UnavailableSafetyRepository(),
        bannerRepository: bannerRepository ?? const EmptyBannerRepository(),
        categoryImages: categoryImages,
        verificationRepository:
            verificationRepository ?? const UnavailableVerificationRepository(),
        verificationAdmin:
            verificationAdmin ?? const UnavailableVerificationAdminRepository(),
        homepageCopyRepository:
            homepageCopyRepository ?? const UnavailableHomepageCopyRepository(),
        remoteConfig: remoteConfig,
        compareTray: compareTray,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}
