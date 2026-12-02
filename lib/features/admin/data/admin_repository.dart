import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../account/domain/account_failure.dart';
import '../../categories/domain/category_image_rules.dart';
import '../domain/announcement_audience.dart';
import '../domain/user_number_query.dart';

/// One home advertising banner an administrator can save.
class BannerDraft {
  const BannerDraft({
    this.id,
    required this.title,
    this.imageBytes,
    this.imageMime,
    this.linkUrl,
    required this.sortOrder,
    required this.startsAt,
    required this.endsAt,
    required this.active,
  });

  final String? id;
  final String title;
  final Uint8List? imageBytes;
  final String? imageMime;
  final String? linkUrl;
  final int sortOrder;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool active;
}

/// One full-screen campaign an administrator can save.
class FullscreenAdDraft {
  const FullscreenAdDraft({
    this.id,
    required this.title,
    this.imageBytes,
    this.imageMime,
    this.destinationUrl,
    required this.startsAt,
    required this.endsAt,
    required this.priority,
    required this.frequency,
    required this.active,
  });

  final String? id;
  final String title;
  final Uint8List? imageBytes;
  final String? imageMime;
  final String? destinationUrl;
  final DateTime startsAt;
  final DateTime endsAt;
  final int priority;
  final String frequency;
  final bool active;
}

/// A campaign plus the impressions and clicks recorded for it.
class FullscreenAdRecord {
  const FullscreenAdRecord({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.destinationUrl,
    required this.startsAt,
    required this.endsAt,
    required this.priority,
    required this.frequency,
    required this.active,
    required this.impressions,
    required this.clicks,
  });

  final String id;
  final String title;
  final String imageUrl;
  final String? destinationUrl;
  final DateTime startsAt;
  final DateTime endsAt;
  final int priority;
  final String frequency;
  final bool active;
  final int impressions;
  final int clicks;
}

/// One category an administrator can give a remote photograph.
class CategoryImageRecord {
  const CategoryImageRecord({
    required this.id,
    required this.slug,
    required this.nameEn,
    required this.nameAr,
    this.parentId,
    this.parentName = '',
    this.imagePath,
    this.imageUrl,
    this.active = true,
  });

  final String id;
  final String slug;
  final String nameEn;
  final String nameAr;
  final String? parentId;
  final String parentName;
  final String? imagePath;
  final String? imageUrl;
  final bool active;
}

/// One admin-desk row. Counts and actions stay on the server.
class AdminRecord {
  const AdminRecord({
    required this.id,
    required this.title,
    this.detail = '',
    this.status = '',
    this.pinned = false,
    this.verified = false,
    this.kind = '',
  });

  final String id;
  final String title;
  final String detail;
  final String status;
  final bool pinned;
  final bool verified;
  final String kind;

  AdminRecord copyWith({String? status, bool? pinned}) {
    return AdminRecord(
      id: id,
      title: title,
      detail: detail,
      status: status ?? this.status,
      pinned: pinned ?? this.pinned,
      verified: verified,
      kind: kind,
    );
  }
}

/// One account in the administrator directory.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    this.username = '',
    this.userNumber,
    this.accountType = 'personal',
    this.status = 'active',
    this.verified = false,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String username;
  final int? userNumber;
  final String accountType;
  final String status;
  final bool verified;
  final String? avatarUrl;
}

/// One account opened from an exact user-number search.
class AdminUserAccount {
  const AdminUserAccount({
    required this.id,
    required this.name,
    required this.userNumber,
    required this.accountType,
    required this.status,
    required this.verified,
    required this.listingCount,
    this.avatarUrl,
    this.createdAt,
  });

  final String id;
  final String name;
  final int userNumber;
  final String accountType;
  final String status;
  final bool verified;
  final int listingCount;
  final String? avatarUrl;
  final DateTime? createdAt;

  AdminUserAccount copyWith({bool? verified}) {
    return AdminUserAccount(
      id: id,
      name: name,
      userNumber: userNumber,
      accountType: accountType,
      status: status,
      verified: verified ?? this.verified,
      listingCount: listingCount,
      avatarUrl: avatarUrl,
      createdAt: createdAt,
    );
  }
}

/// One advertisement belonging to the account an administrator opened.
class AdminUserListing {
  const AdminUserListing({
    required this.id,
    required this.title,
    required this.status,
    this.listingNumber,
    this.priceKwd,
    this.publishedAt,
    this.imageUrl,
  });

  final String id;
  final int? listingNumber;
  final String title;
  final num? priceKwd;
  final DateTime? publishedAt;
  final String status;
  final String? imageUrl;
}

/// A page of one account's advertisements.
class AdminUserListingPage {
  const AdminUserListingPage({required this.listings, required this.total});

  final List<AdminUserListing> listings;
  final int total;
}

/// Result of an administrator confirming account verification.
class AdminVerificationResult {
  const AdminVerificationResult({
    required this.verified,
    required this.alreadyVerified,
  });

  final bool verified;
  final bool alreadyVerified;
}

/// A page of users plus the unfiltered account total.
class AdminUserDirectory {
  const AdminUserDirectory({required this.users, this.total, this.matched});

  /// Every registered account. Independent of the page and the search.
  final int? total;

  /// Accounts matching the current search and filters.
  final int? matched;
  final List<AdminUser> users;
}

/// One labeled server aggregate, such as listings in a country.
class AdminBreakdown {
  const AdminBreakdown({
    required this.labelEn,
    required this.labelAr,
    required this.count,
  });

  final String labelEn;
  final String labelAr;
  final int count;

  String label(String languageCode) =>
      languageCode == 'ar' && labelAr.isNotEmpty ? labelAr : labelEn;
}

/// Server statistics. A null field means the metric is unavailable.
class AdminStatistics {
  const AdminStatistics({
    this.usersTotal,
    this.usersToday,
    this.usersWeek,
    this.usersMonth,
    this.usersPeriod,
    this.usersPersonal,
    this.usersCompany,
    this.usersVerified,
    this.usersUnverified,
    this.usersSuspended,
    this.verificationTotal,
    this.verificationPending,
    this.verificationApproved,
    this.verificationRejected,
    this.verificationExpired,
    this.verifiedIndividuals,
    this.verifiedCompanies,
    this.listingsTotal,
    this.listingsActive,
    this.listingsSold,
    this.listingsExpired,
    this.listingsRemoved,
    this.listingsPeriod,
    this.listingsPinned,
    this.countries = const [],
    this.categories = const [],
    this.countriesAvailable = false,
    this.categoriesAvailable = false,
    this.reportsOpen,
    this.reportsReview,
    this.reportsResolved,
    this.reportsDismissed,
    this.pendingAppeals,
    this.conversations,
    this.supportInquiries,
    this.bannersTotal,
    this.bannersActive,
    this.bannersExpired,
    this.bannersScheduled,
    this.storiesAvailable = false,
    this.storiesTotal,
    this.storiesActive,
    this.storiesExpired,
  });

  final int? usersTotal;
  final int? usersToday;
  final int? usersWeek;
  final int? usersMonth;
  final int? usersPeriod;
  final int? usersPersonal;
  final int? usersCompany;
  final int? usersVerified;
  final int? usersUnverified;
  final int? usersSuspended;
  final int? verificationTotal;
  final int? verificationPending;
  final int? verificationApproved;
  final int? verificationRejected;
  final int? verificationExpired;
  final int? verifiedIndividuals;
  final int? verifiedCompanies;
  final int? listingsTotal;
  final int? listingsActive;
  final int? listingsSold;
  final int? listingsExpired;
  final int? listingsRemoved;
  final int? listingsPeriod;
  final int? listingsPinned;
  final List<AdminBreakdown> countries;
  final List<AdminBreakdown> categories;
  final bool countriesAvailable;
  final bool categoriesAvailable;
  final int? reportsOpen;
  final int? reportsReview;
  final int? reportsResolved;
  final int? reportsDismissed;
  final int? pendingAppeals;
  final int? conversations;
  final int? supportInquiries;
  final int? bannersTotal;
  final int? bannersActive;
  final int? bannersExpired;
  final int? bannersScheduled;
  final bool storiesAvailable;
  final int? storiesTotal;
  final int? storiesActive;
  final int? storiesExpired;

  factory AdminStatistics.fromJson(Map<String, Object?> json) {
    final users = _object(json['users']);
    final verification = _object(json['verification']);
    final listings = _object(json['listings']);
    final moderation = _object(json['moderation']);
    final advertising = _object(json['advertising']);
    final stories = json['stories'];
    final storyMap = _object(stories);
    return AdminStatistics(
      usersTotal: _nullableInt(users['total']),
      usersToday: _nullableInt(users['today']),
      usersWeek: _nullableInt(users['week']),
      usersMonth: _nullableInt(users['month']),
      usersPeriod: _nullableInt(users['period']),
      usersPersonal: _nullableInt(users['personal']),
      usersCompany: _nullableInt(users['company']),
      usersVerified: _nullableInt(users['verified']),
      usersUnverified: _nullableInt(users['unverified']),
      usersSuspended: _nullableInt(users['suspended']),
      verificationTotal: _nullableInt(verification['total']),
      verificationPending: _nullableInt(verification['pending']),
      verificationApproved: _nullableInt(verification['approved']),
      verificationRejected: _nullableInt(verification['rejected']),
      verificationExpired: _nullableInt(verification['expired']),
      verifiedIndividuals: _nullableInt(verification['verified_individuals']),
      verifiedCompanies: _nullableInt(verification['verified_companies']),
      listingsTotal: _nullableInt(listings['total']),
      listingsActive: _nullableInt(listings['active']),
      listingsSold: _nullableInt(listings['sold']),
      listingsExpired: _nullableInt(listings['expired']),
      listingsRemoved: _nullableInt(listings['removed']),
      listingsPeriod: _nullableInt(listings['period']),
      listingsPinned: _nullableInt(listings['pinned']),
      countries: _breakdown(listings['by_country']),
      categories: _breakdown(listings['by_category']),
      countriesAvailable: listings.containsKey('by_country'),
      categoriesAvailable: listings.containsKey('by_category'),
      reportsOpen: _nullableInt(moderation['reports_open']),
      reportsReview: _nullableInt(moderation['reports_in_review']),
      reportsResolved: _nullableInt(moderation['reports_resolved']),
      reportsDismissed: _nullableInt(moderation['reports_dismissed']),
      pendingAppeals: _nullableInt(moderation['pending_appeals']),
      conversations: _nullableInt(moderation['conversations']),
      supportInquiries: _nullableInt(moderation['support_inquiries']),
      bannersTotal: _nullableInt(advertising['total']),
      bannersActive: _nullableInt(advertising['active']),
      bannersExpired: _nullableInt(advertising['expired']),
      bannersScheduled: _nullableInt(advertising['scheduled']),
      storiesAvailable: stories != null,
      storiesTotal: _nullableInt(storyMap['total']),
      storiesActive: _nullableInt(storyMap['active']),
      storiesExpired: _nullableInt(storyMap['expired']),
    );
  }
}

Map<String, Object?> _object(Object? value) {
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return const {};
}

int? _nullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

List<AdminBreakdown> _breakdown(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is Map)
        AdminBreakdown(
          labelEn: item['label_en']?.toString() ?? '',
          labelAr: item['label_ar']?.toString() ?? '',
          count: _nullableInt(item['count']) ?? 0,
        ),
  ];
}

/// Calendar bounds for Asia/Kuwait, which stays at UTC+3.
abstract final class KuwaitClock {
  static const offset = Duration(hours: 3);

  static DateTime get now => DateTime.now().toUtc().add(offset);

  static DateTime startOf(DateTime kuwait) {
    return DateTime.utc(kuwait.year, kuwait.month, kuwait.day).subtract(offset);
  }

  static DateTime get today => startOf(now);

  static DateTime get week {
    final day = now;
    return startOf(day.subtract(Duration(days: day.weekday - 1)));
  }

  static DateTime get month =>
      DateTime.utc(now.year, now.month, 1).subtract(offset);

  static DateTime dayAfter(DateTime start) =>
      start.add(const Duration(days: 1));
}

String _reportText(Object? value) {
  if (value == null) return '';
  return value.toString().trim();
}

/// Admin queue row: reason, the reported listing or user, and the moderation case.
AdminRecord adminRecordFromReport(Map<String, dynamic> row) {
  final targetType = _reportText(row['target_type']);
  final target = targetType == 'user'
      ? _reportText(row['reported_user_id'])
      : _reportText(row['listing_id']);
  final caseId = _reportText(row['case_id']);
  return AdminRecord(
    id: _reportText(row['id']),
    title: _reportText(row['reason']),
    detail: [
      targetType,
      target,
      if (caseId.isNotEmpty) 'case:$caseId',
    ].where((part) => part.isNotEmpty).join(' · '),
    status: _reportText(row['status']),
  );
}

/// Server-checked administration. The client never decides who is an admin.
abstract interface class AdminRepository {
  Future<bool> currentUserIsAdmin();

  /// Saved profile phone. Null when the caller is not an administrator,
  /// the profile has no number, or the request fails. The number is never logged.
  Future<String?> profilePhone(String userId);

  /// `true` or `false` when the server answered. `null` when the role could
  /// not be read, so the profile does not fall back to an ordinary account.
  Future<bool?> adminRole();

  Future<Map<String, Object?>> dashboardStats();

  Future<AdminUserDirectory> searchUserDirectory({
    required String query,
    String? accountType,
    bool? verified,
    String? status,
    required int limit,
    required int offset,
  });

  Future<Map<String, int>> pendingCounts();

  Future<AdminStatistics> statistics({
    required DateTime from,
    required DateTime to,
  });

  Future<List<AdminRecord>> searchUsers(String query);

  Future<void> setUserStatus({
    required String userId,
    required String status,
    required String reason,
    DateTime? suspendedUntil,
  });

  Future<List<AdminRecord>> searchListings(String query);

  Future<void> moderateListing({
    required String listingId,
    required String action,
    String? reason,
  });

  Future<List<AdminRecord>> fetchCategories();

  Future<void> setCategoryActive({required String id, required bool active});

  Future<List<CategoryImageRecord>> fetchCategoryImages();

  Future<void> saveCategoryImage({
    required String categoryId,
    required Uint8List bytes,
    required String mime,
  });

  Future<void> restoreCategoryImage({required String categoryId});

  Future<void> addSubcategory({
    required String parentId,
    required String slug,
    required String nameEn,
    required String nameAr,
  });

  Future<List<AdminRecord>> fetchCompanies();

  Future<void> reviewCompany({
    required String companyId,
    required String decision,
    String? reason,
  });

  Future<void> setCompanyVerified({
    required String companyId,
    required bool verified,
  });

  /// Sets `profiles.is_verified` through the administrator RPC.
  Future<void> setProfileVerified({
    required String userId,
    required bool verified,
  });

  /// Exact user-number lookup. Null means no account has that number.
  Future<AdminUserAccount?> lookupUserByNumber(String query);

  /// Advertisements owned by the account that matches [userId] and [userNumber].
  Future<AdminUserListingPage> userListings({
    required String userId,
    required int userNumber,
    required int limit,
    required int offset,
  });

  /// Verifies the account only when the id and user number are the same row.
  Future<AdminVerificationResult> verifyAccountByNumber({
    required String userId,
    required int userNumber,
  });

  /// Pins or unpins a listing. The database rejects anyone who is not an administrator.
  Future<void> setListingPin({required String listingId, required bool pinned});

  Future<List<AdminRecord>> fetchCompanyDocuments();

  Future<void> reviewCompanyDocument({
    required String documentId,
    required bool approve,
  });

  Future<List<AdminRecord>> fetchCompanyLicenses();

  Future<void> reviewCompanyLicense({
    required String licenseId,
    required bool approve,
  });

  Future<List<AdminRecord>> fetchCompanyStaff(String companyId);

  Future<List<AdminRecord>> fetchJobApplications();

  Future<void> setJobApplicationStatus({
    required String applicationId,
    required String status,
  });

  Future<List<AdminRecord>> fetchReports({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  });

  Future<void> updateReport({required String reportId, required String status});

  Future<List<AdminRecord>> fetchAppeals({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  });

  Future<void> reviewAppeal({
    required String appealId,
    required bool accept,
    required String response,
  });

  Future<List<AdminRecord>> fetchCases({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  });

  Future<void> setCaseStatus({required String caseId, required String status});

  Future<List<AdminRecord>> fetchFraudFlags();

  Future<void> reviewFraudFlag({required String flagId, required bool confirm});

  Future<List<AdminRecord>> fetchBanners();

  Future<void> setBannerActive({
    required String bannerId,
    required bool active,
  });

  Future<BannerDraft?> fetchBanner(String id);

  Future<void> saveBanner(BannerDraft draft);

  Future<void> deleteBanner(String id);

  Future<List<FullscreenAdRecord>> fetchFullscreenAds();

  Future<void> saveFullscreenAd(FullscreenAdDraft draft);

  Future<void> deleteFullscreenAd(String id);

  Future<int> publishAnnouncement({
    required String titleEn,
    required String titleAr,
    String? bodyEn,
    String? bodyAr,
    String? language,
    String? accountType,
    String? countryId,
    String? userId,
    String? companyId,
  });

  Future<List<AdminRecord>> fetchAnnouncements();

  Future<List<AdminRecord>> fetchSettings();

  Future<void> setSetting({required String key, required int value});

  Future<List<AdminRecord>> fetchServices();

  Future<void> setService({
    required String key,
    required bool enabled,
    required num price,
    required String currency,
  });

  Future<List<AdminRecord>> fetchAuditLog();
}

/// Used when Supabase is not configured. The dashboard stays hidden.
class UnavailableAdminRepository implements AdminRepository {
  const UnavailableAdminRepository({this.admin = false});

  final bool admin;

  @override
  Future<bool> currentUserIsAdmin() async => admin;

  @override
  Future<String?> profilePhone(String userId) async => null;

  @override
  Future<bool?> adminRole() async => admin;

  @override
  Future<Map<String, Object?>> dashboardStats() => _refuse();

  @override
  Future<AdminUserDirectory> searchUserDirectory({
    required String query,
    String? accountType,
    bool? verified,
    String? status,
    required int limit,
    required int offset,
  }) => _refuse();

  @override
  Future<Map<String, int>> pendingCounts() async => const {};

  @override
  Future<AdminStatistics> statistics({
    required DateTime from,
    required DateTime to,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> searchUsers(String query) => _refuse();

  @override
  Future<void> setUserStatus({
    required String userId,
    required String status,
    required String reason,
    DateTime? suspendedUntil,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> searchListings(String query) => _refuse();

  @override
  Future<void> moderateListing({
    required String listingId,
    required String action,
    String? reason,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchCategories() => _refuse();

  @override
  Future<void> setCategoryActive({required String id, required bool active}) =>
      _refuse();

  @override
  Future<List<CategoryImageRecord>> fetchCategoryImages() => _refuse();

  @override
  Future<void> saveCategoryImage({
    required String categoryId,
    required Uint8List bytes,
    required String mime,
  }) => _refuse();

  @override
  Future<void> restoreCategoryImage({required String categoryId}) => _refuse();

  @override
  Future<void> addSubcategory({
    required String parentId,
    required String slug,
    required String nameEn,
    required String nameAr,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchCompanies() => _refuse();

  @override
  Future<void> reviewCompany({
    required String companyId,
    required String decision,
    String? reason,
  }) => _refuse();

  @override
  Future<void> setCompanyVerified({
    required String companyId,
    required bool verified,
  }) => _refuse();

  @override
  Future<void> setProfileVerified({
    required String userId,
    required bool verified,
  }) => _refuse();

  @override
  Future<AdminUserAccount?> lookupUserByNumber(String query) => _refuse();

  @override
  Future<AdminUserListingPage> userListings({
    required String userId,
    required int userNumber,
    required int limit,
    required int offset,
  }) => _refuse();

  @override
  Future<AdminVerificationResult> verifyAccountByNumber({
    required String userId,
    required int userNumber,
  }) => _refuse();

  @override
  Future<void> setListingPin({
    required String listingId,
    required bool pinned,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchCompanyDocuments() => _refuse();

  @override
  Future<void> reviewCompanyDocument({
    required String documentId,
    required bool approve,
  }) => _refuse();

  @override
  Future<void> reviewCompanyLicense({
    required String licenseId,
    required bool approve,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchCompanyLicenses() => _refuse();

  @override
  Future<List<AdminRecord>> fetchCompanyStaff(String companyId) => _refuse();

  @override
  Future<List<AdminRecord>> fetchJobApplications() => _refuse();

  @override
  Future<void> setJobApplicationStatus({
    required String applicationId,
    required String status,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchReports({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) => _refuse();

  @override
  Future<void> updateReport({
    required String reportId,
    required String status,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchAppeals({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) => _refuse();

  @override
  Future<void> reviewAppeal({
    required String appealId,
    required bool accept,
    required String response,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchCases({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) => _refuse();

  @override
  Future<void> setCaseStatus({
    required String caseId,
    required String status,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchFraudFlags() => _refuse();

  @override
  Future<void> reviewFraudFlag({
    required String flagId,
    required bool confirm,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchBanners() => _refuse();

  @override
  Future<void> setBannerActive({
    required String bannerId,
    required bool active,
  }) => _refuse();

  @override
  Future<BannerDraft?> fetchBanner(String id) => _refuse();

  @override
  Future<void> saveBanner(BannerDraft draft) => _refuse();

  @override
  Future<void> deleteBanner(String id) => _refuse();

  @override
  Future<List<FullscreenAdRecord>> fetchFullscreenAds() => _refuse();

  @override
  Future<void> saveFullscreenAd(FullscreenAdDraft draft) => _refuse();

  @override
  Future<void> deleteFullscreenAd(String id) => _refuse();

  @override
  Future<int> publishAnnouncement({
    required String titleEn,
    required String titleAr,
    String? bodyEn,
    String? bodyAr,
    String? language,
    String? accountType,
    String? countryId,
    String? userId,
    String? companyId,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchAnnouncements() => _refuse();

  @override
  Future<List<AdminRecord>> fetchSettings() => _refuse();

  @override
  Future<void> setSetting({required String key, required int value}) =>
      _refuse();

  @override
  Future<List<AdminRecord>> fetchServices() => _refuse();

  @override
  Future<void> setService({
    required String key,
    required bool enabled,
    required num price,
    required String currency,
  }) => _refuse();

  @override
  Future<List<AdminRecord>> fetchAuditLog() => _refuse();

  Future<T> _refuse<T>() async {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }
}

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> currentUserIsAdmin() async => await adminRole() == true;

  @override
  Future<String?> profilePhone(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return null;
    try {
      final value = await _client.rpc(
        'admin_profile_phone',
        params: {'p_user_id': id},
      );
      if (value is! String) return null;
      final phone = value.trim();
      if (!RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch(phone)) return null;
      return phone;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool?> adminRole() async {
    if (_client.auth.currentUser == null) return false;
    try {
      final value = await _client.rpc('current_user_is_admin');
      return value == true;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, Object?>> dashboardStats() {
    return _guard(() async {
      final value = await _client.rpc('admin_dashboard_stats');
      if (value is Map) {
        return value.map((key, item) => MapEntry(key.toString(), item));
      }
      return const {};
    });
  }

  @override
  Future<AdminUserDirectory> searchUserDirectory({
    required String query,
    String? accountType,
    bool? verified,
    String? status,
    required int limit,
    required int offset,
  }) async {
    try {
      final value = await _client.rpc(
        'admin_search_users',
        params: {
          'p_query': query.trim(),
          'p_account_type': accountType,
          'p_verified': verified,
          'p_status': status,
          'p_limit': limit,
          'p_offset': offset,
        },
      );
      if (value is Map) return _directory(value);
    } on PostgrestException catch (error) {
      if (!_missingFunction(error)) throw AccountFailure.from(error);
    } catch (error) {
      throw AccountFailure.from(error);
    }
    return _directoryFallback(
      query: query,
      accountType: accountType,
      verified: verified,
      status: status,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<Map<String, int>> pendingCounts() async {
    try {
      final value = await _client.rpc('admin_pending_counts');
      if (value is Map) return _countMap(value);
    } on PostgrestException catch (error) {
      if (!_missingFunction(error)) throw AccountFailure.from(error);
    } catch (error) {
      throw AccountFailure.from(error);
    }
    return _legacyPending();
  }

  @override
  Future<AdminStatistics> statistics({
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final value = await _client.rpc(
        'admin_statistics',
        params: {
          'p_from': from.toUtc().toIso8601String(),
          'p_to': to.toUtc().toIso8601String(),
        },
      );
      if (value is Map) {
        final json = value.map((key, item) => MapEntry(key.toString(), item));
        return AdminStatistics.fromJson(await _withFullListingInventory(json));
      }
    } on PostgrestException catch (error) {
      if (!_missingFunction(error)) throw AccountFailure.from(error);
    } catch (error) {
      throw AccountFailure.from(error);
    }
    return _legacyStatistics(from: from, to: to);
  }

  /// Total and active counts cover every listing row. Ownership, import
  /// origin, and the permanent expiry date do not remove a row from either
  /// number. Other statistics stay on the server payload.
  Future<Map<String, Object?>> _withFullListingInventory(
    Map<String, Object?> json,
  ) async {
    final listings = Map<String, Object?>.from(_object(json['listings']));
    final total = await _safeCount(() => _client.from('listings').count());
    final active = await _safeCount(
      () => _client.from('listings').count().eq('status', 'active'),
    );
    if (total != null) listings['total'] = total;
    if (active != null) listings['active'] = active;
    return {...json, 'listings': listings};
  }

  AdminUserDirectory _directory(Map<dynamic, dynamic> value) {
    final users = value['users'];
    return AdminUserDirectory(
      total: _nullableInt(value['total']),
      matched: _nullableInt(value['matched']),
      users: [
        for (final row in users is List ? users : const [])
          if (row is Map) _user(row),
      ],
    );
  }

  AdminUser _user(Map<dynamic, dynamic> row) {
    final path = row['avatar_path']?.toString() ?? '';
    return AdminUser(
      id: _text(row['id']),
      name: _text(row['display_name']),
      username: _text(row['username']),
      userNumber: _nullableInt(row['user_number']),
      accountType: _text(row['account_type']).isEmpty
          ? 'personal'
          : _text(row['account_type']),
      status: _text(row['status']).isEmpty ? 'active' : _text(row['status']),
      verified: row['is_verified'] == true,
      avatarUrl: path.isEmpty
          ? null
          : _client.storage.from('avatars').getPublicUrl(path),
    );
  }

  Future<AdminUserDirectory> _directoryFallback({
    required String query,
    required String? accountType,
    required bool? verified,
    required String? status,
    required int limit,
    required int offset,
  }) async {
    try {
      final total = await _client.from('profiles').count();
      var request = _client
          .from('profiles')
          .select(
            'id, display_name, username, status, account_type, is_verified, avatar_path',
          );
      if (accountType != null) {
        request = request.eq('account_type', accountType);
      }
      if (verified != null) {
        request = request.eq('is_verified', verified);
      }
      if (status != null) {
        request = request.eq('status', status);
      }
      final like = _like(query);
      if (like != null) {
        request = request.or('display_name.ilike.$like,username.ilike.$like');
      }
      final raw = await request
          .order('display_name')
          .range(offset, offset + limit - 1);
      return AdminUserDirectory(
        total: total,
        users: [for (final row in _rows(raw)) _user(row)],
      );
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  Future<Map<String, int>> _legacyPending() async {
    final counts = <String, int>{};
    void put(String key, int? value) {
      if (value != null) counts[key] = value;
    }

    try {
      final stats = await dashboardStats();
      final companies = _object(stats['companies']);
      final moderation = _object(stats['moderation']);
      put('companies', _nullableInt(companies['pending']));
      put('documents', _nullableInt(companies['documents_pending']));
      put('licenses', _nullableInt(companies['licenses_pending']));
      put('reports', _nullableInt(moderation['open_reports']));
      put('appeals', _nullableInt(moderation['pending_appeals']));
      final cases = _nullableInt(moderation['open_cases']);
      final fraud = _nullableInt(moderation['open_fraud_flags']);
      if (cases != null || fraud != null) {
        counts['cases'] = (cases ?? 0) + (fraud ?? 0);
      }
    } catch (_) {}
    put(
      'verification-requests',
      await _safeCount(
        () => _client
            .from('verification_requests')
            .count()
            .eq('status', 'pending'),
      ),
    );
    put(
      'advertising',
      await _safeCount(
        () => _client
            .from('support_tickets')
            .count()
            .eq('category', 'advertising')
            .inFilter('status', ['open', 'in_progress']),
      ),
    );
    return counts;
  }

  Future<AdminStatistics> _legacyStatistics({
    required DateTime from,
    required DateTime to,
  }) async {
    final fromIso = from.toUtc().toIso8601String();
    final toIso = to.toUtc().toIso8601String();
    final today = KuwaitClock.today.toUtc().toIso8601String();
    final tomorrow = KuwaitClock.dayAfter(
      KuwaitClock.today,
    ).toUtc().toIso8601String();
    final week = KuwaitClock.week.toUtc().toIso8601String();
    final month = KuwaitClock.month.toUtc().toIso8601String();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    Future<int?> profiles(String? column, Object? value) {
      return _safeCount(() {
        var query = _client.from('profiles').count();
        if (column != null && value != null) query = query.eq(column, value);
        return query;
      });
    }

    Future<int?> created(String start, String end) {
      return _safeCount(
        () => _client
            .from('profiles')
            .count()
            .gte('created_at', start)
            .lt('created_at', end),
      );
    }

    return AdminStatistics(
      usersTotal: await profiles(null, null),
      usersToday: await created(today, tomorrow),
      usersWeek: await created(week, nowIso),
      usersMonth: await created(month, nowIso),
      usersPeriod: await created(fromIso, toIso),
      usersPersonal: await profiles('account_type', 'personal'),
      usersCompany: await profiles('account_type', 'company'),
      usersVerified: await profiles('is_verified', true),
      usersUnverified: await profiles('is_verified', false),
      usersSuspended: await profiles('status', 'suspended'),
      verificationTotal: await _safeCount(
        () => _client.from('verification_requests').count(),
      ),
      verificationPending: await _safeCount(
        () => _client
            .from('verification_requests')
            .count()
            .eq('status', 'pending'),
      ),
      verificationApproved: await _safeCount(
        () => _client
            .from('verification_requests')
            .count()
            .eq('status', 'approved'),
      ),
      verificationRejected: await _safeCount(
        () => _client
            .from('verification_requests')
            .count()
            .eq('status', 'rejected'),
      ),
      verifiedIndividuals: await _safeCount(
        () => _client
            .from('profiles')
            .count()
            .eq('is_verified', true)
            .eq('account_type', 'personal'),
      ),
      verifiedCompanies: await _safeCount(
        () => _client
            .from('companies')
            .count()
            .eq('is_verified', true)
            .eq('status', 'approved'),
      ),
      listingsTotal: await _safeCount(() => _client.from('listings').count()),
      listingsActive: await _safeCount(
        () => _client.from('listings').count().eq('status', 'active'),
      ),
      listingsSold: await _genuineListingCount(
        () => _client
            .from('listings')
            .count()
            .eq('listing_origin', 'member')
            .eq('status', 'sold'),
        () => _client.from('listings').count().eq('status', 'sold'),
      ),
      listingsExpired: await _genuineListingCount(
        () => _client
            .from('listings')
            .count()
            .eq('listing_origin', 'member')
            .eq('status', 'expired'),
        () => _client.from('listings').count().eq('status', 'expired'),
      ),
      listingsRemoved: await _genuineListingCount(
        () => _client
            .from('listings')
            .count()
            .eq('listing_origin', 'member')
            .eq('status', 'removed'),
        () => _client.from('listings').count().eq('status', 'removed'),
      ),
      listingsPeriod: await _genuineListingCount(
        () => _client
            .from('listings')
            .count()
            .eq('listing_origin', 'member')
            .gte('created_at', fromIso)
            .lt('created_at', toIso),
        () => _client
            .from('listings')
            .count()
            .gte('created_at', fromIso)
            .lt('created_at', toIso),
      ),
      listingsPinned: await _genuineListingCount(
        () => _client
            .from('listings')
            .count()
            .eq('listing_origin', 'member')
            .not('pinned_at', 'is', null),
        () => _client.from('listings').count().not('pinned_at', 'is', null),
      ),
      reportsOpen: await _safeCount(
        () => _client.from('reports').count().eq('status', 'open'),
      ),
      reportsReview: await _safeCount(
        () => _client.from('reports').count().eq('status', 'in_review'),
      ),
      reportsResolved: await _safeCount(
        () => _client.from('reports').count().eq('status', 'resolved'),
      ),
      reportsDismissed: await _safeCount(
        () => _client.from('reports').count().eq('status', 'dismissed'),
      ),
      pendingAppeals: await _safeCount(
        () => _client.from('appeals').count().eq('status', 'pending'),
      ),
      conversations: await _safeCount(
        () => _client.from('conversations').count(),
      ),
      supportInquiries: await _safeCount(
        () => _client
            .from('support_tickets')
            .count()
            .neq('category', 'advertising'),
      ),
      bannersTotal: await _safeCount(() => _client.from('banners').count()),
      bannersActive: await _safeCount(
        () => _client
            .from('banners')
            .count()
            .eq('is_active', true)
            .lte('starts_at', nowIso)
            .gt('ends_at', nowIso),
      ),
      bannersExpired: await _safeCount(
        () => _client.from('banners').count().lte('ends_at', nowIso),
      ),
      bannersScheduled: await _safeCount(
        () => _client.from('banners').count().gt('starts_at', nowIso),
      ),
    );
  }

  Future<int?> _genuineListingCount(
    Future<int> Function() filtered,
    Future<int> Function() plain,
  ) async {
    final counted = await _safeCount(filtered);
    if (counted != null) return counted;
    return _safeCount(plain);
  }

  Future<int?> _safeCount(Future<int> Function() query) async {
    try {
      return await query();
    } catch (_) {
      return null;
    }
  }

  Map<String, int> _countMap(Map<dynamic, dynamic> value) {
    final counts = <String, int>{};
    for (final entry in value.entries) {
      final count = _nullableInt(entry.value);
      if (count != null) counts[entry.key.toString()] = count;
    }
    return counts;
  }

  bool _missingFunction(PostgrestException error) {
    return error.code == 'PGRST202' ||
        error.message.contains('Could not find the function');
  }

  @override
  Future<List<AdminRecord>> searchUsers(String query) {
    return _guard(() async {
      var request = _client
          .from('profiles')
          .select(
            'id, display_name, username, status, account_type, is_verified',
          );
      final like = _like(query);
      if (like != null) {
        request = request.or('display_name.ilike.$like,username.ilike.$like');
      }
      final raw = await request.order('display_name').limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['display_name']),
            detail: [
              _text(row['username']),
              _text(row['account_type']),
            ].where((part) => part.isNotEmpty).join(' · '),
            status: _text(row['status']),
            verified: row['is_verified'] == true,
          ),
      ];
    });
  }

  @override
  Future<void> setUserStatus({
    required String userId,
    required String status,
    required String reason,
    DateTime? suspendedUntil,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_user_status',
        params: {
          'p_user_id': userId,
          'p_status': status,
          'p_reason': reason,
          'p_suspended_until': suspendedUntil?.toUtc().toIso8601String(),
        },
      );
    });
  }

  @override
  Future<List<AdminRecord>> searchListings(String query) {
    return _guard(() async {
      var request = _client
          .from('listings')
          .select(
            'id, title, status, pinned_at, profiles!listings_owner_id_fkey(display_name)',
          );
      final like = _like(query);
      if (like != null) request = request.ilike('title', like);
      final raw = await request
          .order('pinned_at', ascending: false, nullsFirst: false)
          .order('created_at', ascending: false)
          .limit(200);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['title']),
            detail: _ownerName(row['profiles']),
            status: _text(row['status']),
            pinned: row['pinned_at'] != null,
          ),
      ];
    });
  }

  @override
  Future<void> moderateListing({
    required String listingId,
    required String action,
    String? reason,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_moderate_listing',
        params: {
          'p_listing_id': listingId,
          'p_action': action,
          'p_reason': reason,
        },
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchCategories() {
    return _guard(() async {
      final raw = await _client
          .from('categories')
          .select('id, slug, name_en, name_ar, parent_id, is_active')
          .order('sort_order')
          .limit(120);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['name_en']),
            detail: _text(row['name_ar']),
            status: row['is_active'] == false ? 'hidden' : _text(row['slug']),
          ),
      ];
    });
  }

  @override
  Future<void> setCategoryActive({required String id, required bool active}) {
    return _guard(() async {
      await _client
          .from('categories')
          .update({'is_active': active})
          .eq('id', id);
    });
  }

  @override
  Future<List<CategoryImageRecord>> fetchCategoryImages() {
    return _guard(() async {
      final raw = await _client
          .from('categories')
          .select(
            'id, slug, name_en, name_ar, parent_id, image_path, sort_order, is_active',
          )
          .order('sort_order')
          .limit(500);
      final rows = _rows(raw);
      final names = <String, String>{
        for (final row in rows) _text(row['id']): _text(row['name_en']),
      };
      return [
        for (final row in rows)
          CategoryImageRecord(
            id: _text(row['id']),
            slug: _text(row['slug']),
            nameEn: _text(row['name_en']),
            nameAr: _text(row['name_ar']),
            parentId: row['parent_id'] == null ? null : _text(row['parent_id']),
            parentName: names[_text(row['parent_id'])] ?? '',
            imagePath: row['image_path'] == null
                ? null
                : _text(row['image_path']),
            imageUrl: row['image_path'] == null
                ? null
                : _client.storage
                      .from('category-images')
                      .getPublicUrl(_text(row['image_path'])),
            active: row['is_active'] != false,
          ),
      ];
    });
  }

  @override
  Future<void> saveCategoryImage({
    required String categoryId,
    required Uint8List bytes,
    required String mime,
  }) {
    return _guard(() async {
      final type = mime.trim().toLowerCase();
      if (categoryImageIssue(bytes: bytes.length, mime: type) != null) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final previous = await _categoryImagePath(categoryId);
      final path =
          '$categoryId/${randomCategoryObjectId()}.${categoryImageExtension(type)}';
      if (!categoryImagePathAllowed(categoryId, path)) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      await _client.storage
          .from('category-images')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: type, upsert: false),
          );
      try {
        await _client.rpc(
          'admin_set_category_image',
          params: {'p_category_id': categoryId, 'p_image_path': path},
        );
      } catch (error) {
        await _removeCategoryImage(path);
        rethrow;
      }
      if (previous != null && previous != path) {
        await _removeCategoryImage(previous);
      }
    });
  }

  @override
  Future<void> restoreCategoryImage({required String categoryId}) {
    return _guard(() async {
      final previous = await _categoryImagePath(categoryId);
      await _client.rpc(
        'admin_set_category_image',
        params: {'p_category_id': categoryId, 'p_image_path': null},
      );
      await _removeCategoryImage(previous);
    });
  }

  Future<String?> _categoryImagePath(String categoryId) async {
    final row = await _client
        .from('categories')
        .select('image_path')
        .eq('id', categoryId)
        .maybeSingle();
    final path = row?['image_path'];
    if (path is! String || path.isEmpty) return null;
    return path;
  }

  Future<void> _removeCategoryImage(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      await _client.storage.from('category-images').remove([path]);
    } catch (_) {
      // A path still stored on another category is refused by storage policy.
    }
  }

  @override
  Future<void> addSubcategory({
    required String parentId,
    required String slug,
    required String nameEn,
    required String nameAr,
  }) {
    return _guard(() async {
      await _client.from('categories').insert({
        'parent_id': parentId,
        'slug': slug,
        'name_en': nameEn,
        'name_ar': nameAr,
        'is_active': true,
      });
    });
  }

  @override
  Future<List<AdminRecord>> fetchCompanies() {
    return _guard(() async {
      final raw = await _client
          .from('companies')
          .select('id, slug, name_en, status, is_verified')
          .order('created_at', ascending: false)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['name_en']).isEmpty
                ? _text(row['slug'])
                : _text(row['name_en']),
            detail: '',
            status: _text(row['status']),
            verified: row['is_verified'] == true,
          ),
      ];
    });
  }

  @override
  Future<void> reviewCompany({
    required String companyId,
    required String decision,
    String? reason,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_review_company',
        params: {
          'p_company_id': companyId,
          'p_decision': decision,
          'p_reason': reason,
        },
      );
    });
  }

  @override
  Future<void> setCompanyVerified({
    required String companyId,
    required bool verified,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_company_verification',
        params: {'p_company_id': companyId, 'p_verified': verified},
      );
    });
  }

  @override
  Future<void> setProfileVerified({
    required String userId,
    required bool verified,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_profile_verification',
        params: {'p_user_id': userId, 'p_verified': verified},
      );
    });
  }

  @override
  Future<AdminUserAccount?> lookupUserByNumber(String query) {
    return _guard(() async {
      final number = exactUserNumber(query);
      if (number == null) return null;
      final value = await _client.rpc(
        'admin_lookup_user_by_number',
        params: {'p_query': '$number'},
      );
      if (value is! Map) return null;
      return _account(value);
    });
  }

  @override
  Future<AdminUserListingPage> userListings({
    required String userId,
    required int userNumber,
    required int limit,
    required int offset,
  }) {
    return _guard(() async {
      final value = await _client.rpc(
        'admin_user_listings',
        params: {
          'p_user_id': userId,
          'p_query': '$userNumber',
          'p_limit': limit,
          'p_offset': offset,
        },
      );
      if (value is! Map) {
        return const AdminUserListingPage(listings: [], total: 0);
      }
      final rows = value['listings'];
      return AdminUserListingPage(
        total: _nullableInt(value['total']) ?? 0,
        listings: [
          for (final row in rows is List ? rows : const [])
            if (row is Map) _userListing(row),
        ],
      );
    });
  }

  @override
  Future<AdminVerificationResult> verifyAccountByNumber({
    required String userId,
    required int userNumber,
  }) {
    return _guard(() async {
      final value = await _client.rpc(
        'admin_verify_account_by_number',
        params: {'p_user_id': userId, 'p_query': '$userNumber'},
      );
      if (value is! Map) {
        throw const AccountFailure(AccountFailureKind.unknown);
      }
      return AdminVerificationResult(
        verified: value['is_verified'] == true,
        alreadyVerified: value['already_verified'] == true,
      );
    });
  }

  AdminUserAccount _account(Map<dynamic, dynamic> row) {
    final path = row['avatar_path']?.toString() ?? '';
    return AdminUserAccount(
      id: _text(row['id']),
      name: _text(row['display_name']),
      userNumber: _nullableInt(row['user_number']) ?? 0,
      accountType: _text(row['account_type']).isEmpty
          ? 'personal'
          : _text(row['account_type']),
      status: _text(row['status']).isEmpty ? 'active' : _text(row['status']),
      verified: row['is_verified'] == true,
      listingCount: _nullableInt(row['listing_count']) ?? 0,
      avatarUrl: path.isEmpty
          ? null
          : _client.storage.from('avatars').getPublicUrl(path),
      createdAt: DateTime.tryParse('${row['created_at']}')?.toLocal(),
    );
  }

  AdminUserListing _userListing(Map<dynamic, dynamic> row) {
    final path = row['image_path']?.toString() ?? '';
    final price = row['price_kwd'];
    return AdminUserListing(
      id: _text(row['id']),
      listingNumber: _nullableInt(row['listing_number']),
      title: _text(row['title']),
      priceKwd: price is num ? price : num.tryParse('$price'),
      publishedAt: DateTime.tryParse(
        '${row['published_at'] ?? row['created_at']}',
      )?.toLocal(),
      status: _text(row['status']),
      imageUrl: path.isEmpty
          ? null
          : _client.storage.from('listing-images').getPublicUrl(path),
    );
  }

  @override
  Future<void> setListingPin({
    required String listingId,
    required bool pinned,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_listing_pin',
        params: {'p_listing_id': listingId, 'p_pinned': pinned},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchCompanyDocuments() {
    return _guard(() async {
      final raw = await _client
          .from('company_documents')
          .select('id, company_id, document_type, status, file_name')
          .order('created_at', ascending: false)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['file_name']).isEmpty
                ? _text(row['document_type'])
                : _text(row['file_name']),
            detail: _text(row['document_type']),
            status: _text(row['status']),
          ),
      ];
    });
  }

  @override
  Future<void> reviewCompanyDocument({
    required String documentId,
    required bool approve,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_review_company_document',
        params: {'p_document_id': documentId, 'p_approve': approve},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchCompanyLicenses() {
    return _guard(() async {
      final raw = await _client
          .from('company_licenses')
          .select('id, company_id, license_number, status')
          .order('created_at', ascending: false)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['license_number']),
            status: _text(row['status']),
          ),
      ];
    });
  }

  @override
  Future<void> reviewCompanyLicense({
    required String licenseId,
    required bool approve,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_review_company_license',
        params: {'p_license_id': licenseId, 'p_approve': approve},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchCompanyStaff(String companyId) {
    return _guard(() async {
      final raw = await _client
          .from('company_members')
          .select('id, user_id, role, status')
          .eq('company_id', companyId)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['user_id']),
            detail: _text(row['role']),
            status: _text(row['status']),
          ),
      ];
    });
  }

  @override
  Future<List<AdminRecord>> fetchJobApplications() {
    return _guard(() async {
      final raw = await _client
          .from('job_applications')
          .select('id, listing_id, applicant_id, status')
          .order('created_at', ascending: false)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['applicant_id']),
            detail: _text(row['listing_id']),
            status: _text(row['status']),
          ),
      ];
    });
  }

  @override
  Future<void> setJobApplicationStatus({
    required String applicationId,
    required String status,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_job_application_status',
        params: {'p_application_id': applicationId, 'p_status': status},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchReports({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) {
    return _guard(() async {
      var request = _client
          .from('reports')
          .select('id, target_type, reason, status, created_at');
      if (status.isNotEmpty) request = request.eq('status', status);
      final like = _like(query);
      if (like != null) request = request.ilike('reason', like);
      final raw = await request
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return [for (final row in _rows(raw)) adminRecordFromReport(row)];
    });
  }

  @override
  Future<void> updateReport({
    required String reportId,
    required String status,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_update_report',
        params: {'p_report_id': reportId, 'p_status': status},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchAppeals({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) {
    return _guard(() async {
      var request = _client
          .from('appeals')
          .select(
            'id, status, message, created_at, sanction_id, listing_id, company_id, review_id',
          );
      if (status.isNotEmpty) request = request.eq('status', status);
      final like = _like(query);
      if (like != null) request = request.ilike('message', like);
      final raw = await request
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['message']),
            detail: [
              if (_text(row['sanction_id']).isNotEmpty) 'sanction',
              if (_text(row['listing_id']).isNotEmpty) 'listing',
              if (_text(row['company_id']).isNotEmpty) 'company',
              if (_text(row['review_id']).isNotEmpty) 'review',
              _text(row['created_at']),
            ].where((part) => part.isNotEmpty).join(' · '),
            status: _text(row['status']),
          ),
      ];
    });
  }

  @override
  Future<void> reviewAppeal({
    required String appealId,
    required bool accept,
    required String response,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_review_appeal',
        params: {
          'p_appeal_id': appealId,
          'p_accept': accept,
          'p_response': response,
        },
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchCases({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) {
    return _guard(() async {
      var request = _client
          .from('moderation_cases')
          .select('id, target_type, status, report_count, created_at');
      if (status.isNotEmpty) request = request.eq('status', status);
      final like = _like(query);
      if (like != null) request = request.ilike('target_type', like);
      final raw = await request
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['target_type']),
            detail: [
              '${row['report_count'] ?? 0}',
              _text(row['created_at']),
            ].join(' · '),
            status: _text(row['status']),
            kind: 'case',
          ),
      ];
    });
  }

  @override
  Future<void> setCaseStatus({required String caseId, required String status}) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_case_status',
        params: {'p_case_id': caseId, 'p_status': status},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchFraudFlags() {
    return _guard(() async {
      final raw = await _client
          .from('listing_fraud_flags')
          .select('id, listing_id, reason_code, status')
          .eq('status', 'open')
          .order('created_at', ascending: false)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['reason_code']),
            detail: _text(row['listing_id']),
            status: _text(row['status']),
            kind: 'fraud',
          ),
      ];
    });
  }

  @override
  Future<void> reviewFraudFlag({
    required String flagId,
    required bool confirm,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_review_fraud_flag',
        params: {'p_flag_id': flagId, 'p_confirm': confirm},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchBanners() {
    return _guard(() async {
      final raw = await _client
          .from('banners')
          .select('id, title, placement, is_active')
          .order('sort_order')
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['title']),
            detail: _text(row['placement']),
            status: row['is_active'] == true ? 'active' : 'hidden',
          ),
      ];
    });
  }

  @override
  Future<void> setBannerActive({
    required String bannerId,
    required bool active,
  }) {
    return _guard(() async {
      await _client
          .from('banners')
          .update({'is_active': active})
          .eq('id', bannerId);
    });
  }

  @override
  Future<BannerDraft?> fetchBanner(String id) {
    return _guard(() async {
      final row = await _client
          .from('banners')
          .select(
            'id, title, link_type, link_value, sort_order, starts_at, ends_at, is_active',
          )
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      final sort = row['sort_order'];
      return BannerDraft(
        id: _text(row['id']),
        title: _text(row['title']),
        linkUrl:
            row['link_type']?.toString() == 'url' ||
                row['link_type']?.toString() == 'listing'
            ? _text(row['link_value'])
            : null,
        sortOrder: sort is int ? sort : int.tryParse('$sort') ?? 0,
        startsAt:
            DateTime.tryParse('${row['starts_at']}')?.toLocal() ??
            DateTime.now(),
        endsAt:
            DateTime.tryParse('${row['ends_at']}')?.toLocal() ??
            DateTime.now().add(const Duration(days: 30)),
        active: row['is_active'] == true,
      );
    });
  }

  @override
  Future<void> saveBanner(BannerDraft draft) {
    return _guard(() async {
      final title = draft.title.trim();
      if (title.isEmpty || title.length > 120) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final link = draft.linkUrl?.trim() ?? '';
      final listingId = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      );
      final String linkType;
      final String? linkValue;
      if (link.isEmpty) {
        linkType = 'none';
        linkValue = null;
      } else if (link.startsWith('https://') || link.startsWith('http://')) {
        linkType = 'url';
        linkValue = link;
      } else if (listingId.hasMatch(link)) {
        linkType = 'listing';
        linkValue = link;
      } else {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      if (!draft.endsAt.isAfter(draft.startsAt)) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final bytes = draft.imageBytes;
      String? path;
      if (bytes != null && bytes.isNotEmpty) {
        final mime = draft.imageMime == 'image/png'
            ? 'image/png'
            : draft.imageMime == 'image/webp'
            ? 'image/webp'
            : 'image/jpeg';
        final extension = mime == 'image/png'
            ? 'png'
            : mime == 'image/webp'
            ? 'webp'
            : 'jpg';
        path = 'home/${DateTime.now().microsecondsSinceEpoch}.$extension';
        await _client.storage
            .from('banner-images')
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: mime),
            );
      } else if (draft.id == null) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final label = title.length > 200 ? title.substring(0, 200) : title;
      final values = <String, Object?>{
        'title': title,
        'alt_text_en': label,
        'alt_text_ar': label,
        'link_type': linkType,
        'link_value': linkValue,
        'placement': 'home_inline',
        'starts_at': draft.startsAt.toUtc().toIso8601String(),
        'ends_at': draft.endsAt.toUtc().toIso8601String(),
        'sort_order': draft.sortOrder,
        'is_active': draft.active,
      };
      if (path != null) {
        values['image_path_en'] = path;
        values['image_path_ar'] = path;
      }
      if (draft.id == null) {
        await _client.from('banners').insert(values);
      } else {
        await _client.from('banners').update(values).eq('id', draft.id!);
      }
    });
  }

  @override
  Future<void> deleteBanner(String id) {
    return _guard(() async {
      await _client.from('banners').delete().eq('id', id);
    });
  }

  @override
  Future<List<FullscreenAdRecord>> fetchFullscreenAds() {
    return _guard(() async {
      final raw = await _client
          .from('fullscreen_ads')
          .select(
            'id, title, image_path, destination_url, starts_at, ends_at, priority, frequency, is_active',
          )
          .order('priority', ascending: false)
          .limit(80);
      final stats = await _client
          .from('fullscreen_ad_daily_stats')
          .select('ad_id, impressions, clicks')
          .limit(2000);
      final impressions = <String, int>{};
      final clicks = <String, int>{};
      for (final row in _rows(stats)) {
        final id = _text(row['ad_id']);
        impressions[id] = (impressions[id] ?? 0) + _count(row['impressions']);
        clicks[id] = (clicks[id] ?? 0) + _count(row['clicks']);
      }
      return [
        for (final row in _rows(raw))
          FullscreenAdRecord(
            id: _text(row['id']),
            title: _text(row['title']),
            imageUrl: _client.storage
                .from('fullscreen-ads')
                .getPublicUrl(_text(row['image_path'])),
            destinationUrl: _text(row['destination_url']).isEmpty
                ? null
                : _text(row['destination_url']),
            startsAt:
                DateTime.tryParse('${row['starts_at']}')?.toLocal() ??
                DateTime.now(),
            endsAt:
                DateTime.tryParse('${row['ends_at']}')?.toLocal() ??
                DateTime.now(),
            priority: _count(row['priority']),
            frequency: row['frequency']?.toString() == 'daily'
                ? 'daily'
                : 'session',
            active: row['is_active'] == true,
            impressions: impressions[_text(row['id'])] ?? 0,
            clicks: clicks[_text(row['id'])] ?? 0,
          ),
      ];
    });
  }

  @override
  Future<void> saveFullscreenAd(FullscreenAdDraft draft) {
    return _guard(() async {
      final title = draft.title.trim();
      if (title.isEmpty || title.length > 120) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final destination = draft.destinationUrl?.trim() ?? '';
      if (destination.isNotEmpty && !destination.startsWith('https://')) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      if (!draft.endsAt.isAfter(draft.startsAt)) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      if (draft.priority < 0 || draft.priority > 1000) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final frequency = draft.frequency == 'daily' ? 'daily' : 'session';
      final bytes = draft.imageBytes;
      String? path;
      if (bytes != null && bytes.isNotEmpty) {
        final mime = draft.imageMime == 'image/png'
            ? 'image/png'
            : draft.imageMime == 'image/webp'
            ? 'image/webp'
            : 'image/jpeg';
        final extension = mime == 'image/png'
            ? 'png'
            : mime == 'image/webp'
            ? 'webp'
            : 'jpg';
        path = '${DateTime.now().microsecondsSinceEpoch}.$extension';
        await _client.storage
            .from('fullscreen-ads')
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: mime),
            );
      } else if (draft.id == null) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final values = <String, Object?>{
        'title': title,
        'destination_url': destination.isEmpty ? null : destination,
        'starts_at': draft.startsAt.toUtc().toIso8601String(),
        'ends_at': draft.endsAt.toUtc().toIso8601String(),
        'priority': draft.priority,
        'frequency': frequency,
        'is_active': draft.active,
      };
      if (path != null) values['image_path'] = path;
      if (draft.id == null) {
        await _client.from('fullscreen_ads').insert(values);
      } else {
        await _client.from('fullscreen_ads').update(values).eq('id', draft.id!);
      }
    });
  }

  @override
  Future<void> deleteFullscreenAd(String id) {
    return _guard(() async {
      final row = await _client
          .from('fullscreen_ads')
          .select('image_path')
          .eq('id', id)
          .maybeSingle();
      await _client.from('fullscreen_ads').delete().eq('id', id);
      final path = row?['image_path']?.toString() ?? '';
      if (path.isNotEmpty && !path.contains('..')) {
        try {
          await _client.storage.from('fullscreen-ads').remove([path]);
        } catch (_) {}
      }
    });
  }

  @override
  Future<int> publishAnnouncement({
    required String titleEn,
    required String titleAr,
    String? bodyEn,
    String? bodyAr,
    String? language,
    String? accountType,
    String? countryId,
    String? userId,
    String? companyId,
  }) {
    return _guard(() async {
      final value = await _client.rpc(
        'admin_publish_announcement',
        params: announcementRpcParams(
          titleEn: titleEn,
          titleAr: titleAr,
          bodyEn: bodyEn,
          bodyAr: bodyAr,
          language: language,
          accountType: accountType,
          countryId: countryId,
          userId: userId,
          companyId: companyId,
        ),
      );
      if (value is int) return value;
      if (value is num) return value.toInt();
      return 0;
    });
  }

  @override
  Future<List<AdminRecord>> fetchAnnouncements() {
    return _guard(() async {
      try {
        final raw = await _client.rpc(
          'admin_list_announcements',
          params: {'p_limit': 20},
        );
        return [
          for (final row in _rows(raw))
            if (row['id'] != null) _announcement(row),
        ];
      } on PostgrestException {
        final raw = await _client
            .from('notification_campaigns')
            .select('id, title_en, status, recipient_count, created_at')
            .order('created_at', ascending: false)
            .limit(20);
        return [for (final row in _rows(raw)) _announcement(row)];
      }
    });
  }

  @override
  Future<List<AdminRecord>> fetchSettings() {
    return _guard(() async {
      final raw = await _client
          .from('app_settings')
          .select('key, value')
          .order('key');
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['key']),
            title: _text(row['key']),
            detail: '${row['value'] ?? ''}',
          ),
      ];
    });
  }

  @override
  Future<List<AdminRecord>> fetchServices() {
    return _guard(() async {
      final raw = await _client
          .from('monetization_services')
          .select('key, enabled, price, currency')
          .order('key');
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['key']),
            title: _text(row['key']),
            detail: '${row['price'] ?? 0} ${_text(row['currency'])}',
            status: row['enabled'] == true ? 'enabled' : 'disabled',
          ),
      ];
    });
  }

  @override
  Future<void> setService({
    required String key,
    required bool enabled,
    required num price,
    required String currency,
  }) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_monetization_service',
        params: {
          'p_key': key,
          'p_enabled': enabled,
          'p_price': price,
          'p_currency': currency,
        },
      );
    });
  }

  @override
  Future<void> setSetting({required String key, required int value}) {
    return _guard(() async {
      await _client.rpc(
        'admin_set_app_setting',
        params: {'p_key': key, 'p_value': value},
      );
    });
  }

  @override
  Future<List<AdminRecord>> fetchAuditLog() {
    return _guard(() async {
      final raw = await _client
          .from('admin_audit_logs')
          .select('id, action, entity_type, created_at')
          .order('created_at', ascending: false)
          .limit(40);
      return [
        for (final row in _rows(raw))
          AdminRecord(
            id: _text(row['id']),
            title: _text(row['action']),
            detail: _text(row['entity_type']),
            status: _text(row['created_at']),
          ),
      ];
    });
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  String? _like(String query) {
    final cleaned = query.trim().replaceAll(RegExp(r'[%_,]'), '');
    if (cleaned.isEmpty) return null;
    return '%$cleaned%';
  }

  List<Map<String, dynamic>> _rows(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final row in raw)
        if (row is Map) row.map((key, value) => MapEntry('$key', value)),
    ];
  }

  String _text(Object? value) => value?.toString() ?? '';

  int _count(Object? value) {
    if (value is int) return value;
    return int.tryParse('$value') ?? 0;
  }

  String _ownerName(Object? value) {
    if (value is Map) return _text(value['display_name']);
    if (value is List && value.isNotEmpty && value.first is Map) {
      return _text((value.first as Map)['display_name']);
    }
    return '';
  }

  AdminRecord _announcement(Map<String, dynamic> row) {
    final item = announcementRecord(row);
    return AdminRecord(
      id: item.id,
      title: item.title,
      detail: item.detail,
      status: item.status,
    );
  }
}
