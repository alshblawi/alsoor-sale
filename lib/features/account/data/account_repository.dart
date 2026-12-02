import '../domain/account_failure.dart';
import '../domain/account_models.dart';

/// Account data the signed-in user can read and write under existing RLS.
abstract interface class AccountRepository {
  Future<List<OwnedListing>> fetchMyListings();

  /// Count of listings owned by the signed-in user. Includes every status.
  Future<int> countMyListings();

  /// Permanent thumbs-up likes stored on listings that belong to this profile.
  ///
  /// A person profile uses `owner_id`. A company profile uses `company_id`.
  /// Existing row-level security decides which of those listings are visible.
  /// Deleted listings are already gone with their counts. Each listing's
  /// stored thumbs-up total is added once.
  Future<int> receivedLikeCount({
    required String profileId,
    bool company = false,
  });

  /// Stored thumbs-up and thumbs-down counts, plus the caller's reaction.
  Future<ListingReactionSummary> fetchListingReaction(String listingId);

  /// Inserts one permanent like. A second call does not remove it.
  Future<ListingReactionSummary> setListingReaction({
    required String listingId,
    required ListingReaction? reaction,
  });

  Future<List<SavedSearch>> fetchSavedSearches();

  Future<void> deleteSavedSearch(String id);

  Future<List<FavoriteItem>> fetchFavorites();

  /// Whether the signed-in user has saved this listing. Guests are false.
  Future<bool> listingIsFavorite(String listingId);

  /// Saves or removes the signed-in user's favorite for one listing.
  Future<void> setFavorite({required String listingId, required bool saved});

  /// Drops the short-lived favorites cache after a listing is deleted.
  void invalidateFavorites();

  Future<List<FollowEntry>> fetchFollowers();

  Future<List<FollowEntry>> fetchFollowing();

  Future<PublicProfile> fetchUserProfile(String id);

  Future<PublicProfile> fetchCompanyProfile(String id);

  /// Inserts or deletes the signed-in user's follow. A duplicate insert is
  /// treated as already following.
  Future<void> setFollowing({
    String? userId,
    String? companyId,
    required bool following,
  });

  /// Emits when a follow row for the signed-in user changes.
  Stream<void> watchFollowGraph();

  /// Emits when this seller's public row or a visible follow changes.
  Stream<void> watchPublicSeller({required String id, required bool company});

  /// Emits when a support ticket, message, or notification changes.
  Stream<void> watchSupportDesk();

  /// Reads `private.admin_users` through the server. Never grants admin.
  Future<bool> currentUserIsAdmin();

  /// Updates a ticket's status or issue type. The database rejects callers
  /// who are not admin.
  Future<void> updateSupportTicket({
    required String ticketId,
    String? status,
    String? category,
  });

  /// Emits when a notification or a support message for [ticketId] changes.
  Stream<void> watchNotifications();

  Stream<void> watchSupportThread(String ticketId);

  Future<Map<String, ({bool inApp, bool push})>> fetchNotificationPreferences();

  Future<void> setNotificationTypesEnabled(Set<String> types, bool enabled);

  Future<void> markNotificationsForEntity({
    required String entityType,
    required String entityId,
  });

  Future<List<InboxNotice>> fetchNotifications();

  Future<void> markNotificationRead(String id);

  Future<void> markAllNotificationsRead();

  /// Removes one notification owned by the signed-in user.
  Future<void> deleteNotification(String id);

  /// Removes every notification owned by the signed-in user.
  Future<void> deleteAllNotifications();

  /// True when any known notification type still delivers in-app or push.
  Future<bool> notificationsEnabled();

  /// Writes every known notification type. Does not touch email preferences.
  Future<void> setAllNotificationsEnabled(bool enabled);

  Future<List<SupportTicketSummary>> fetchSupportTickets({
    String query = '',
    String? status,
    String? category,
    String? department,
  });

  Future<SupportThread> fetchSupportThread(String ticketId);

  /// Opens a support ticket and stores the first message.
  ///
  /// [category] is `technical`, `advertising`, or `account`. Account
  /// verification uses the existing `account` ticket category. Any other
  /// value is stored as technical. [clientKey] makes a repeat of the same
  /// send return the ticket already saved. The id is returned only after
  /// the server accepts the write.
  Future<String> openSupportTicket({
    required String subject,
    required String body,
    String category = 'technical',
    String? clientKey,
    String? department,
  });

  /// Stores a reply. The same [clientKey] returns the saved message.
  Future<void> sendSupportMessage({
    required String ticketId,
    required String body,
    String? clientKey,
  });

  /// Opens a closed ticket again for the requester or an administrator.
  Future<void> reopenSupportTicket(String ticketId);

  /// Moderation decisions this user can appeal, with any existing appeal status.
  Future<List<AppealTarget>> myAppealTargets();

  /// Files an appeal for one of [myAppealTargets]. The server rejects duplicates.
  Future<void> submitAppeal({
    required String kind,
    required String targetId,
    required String message,
  });

  /// Reports against [listingId] that this user is allowed to appeal.
  Future<List<ListingReportAppeal>> listingReportsForAppeal(String listingId);

  /// Appeals one report on an advertisement this user owns.
  Future<void> submitListingAppeal({
    required String listingId,
    required String reportId,
    required String reason,
    required String message,
  });
}

/// Used when the app has no Supabase credentials. Every call fails.
class UnavailableAccountRepository implements AccountRepository {
  const UnavailableAccountRepository();

  @override
  Future<List<OwnedListing>> fetchMyListings() => _refuse();

  @override
  Future<int> countMyListings() => _refuse();

  @override
  Future<int> receivedLikeCount({
    required String profileId,
    bool company = false,
  }) => _refuse();

  @override
  Future<ListingReactionSummary> fetchListingReaction(String listingId) =>
      _refuse();

  @override
  Future<ListingReactionSummary> setListingReaction({
    required String listingId,
    required ListingReaction? reaction,
  }) => _refuse();

  @override
  Future<List<SavedSearch>> fetchSavedSearches() => _refuse();

  @override
  Future<void> deleteSavedSearch(String id) => _refuse();

  @override
  Future<List<FavoriteItem>> fetchFavorites() => _refuse();

  @override
  Future<bool> listingIsFavorite(String listingId) async => false;

  @override
  Future<void> setFavorite({required String listingId, required bool saved}) =>
      _refuse();

  @override
  void invalidateFavorites() {}

  @override
  Future<List<FollowEntry>> fetchFollowers() => _refuse();

  @override
  Future<List<FollowEntry>> fetchFollowing() => _refuse();

  @override
  Future<PublicProfile> fetchUserProfile(String id) => _refuse();

  @override
  Future<PublicProfile> fetchCompanyProfile(String id) => _refuse();

  @override
  Future<void> setFollowing({
    String? userId,
    String? companyId,
    required bool following,
  }) => _refuse();

  @override
  Stream<void> watchFollowGraph() => const Stream.empty();

  @override
  Stream<void> watchPublicSeller({required String id, required bool company}) =>
      const Stream.empty();

  @override
  Stream<void> watchSupportDesk() => const Stream.empty();

  @override
  Future<bool> currentUserIsAdmin() => _refuse();

  @override
  Future<void> updateSupportTicket({
    required String ticketId,
    String? status,
    String? category,
  }) => _refuse();

  @override
  Stream<void> watchNotifications() => const Stream.empty();

  @override
  Stream<void> watchSupportThread(String ticketId) => const Stream.empty();

  @override
  Future<Map<String, ({bool inApp, bool push})>>
  fetchNotificationPreferences() => _refuse();

  @override
  Future<void> setNotificationTypesEnabled(Set<String> types, bool enabled) =>
      _refuse();

  @override
  Future<void> markNotificationsForEntity({
    required String entityType,
    required String entityId,
  }) => _refuse();

  @override
  Future<List<InboxNotice>> fetchNotifications() => _refuse();

  @override
  Future<void> markNotificationRead(String id) => _refuse();

  @override
  Future<void> markAllNotificationsRead() => _refuse();

  @override
  Future<void> deleteNotification(String id) => _refuse();

  @override
  Future<void> deleteAllNotifications() => _refuse();

  @override
  Future<bool> notificationsEnabled() => _refuse();

  @override
  Future<void> setAllNotificationsEnabled(bool enabled) => _refuse();

  @override
  Future<List<SupportTicketSummary>> fetchSupportTickets({
    String query = '',
    String? status,
    String? category,
    String? department,
  }) => _refuse();

  @override
  Future<SupportThread> fetchSupportThread(String ticketId) => _refuse();

  @override
  Future<String> openSupportTicket({
    required String subject,
    required String body,
    String category = 'technical',
    String? clientKey,
    String? department,
  }) => _refuse();

  @override
  Future<void> sendSupportMessage({
    required String ticketId,
    required String body,
    String? clientKey,
  }) => _refuse();

  @override
  Future<void> reopenSupportTicket(String ticketId) => _refuse();

  @override
  Future<List<AppealTarget>> myAppealTargets() => _refuse();

  @override
  Future<void> submitAppeal({
    required String kind,
    required String targetId,
    required String message,
  }) => _refuse();

  @override
  Future<List<ListingReportAppeal>> listingReportsForAppeal(String listingId) =>
      _refuse();

  @override
  Future<void> submitListingAppeal({
    required String listingId,
    required String reportId,
    required String reason,
    required String message,
  }) => _refuse();

  Future<T> _refuse<T>() async {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }
}
