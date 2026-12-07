import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/di/app_scope.dart';
import '../features/add_ad/presentation/add_ad_screen.dart';
import '../features/add_ad/presentation/edit_listing_screen.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/auth_callback_screen.dart';
import '../features/auth/presentation/email_verified_screen.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/phone_auth_screen.dart';
import '../features/auth/presentation/company_setup_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/categories/domain/ad_category.dart';
import '../features/categories/domain/category_groups.dart';
import '../features/categories/domain/category_hub.dart';
import 'category_back.dart';
import '../features/categories/presentation/categories_screen.dart';
import '../features/categories/presentation/category_ads_screen.dart';
import '../shared/widgets/app_back_button.dart';
import '../features/car_businesses/domain/car_business.dart';
import '../features/car_businesses/presentation/business_car_form_screen.dart';
import '../features/car_businesses/presentation/business_registration_screen.dart';
import '../features/car_businesses/presentation/car_business_screens.dart';
import '../features/categories/presentation/category_hub_screen.dart';
import '../features/chats/presentation/chats_screen.dart';
import '../features/chats/presentation/conversation_screen.dart';
import '../features/chats/presentation/live_support_screen.dart';
import '../features/account/presentation/seller_profile_screen.dart';
import '../features/ads/presentation/compare_screen.dart';
import '../features/ads/presentation/listing_detail_screen.dart';
import '../features/ads/presentation/video_feed_screen.dart';
import '../features/search/presentation/map_search_screen.dart';
import '../features/account/presentation/content_screens.dart';
import '../features/history/presentation/recently_viewed_screen.dart';
import '../features/account/presentation/home_sidebar.dart';
import '../features/stories/presentation/admin_stories_screen.dart';
import '../features/stories/presentation/story_viewer_screen.dart';
import '../features/account/presentation/library_screens.dart';
import '../features/account/presentation/menu_settings_screen.dart';
import '../features/admin/presentation/admin_dashboard_screen.dart';
import '../features/admin/presentation/admin_user_detail_screen.dart';
import '../features/stores/presentation/store_browse_screens.dart';
import '../features/account/presentation/notification_screens.dart';
import '../features/account/presentation/support_screens.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/profile/presentation/verification_request_screen.dart';
import '../features/profile/presentation/saved_searches_screen.dart';
import '../features/safety/presentation/blocked_users_screen.dart';
import '../features/find_it/presentation/buyer_request_detail_screen.dart';
import '../features/find_it/presentation/compare_offers_screen.dart';
import '../features/find_it/presentation/create_buyer_request_screen.dart';
import '../features/find_it/presentation/create_offer_screen.dart';
import '../features/find_it/presentation/find_it_home_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../shared/layout/app_shell.dart';
import '../shared/layout/keyboard_dismiss.dart';
import '../shared/layout/not_found_screen.dart';
import 'app_routes.dart';
import 'auth_redirect.dart';

Widget _categoryFeedPage(GoRouterState state) {
  final query = state.uri.queryParameters;
  final raw = state.pathParameters[AppRoutes.categorySlugParam]!;
  final subcategory = query['subcategory'];
  final nested = subcategory != null && subcategory.isNotEmpty;
  final cardSlug = nested ? subcategory : raw;
  final mainFeed = !nested && AdCategory.fromSlug(raw) != null;
  final search = query['q']?.trim() ?? '';
  if (!mainFeed && categoryHasChildCards(cardSlug) && search.isEmpty) {
    return CategoryRouteScope(child: CategoryChildGrid(slug: cardSlug));
  }
  final target = categoryScreenTarget(raw, subcategory: subcategory);
  return CategoryRouteScope(
    child: CategoryAdsScreen(
      slug: target.slug,
      subcategorySlug: target.subcategorySlug,
      groupSlug: target.groupSlug,
      condition: query['condition'],
      origin: query['origin'],
      query: search,
    ),
  );
}

Widget _categoryPage(String slug) {
  if (slug == AdCategory.digitalStores.slug) {
    return const StoreDirectoryScreen();
  }
  final category = AdCategory.fromSlug(slug);
  if (category != null &&
      (categoryHubSections(category) != null ||
          categoryHubTiles(category).isNotEmpty)) {
    return CategoryHubScreen(category: category);
  }
  if (categoryHasChildCards(slug)) {
    return CategoryRouteScope(child: CategoryChildGrid(slug: slug));
  }
  final target = categoryScreenTarget(slug);
  return CategoryRouteScope(
    child: CategoryAdsScreen(
      slug: target.slug,
      subcategorySlug: target.subcategorySlug,
      groupSlug: target.groupSlug,
    ),
  );
}

GoRouter createAppRouter({
  required AuthController authController,
  String initialLocation = AppRoutes.home,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [KeyboardDismissObserver()],
    initialLocation: initialLocation,
    refreshListenable: authController,
    errorBuilder: (context, state) => const NotFoundScreen(),
    redirect: (context, state) {
      if (state.uri.path == '/' || state.uri.path.isEmpty) {
        return AppRoutes.home;
      }
      final target = resolveAuthRedirect(
        phase: authController.phase,
        uri: state.uri,
      );
      if (target == null) return null;
      final resolved = Uri.parse(target);
      if (resolved.path == state.uri.path &&
          resolved.query == state.uri.query) {
        return null;
      }
      return target;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            observers: [KeyboardDismissObserver()],
            routes: [
              GoRoute(
                path: AppRoutes.home,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: [KeyboardDismissObserver()],
            routes: [
              GoRoute(
                path: AppRoutes.categories,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: CategoriesScreen()),
                routes: [
                  GoRoute(
                    path: ':${AppRoutes.categorySlugParam}',
                    builder: (context, state) {
                      final slug =
                          state.pathParameters[AppRoutes.categorySlugParam]!;
                      return _categoryPage(slug);
                    },
                    routes: [
                      GoRoute(
                        path: 'feed',
                        builder: (context, state) => _categoryFeedPage(state),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: [KeyboardDismissObserver()],
            routes: [
              GoRoute(
                path: AppRoutes.addAd,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: AddAdScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: [KeyboardDismissObserver()],
            routes: [
              GoRoute(
                path: AppRoutes.chats,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: ChatsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: [KeyboardDismissObserver()],
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      // Copies of the tab routes. They exist so a page that is already above
      // the shell can open a category or the add-ad form without cloning the
      // shell page key onto the same navigator.
      GoRoute(
        path: '/overlay${AppRoutes.home}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/overlay${AppRoutes.addAd}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AddAdScreen(),
      ),
      GoRoute(
        path: '/overlay${AppRoutes.chats}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ChatsScreen(),
      ),
      GoRoute(
        path: '/overlay${AppRoutes.profile}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/overlay${AppRoutes.categories}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CategoriesScreen(),
        routes: [
          GoRoute(
            path: ':${AppRoutes.categorySlugParam}',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => _categoryPage(
              state.pathParameters[AppRoutes.categorySlugParam]!,
            ),
            routes: [
              GoRoute(
                path: 'feed',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => _categoryFeedPage(state),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.search,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: SearchScreen(
            initialQuery: state.uri.queryParameters['q'],
            openFilters: state.uri.queryParameters['filters'] == '1',
          ),
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          transitionsBuilder: appPlatformTransition,
        ),
      ),
      GoRoute(
        path: AppRoutes.mapSearch,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MapSearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.compare,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CompareScreen(),
      ),
      GoRoute(
        path: AppRoutes.videos,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const VideoFeedScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.listing}/:${AppRoutes.listingIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ListingDetailScreen(
          id: state.pathParameters[AppRoutes.listingIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.menu,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => buildMenuPage(state),
      ),
      GoRoute(
        path: AppRoutes.about,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoutes.favorites,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: AppRoutes.recentlyViewed,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecentlyViewedScreen(),
      ),
      GoRoute(
        path: AppRoutes.myAds,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MyAdsScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.editAd}/:${AppRoutes.listingIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => EditListingScreen(
          id: state.pathParameters[AppRoutes.listingIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.follows,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FollowsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.webQr,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const WebQrScreen(),
      ),
      GoRoute(
        path: AppRoutes.support,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: AppRoutes.liveSupport,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LiveSupportScreen(),
      ),
      GoRoute(
        path: AppRoutes.administration,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const SupportScreen(kind: SupportDeskKind.administration),
      ),
      GoRoute(
        path: AppRoutes.addDealership,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => _registration(context, CarBusinessKind.dealership),
      ),
      GoRoute(
        path: AppRoutes.addAgency,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => _registration(context, CarBusinessKind.agency),
      ),
      GoRoute(
        path: AppRoutes.addRentalOffice,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => _registration(context, CarBusinessKind.rental),
      ),
      GoRoute(
        path: '${AppRoutes.support}/:${AppRoutes.ticketIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SupportThreadScreen(
          ticketId: state.pathParameters[AppRoutes.ticketIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.carouselAdvertising,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SupportScreen(
          kind: SupportDeskKind.advertising,
          subjectOverride: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.accountVerification,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const SupportScreen(kind: SupportDeskKind.accountVerification),
      ),
      GoRoute(
        path: AppRoutes.verificationRequest,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const VerificationRequestScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.carouselAdvertising}/:${AppRoutes.ticketIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SupportThreadScreen(
          ticketId: state.pathParameters[AppRoutes.ticketIdParam] ?? '',
          kind: SupportDeskKind.advertising,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.seller}/:${AppRoutes.listingIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SellerProfileScreen(
          id: state.pathParameters[AppRoutes.listingIdParam] ?? '',
          company: false,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.company}/:${AppRoutes.listingIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SellerProfileScreen(
          id: state.pathParameters[AppRoutes.listingIdParam] ?? '',
          company: true,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.conversation}/listing/:${AppRoutes.listingIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ConversationScreen.forListing(
          listingId: state.pathParameters[AppRoutes.listingIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: '${AppRoutes.conversation}/:${AppRoutes.listingIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ConversationScreen(
          id: state.pathParameters[AppRoutes.listingIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.terms,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const LegalScreen(document: LegalDocument.terms),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            const LegalScreen(document: LegalDocument.privacy),
      ),
      GoRoute(
        path: AppRoutes.menuSettings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MenuSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.storyComposer,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StoryComposerPage(),
      ),
      GoRoute(
        path: '${AppRoutes.officialStory}/:id',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: StoryViewerScreen(storyId: state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/cars/:kind',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final kind = CarBusiness.kindFrom(state.pathParameters['kind']);
          if (kind == null) return const NotFoundScreen();
          return CarBusinessDirectoryScreen(kind: kind);
        },
        routes: [
          GoRoute(
            path: ':slug',
            builder: (context, state) => CarBusinessProfileScreen(
              slug: state.pathParameters['slug'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.businessCar,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => BusinessCarFormScreen(
          businessId: state.uri.queryParameters['business'] ?? '',
          listingId: state.uri.queryParameters['listing'],
        ),
      ),
      GoRoute(
        path: AppRoutes.carBusinessManage,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => CarBusinessManageScreen(
          businessId: state.uri.queryParameters['id'],
          creating: state.uri.queryParameters['create'] == '1',
        ),
      ),
      GoRoute(
        path: AppRoutes.storeDashboard,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: AppRoutes.storeBranding,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: AppRoutes.storeOfferEditor,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: '/menu/store/products/new',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: '/menu/store/products/:productId',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: '/stores/:slug',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: '/stores/:slug/products/:productId',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) => AppRoutes.category('digital-stores'),
      ),
      GoRoute(
        path: AppRoutes.admin,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.admin}/user/:number',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            AdminUserDetailScreen(number: state.pathParameters['number'] ?? ''),
      ),
      GoRoute(
        path: '${AppRoutes.admin}/:section',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            AdminDashboardScreen(section: state.pathParameters['section']),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.savedSearches,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SavedSearchesScreen(),
      ),
      GoRoute(
        path: AppRoutes.blockedUsers,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const BlockedUsersScreen(),
      ),
      GoRoute(
        path: AppRoutes.findIt,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FindItHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.findItCreate,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CreateBuyerRequestScreen(),
      ),
      GoRoute(
        path:
            '${AppRoutes.findIt}/request/:${AppRoutes.findItRequestIdParam}/edit',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => CreateBuyerRequestScreen(
          requestId: state.pathParameters[AppRoutes.findItRequestIdParam] ?? '',
        ),
      ),
      GoRoute(
        path:
            '${AppRoutes.findIt}/request/:${AppRoutes.findItRequestIdParam}/offer',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => CreateOfferScreen(
          requestId: state.pathParameters[AppRoutes.findItRequestIdParam] ?? '',
        ),
      ),
      GoRoute(
        path:
            '${AppRoutes.findIt}/request/:${AppRoutes.findItRequestIdParam}/compare',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => CompareOffersScreen(
          requestId: state.pathParameters[AppRoutes.findItRequestIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: '${AppRoutes.findIt}/request/:${AppRoutes.findItRequestIdParam}',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => BuyerRequestDetailScreen(
          requestId: state.pathParameters[AppRoutes.findItRequestIdParam] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) {
          final query = state.uri.queryParameters;
          if (!phoneAuthEnabled || query['method'] == 'email' ||
              (query['email']?.isNotEmpty ?? false)) {
            return null;
          }
          return state.uri.replace(path: AppRoutes.phoneAuth).toString();
        },
        builder: (context, state) => SignInScreen(
          initialEmail: state.uri.queryParameters['email'] ?? '',
          returnPath: AppRoutes.authReturnPath(state.uri),
        ),
      ),
      if (phoneAuthEnabled)
        GoRoute(
          path: AppRoutes.phoneAuth,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => PhoneAuthScreen(
            returnPath: AppRoutes.authReturnPath(state.uri),
            mode: state.uri.queryParameters['mode'],
          ),
        ),
      GoRoute(
        path: AppRoutes.register,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) {
          final query = state.uri.queryParameters;
          return phoneAuthEnabled && query['method'] != 'email' &&
                  !(query['email']?.isNotEmpty ?? false)
              ? '${AppRoutes.phoneAuth}?mode=register'
              : null;
        },
        builder: (context, state) => RegisterScreen(
          initialEmail: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.companySetup,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CompanySetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) =>
            phoneAuthEnabled && state.uri.queryParameters['method'] != 'email'
            ? '${AppRoutes.phoneAuth}?mode=recover'
            : null,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            VerifyEmailScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.authCallback,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AuthCallbackScreen(),
      ),
      GoRoute(
        path: AppRoutes.emailVerified,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const EmailVerifiedScreen(),
      ),
    ],
  );
}

BusinessRegistrationScreen _registration(BuildContext context, CarBusinessKind kind) {
  final auth = AppScope.of(context).authController;
  return BusinessRegistrationScreen(
    kind: kind,
    signedIn: auth.isSignedIn,
    userNumber: auth.profile?.userNumber?.toString(),
  );
}
