abstract final class AppRoutes {
  static const String home = '/home';
  static const String onboarding = '/onboarding';
  static const String categories = '/categories';
  static const String addAd = '/add-ad';
  static const String chats = '/chats';
  static const String profile = '/profile';
  static const String search = '/search';
  static const String mapSearch = '/map';
  static const String nearby = '/nearby';
  static const String compare = '/compare';
  static const String videos = '/videos';
  static const String listing = '/listing';
  static const String seller = '/seller';
  static const String company = '/company';
  static const String conversation = '/conversation';

  static const String menu = '/menu';
  static const String about = '/menu/about';
  static const String developer = '/menu/developer';
  static const String favorites = '/menu/favorites';
  static const String recentlyViewed = '/menu/recent';
  static const String myAds = '/menu/my-ads';
  static const String editAd = '/menu/edit-ad';
  static const String follows = '/menu/follows';
  static const String notifications = '/menu/notifications';
  static const String notificationSettings = '/menu/notification-settings';
  static const String webQr = '/menu/web-qr';
  static const String support = '/menu/support';
  static const String liveSupport = '/menu/live-support';
  static const String administration = '/menu/administration';
  static const String addDealership = '/menu/add-dealership';
  static const String addAgency = '/menu/add-agency';
  static const String addRentalOffice = '/menu/add-rental-office';
  static const String carouselAdvertising = '/menu/carousel-advertising';
  static const String accountVerification = '/menu/account-verification';
  static const String verificationRequest = '/menu/verification-request';
  static const String terms = '/menu/terms';
  static const String privacy = '/menu/privacy';
  static const String menuSettings = '/menu/settings';
  static const String admin = '/menu/admin';
  static const String editProfile = '/menu/edit-profile';
  static const String savedSearches = '/menu/saved-searches';
  static const String blockedUsers = '/menu/blocked-users';
  static const String officialStory = '/story';
  static const String storyComposer = '/story-compose';

  static const String findIt = '/find-it';
  static const String findItCreate = '$findIt/new';
  static const String findItRequestIdParam = 'requestId';

  static String findItRequestPath(String id) => '$findIt/request/$id';

  static String findItEditPath(String id) => '$findIt/request/$id/edit';

  static String findItOfferPath(String id) => '$findIt/request/$id/offer';

  static String findItComparePath(String id) => '$findIt/request/$id/compare';

  /// Sign-in that returns only to a path [authReturnPath] accepts.
  static String signInReturn(String path) =>
      Uri(path: signIn, queryParameters: {'next': path}).toString();

  /// Listing detail, or the carousel advertising screen and its thread.
  static String? authReturnPath(Uri uri) {
    final listing = listingReturnPath(uri);
    if (listing != null) return listing;
    final next = uri.queryParameters['next'];
    if (next == null || next.isEmpty) return null;
    final parsed = Uri.tryParse(next);
    if (parsed == null ||
        parsed.hasScheme ||
        parsed.hasAuthority ||
        parsed.hasQuery ||
        parsed.hasFragment) {
      return null;
    }
    if (parsed.path == carouselAdvertising) return parsed.path;
    if (parsed.path == liveSupport) return parsed.path;
    if (parsed.path == administration) return parsed.path;
    if (parsed.path == addDealership ||
        parsed.path == addAgency ||
        parsed.path == addRentalOffice) {
      return parsed.path;
    }
    if (parsed.path == accountVerification ||
        parsed.path == verificationRequest) {
      return parsed.path;
    }
    final findItPath = _findItAuthPath(parsed.path);
    if (findItPath != null) return findItPath;
    const prefix = '$carouselAdvertising/';
    if (!parsed.path.startsWith(prefix)) return null;
    final id = parsed.path.substring(prefix.length);
    if (id.isEmpty || id.contains('/') || id.contains('..')) return null;
    return parsed.path;
  }

  static String? listingReturnPath(Uri uri) {
    final next = uri.queryParameters['next'];
    if (next == null || next.isEmpty) return null;
    final parsed = Uri.tryParse(next);
    if (parsed == null || parsed.hasScheme || parsed.hasAuthority) return null;
    const prefix = '/listing/';
    if (!parsed.path.startsWith(prefix)) return null;
    final id = parsed.path.substring(prefix.length);
    if (id.isEmpty || id.contains('/') || id.contains('..')) return null;
    return parsed.path;
  }

  static const String signIn = '/auth/sign-in';
  static const String phoneAuth = '/auth/phone';
  static const String register = '/auth/register';
  static const String companySetup = '/auth/company';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyEmail = '/auth/verify-email';
  static const String resetPassword = '/auth/reset-password';
  static const String authCallback = '/auth/callback';
  static const String emailVerified = '/auth/email-verified';

  static const String categorySlugParam = 'slug';
  static const String listingIdParam = 'id';
  static const String ticketIdParam = 'ticketId';

  static String category(String slug) => '$categories/$slug';

  /// Listing feed for a main category, optionally narrowed by a child,
  /// a car condition, or a manufacturer-origin flag.
  static String categoryFeed(
    String slug, {
    String? subcategory,
    String? condition,
    String? origin,
    String? query,
  }) {
    final text = query?.trim() ?? '';
    final parameters = <String, String>{
      if (subcategory != null && subcategory.isNotEmpty)
        'subcategory': subcategory,
      if (condition != null && condition.isNotEmpty) 'condition': condition,
      if (origin != null && origin.isNotEmpty) 'origin': origin,
      if (text.isNotEmpty) 'q': text,
    };
    return Uri(
      path: '${category(slug)}/feed',
      queryParameters: parameters.isEmpty ? null : parameters,
    ).toString();
  }

  static String vehicleFeed({
    String? subcategory,
    String? condition,
    String? origin,
  }) {
    return categoryFeed(
      'vehicles',
      subcategory: subcategory,
      condition: condition,
      origin: origin,
    );
  }

  static String listingPath(String id) => '$listing/$id';

  static String sellerPath(String id) => '$seller/$id';

  static String companyPath(String id) => '$company/$id';

  static String conversationPath(String id) => '$conversation/$id';

  /// Opens a listing thread. The conversation screen starts the RPC itself.
  static String listingConversationPath(String listingId) =>
      '$conversation/listing/$listingId';

  static String officialStoryPath(String id) => '$officialStory/$id';

  /// Route stored on a notification, when the app can open it.
  static String? noticePath({String? entityType, String? entityId}) {
    if (entityId == null || entityId.isEmpty) return null;
    return switch (entityType) {
      'listing' => listingPath(entityId),
      'support_ticket' => supportThreadPath(entityId),
      'advertising_inquiry' => carouselAdvertisingThreadPath(entityId),
      'conversation' => conversationPath(entityId),
      'profile' => sellerPath(entityId),
      'official_story' => officialStoryPath(entityId),
      'buyer_request' => findItRequestPath(entityId),
      'car_business' => '$carBusinessManage?id=$entityId',
      _ => null,
    };
  }

  /// Sign-in may return to Find It For Me, including a request and its forms.
  static String? _findItAuthPath(String path) {
    if (path == findIt || path == findItCreate) return path;
    const prefix = '$findIt/request/';
    if (!path.startsWith(prefix)) return null;
    final parts = path.substring(prefix.length).split('/');
    if (parts.isEmpty || parts.length > 2) return null;
    final id = parts.first;
    if (id.isEmpty ||
        id.contains('..') ||
        !RegExp(r'^[A-Za-z0-9-]+$').hasMatch(id)) {
      return null;
    }
    if (parts.length == 1) return path;
    if (parts[1] == 'edit' || parts[1] == 'offer' || parts[1] == 'compare') {
      return path;
    }
    return null;
  }

  static String editAdPath(String id) => '$editAd/$id';

  static String supportThreadPath(String id) => '$support/$id';

  static String carouselAdvertisingThreadPath(String id) =>
      '$carouselAdvertising/$id';

  static String adminSection(String section) => '$admin/$section';

  static String adminUser(int number) => '$admin/user/$number';

  static const String carBusinessManage = '/menu/car-business';

  static const String businessCar = '/menu/car-business/car';

  static String businessCarPath({
    required String businessId,
    String? listingId,
  }) {
    final listing = listingId == null || listingId.isEmpty
        ? ''
        : '&listing=$listingId';
    return '$businessCar?business=$businessId$listing';
  }

  static String carBusinesses(String kind) => '/cars/$kind';

  static String carBusiness(String kind, String slug) => '/cars/$kind/$slug';

  static const String storeDashboard = '/menu/store';
  static const String storeBranding = '/menu/store/branding';
  static const String storeOfferEditor = '/menu/store/offers/new';

  static String storeProductEditor([String? id]) =>
      id == null ? '/menu/store/products/new' : '/menu/store/products/$id';

  static String storePath(String slug) => '/stores/$slug';

  static String storeProductPath(String slug, String id) =>
      '/stores/$slug/products/$id';

  static String signInFor(String email) =>
      Uri(path: signIn, queryParameters: {'email': email}).toString();

  static String verifyEmailFor(String email) =>
      Uri(path: verifyEmail, queryParameters: {'email': email}).toString();

  static String registerFor(String email) =>
      Uri(path: register, queryParameters: {'email': email}).toString();
}
