import 'package:flutter/widgets.dart';

import '../../features/account/data/account_repository.dart';
import '../../features/admin/data/admin_repository.dart';
import '../../features/admin/data/market_admin_repository.dart';
import '../../features/ads/application/compare_tray.dart';
import '../../features/ads/application/listings_refresh.dart';
import '../../features/ads/data/ads_repository.dart';
import '../../features/ads/data/banner_repository.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/chats/data/chat_repository.dart';
import '../../features/find_it/data/find_it_repository.dart';
import '../../features/car_businesses/data/car_business_repository.dart';
import '../../features/stores/data/store_repository.dart';
import '../../features/history/application/view_history_controller.dart';
import '../../features/home/data/homepage_copy.dart';
import '../../features/home/data/remote_config.dart';
import '../../features/listings/data/listings_repository.dart';
import '../../features/safety/data/safety_repository.dart';
import '../../features/categories/data/category_image_catalog.dart';
import '../../features/location/application/browse_country.dart';
import '../../features/profile/data/verification_repository.dart';
import '../../features/onboarding/application/onboarding_controller.dart';
import '../localization/locale_controller.dart';
import '../theme/theme_controller.dart';

/// Lightweight dependency container exposed to the widget tree.
class AppDependencies {
  const AppDependencies({
    required this.localeController,
    required this.themeController,
    required this.adsRepository,
    required this.listingsRefresh,
    required this.authController,
    required this.listingsRepository,
    required this.accountRepository,
    required this.chatRepository,
    this.safetyRepository = const UnavailableSafetyRepository(),
    this.adminRepository = const UnavailableAdminRepository(),
    this.marketAdmin = const UnavailableMarketAdminRepository(),
    this.bannerRepository = const EmptyBannerRepository(),
    this.categoryImages,
    this.browseCountry,
    this.compareTray,
    this.onboarding,
    this.viewHistory,
    this.readAppStoreId,
    this.verificationRepository = const UnavailableVerificationRepository(),
    this.verificationAdmin = const UnavailableVerificationAdminRepository(),
    this.homepageCopyRepository = const UnavailableHomepageCopyRepository(),
    this.remoteConfig,
    this.findItRepository = const UnavailableFindItRepository(),
    this.storeRepository = const UnavailableStoreRepository(),
    this.carBusinesses = const UnavailableCarBusinessRepository(),
  });

  final LocaleController localeController;
  final ThemeController themeController;
  final AdsRepository adsRepository;
  final ListingsRefresh listingsRefresh;
  final AuthController authController;
  final ListingsRepository listingsRepository;
  final AccountRepository accountRepository;
  final ChatRepository chatRepository;
  final SafetyRepository safetyRepository;
  final AdminRepository adminRepository;
  final MarketAdminRepository marketAdmin;
  final BannerRepository bannerRepository;
  final CategoryImageCatalog? categoryImages;
  final BrowseCountryController? browseCountry;
  final CompareTray? compareTray;
  final OnboardingController? onboarding;
  final ViewHistoryController? viewHistory;
  final VerificationRepository verificationRepository;
  final VerificationAdminRepository verificationAdmin;
  final HomepageCopyRepository homepageCopyRepository;
  final RemoteConfigController? remoteConfig;
  final FindItRepository findItRepository;
  final StoreRepository storeRepository;
  final CarBusinessRepository carBusinesses;

  /// Reads the published iOS App Store ID, when one has been configured.
  final Future<String?> Function()? readAppStoreId;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.dependencies, required super.child});

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in the widget tree.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
