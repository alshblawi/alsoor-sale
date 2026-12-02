import 'dart:async';

import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/account/domain/account_failure.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/account/domain/notification_preferences.dart';

/// In-memory account data for widget tests. It never contacts Supabase.
class ScriptedAccountRepository implements AccountRepository {
  ScriptedAccountRepository({
    this.favorites = const [],
    this.myListings = const [],
    List<FollowEntry> followers = const [],
    List<FollowEntry> following = const [],
    List<InboxNotice> notifications = const [],
    this.tickets = const [],
    this.thread,
    this.notificationsOn = true,
    this.isAdmin = false,
    this.failure,
    this.sendFailure,
    this.threadFailure,
    this.setAllFailure,
    this.listingCount,
    this.receivedLikes = 0,
    Map<String, int>? receivedLikesByProfile,
    List<SavedSearch> savedSearches = const [],
    Map<String, PublicProfile>? userProfiles,
    Map<String, PublicProfile>? companyProfiles,
  }) : userProfiles = userProfiles ?? {},
       companyProfiles = companyProfiles ?? {},
       followers = [...followers],
       following = [...following],
       notifications = [...notifications],
       savedSearches = [...savedSearches],
       receivedLikesByProfile = receivedLikesByProfile ?? {};

  final List<FavoriteItem> favorites;
  final List<OwnedListing> myListings;
  final List<FollowEntry> followers;
  final List<FollowEntry> following;
  final List<InboxNotice> notifications;
  final List<SupportTicketSummary> tickets;
  final SupportThread? thread;
  final Map<String, PublicProfile> userProfiles;
  final Map<String, PublicProfile> companyProfiles;
  final followChanges =
      <({String? userId, String? companyId, bool following})>[];
  final typeChanges = <({Set<String> types, bool enabled})>[];
  final preferences = <String, ({bool inApp, bool push})>{};
  bool notificationsOn;
  final bool isAdmin;
  final AccountFailure? failure;
  AccountFailure? sendFailure;
  AccountFailure? threadFailure;
  final AccountFailure? setAllFailure;
  final int? listingCount;
  final int receivedLikes;
  final Map<String, int> receivedLikesByProfile;
  final List<SavedSearch> savedSearches;
  final reactionStore = <String, ListingReactionSummary>{};

  final opened =
      <
        ({
          String id,
          String subject,
          String body,
          String category,
          String? clientKey,
        })
      >[];
  final sent = <({String ticketId, String body, String? clientKey})>[];
  bool? lastEnabled;
  var markAllCount = 0;
  final supportStatusChanges = <({String ticketId, String status})>[];
  final supportCategoryChanges = <({String ticketId, String category})>[];
  final ticketStatuses = <String, String>{};
  AccountFailure? statusUpdateFailure;
  final deskEvents = StreamController<void>.broadcast();
  final threadEvents = StreamController<void>.broadcast();

  @override
  Future<List<OwnedListing>> fetchMyListings() => _value(myListings);

  @override
  Future<int> countMyListings() => _value(listingCount ?? myListings.length);

  @override
  Future<int> receivedLikeCount({
    required String profileId,
    bool company = false,
  }) {
    return _value(receivedLikesByProfile[profileId] ?? receivedLikes);
  }

  @override
  Future<ListingReactionSummary> fetchListingReaction(String listingId) {
    return _value(
      reactionStore[listingId] ??
          const ListingReactionSummary(upCount: 0, downCount: 0),
    );
  }

  @override
  Future<ListingReactionSummary> setListingReaction({
    required String listingId,
    required ListingReaction? reaction,
  }) async {
    await _guard();
    if (reaction != ListingReaction.up) {
      throw const AccountFailure(
        AccountFailureKind.invalid,
        code: 'like_is_permanent',
      );
    }
    final current =
        reactionStore[listingId] ??
        const ListingReactionSummary(upCount: 0, downCount: 0);
    if (current.mine != null) return current;
    final next = ListingReactionSummary(
      upCount: current.upCount + 1,
      downCount: current.downCount,
      mine: ListingReaction.up,
    );
    reactionStore[listingId] = next;
    return next;
  }

  @override
  Future<List<SavedSearch>> fetchSavedSearches() => _value(savedSearches);

  @override
  Future<void> deleteSavedSearch(String id) async {
    await _guard();
    savedSearches.removeWhere((search) => search.id == id);
  }

  @override
  Future<List<FavoriteItem>> fetchFavorites() => _value(favorites);

  @override
  Future<bool> listingIsFavorite(String listingId) async =>
      favorites.any((item) => item.listingId == listingId);

  @override
  Future<void> setFavorite({
    required String listingId,
    required bool saved,
  }) async {}

  @override
  void invalidateFavorites() {}

  @override
  Future<List<FollowEntry>> fetchFollowers() => _value(followers);

  @override
  Future<List<FollowEntry>> fetchFollowing() => _value(following);

  @override
  Future<PublicProfile> fetchUserProfile(String id) async {
    await _guard();
    final profile = userProfiles[id];
    if (profile == null) {
      throw const AccountFailure(AccountFailureKind.notFound);
    }
    return profile;
  }

  @override
  Future<PublicProfile> fetchCompanyProfile(String id) async {
    await _guard();
    final profile = companyProfiles[id];
    if (profile == null) {
      throw const AccountFailure(AccountFailureKind.notFound);
    }
    return profile;
  }

  @override
  Future<void> setFollowing({
    String? userId,
    String? companyId,
    required bool following,
  }) async {
    await _guard();
    followChanges.add((
      userId: userId,
      companyId: companyId,
      following: following,
    ));
    final profiles = userId != null ? userProfiles : companyProfiles;
    final id = userId ?? companyId;
    final current = id == null ? null : profiles[id];
    if (current == null || current.isFollowing == following) return;
    final nextCount = following
        ? current.followerCount + 1
        : current.followerCount - 1;
    _markFollow(userId ?? companyId, following);
    profiles[id!] = PublicProfile(
      id: current.id,
      name: current.name,
      alternateName: current.alternateName,
      bio: current.bio,
      followerCount: nextCount < 0 ? 0 : nextCount,
      isCompany: current.isCompany,
      isFollowing: following,
      ownerId: current.ownerId,
      avatarUrl: current.avatarUrl,
      listings: current.listings,
    );
  }

  @override
  Future<List<InboxNotice>> fetchNotifications() => _value(notifications);

  @override
  Future<void> markNotificationRead(String id) async {
    await _guard();
    for (var index = 0; index < notifications.length; index++) {
      if (notifications[index].id == id) {
        notifications[index] = notifications[index].copyWith(read: true);
      }
    }
  }

  @override
  Future<void> markAllNotificationsRead() async {
    await _guard();
    markAllCount += 1;
  }

  @override
  Future<void> deleteNotification(String id) async {
    await _guard();
    notifications.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> deleteAllNotifications() async {
    await _guard();
    notifications.clear();
  }

  @override
  Future<bool> notificationsEnabled() => _value(notificationsOn);

  @override
  Future<void> setAllNotificationsEnabled(bool enabled) async {
    await _guard();
    if (setAllFailure != null) throw setAllFailure!;
    lastEnabled = enabled;
    notificationsOn = enabled;
    for (final type in kNotificationTypes) {
      preferences[type] = (inApp: enabled, push: enabled);
    }
  }

  @override
  Future<List<SupportTicketSummary>> fetchSupportTickets({
    String query = '',
    String? status,
    String? category,
    String? department,
  }) {
    final needle = query.trim().toLowerCase();
    final wanted = category == null || category.isEmpty ? null : category;
    final desk = department == null || department.isEmpty ? null : department;
    return _value([
      for (final ticket in tickets)
        if ((desk == 'advertising'
                ? ticket.category == 'advertising'
                : desk == 'administration'
                ? ticket.category == 'other'
                : desk == 'technical' || desk == 'verification'
                ? ticket.category != 'advertising'
                : wanted == null
                ? ticket.category != 'advertising'
                : ticket.category == wanted) &&
            (status == null ||
                status.isEmpty ||
                (ticketStatuses[ticket.id] ?? ticket.status) == status) &&
            (needle.isEmpty || ticket.subject.toLowerCase().contains(needle)))
          SupportTicketSummary(
            id: ticket.id,
            subject: ticket.subject,
            status: ticketStatuses[ticket.id] ?? ticket.status,
            updatedAt: ticket.updatedAt,
            category: ticket.category,
            requesterName: ticket.requesterName,
            unread: ticket.unread,
          ),
    ]);
  }

  @override
  Future<SupportThread> fetchSupportThread(String ticketId) async {
    await _guard();
    if (threadFailure != null) throw threadFailure!;
    final saved = ticketStatuses[ticketId];
    final base = thread;
    if (base != null) {
      return SupportThread(
        subject: base.subject,
        status: saved ?? base.status,
        category: base.category,
        requesterName: base.requesterName,
        messages: [
          ...base.messages,
          for (final item in sent)
            if (item.ticketId == ticketId)
              SupportChatMessage(
                id: 'sent-${item.body}',
                body: item.body,
                isStaff: false,
                authorId: 'user-1',
                createdAt: DateTime.utc(2026, 1, 2),
              ),
        ],
      );
    }
    return SupportThread(
      subject: opened.isEmpty ? 'Support' : opened.last.subject,
      status: saved ?? 'open',
      messages: [
        for (final item in opened)
          SupportChatMessage(
            id: 'opened-${item.subject}',
            body: item.body,
            isStaff: false,
            authorId: 'user-1',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        for (final item in sent)
          SupportChatMessage(
            id: 'sent-${item.body}',
            body: item.body,
            isStaff: false,
            authorId: 'user-1',
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        SupportChatMessage(
          id: 'staff-1',
          body: 'We are looking into it.',
          isStaff: true,
          authorId: 'admin-1',
          createdAt: DateTime.utc(2026, 1, 3),
        ),
      ],
    );
  }

  @override
  Future<String> openSupportTicket({
    required String subject,
    required String body,
    String category = 'technical',
    String? clientKey,
    String? department,
  }) async {
    await _guard();
    if (sendFailure != null) throw sendFailure!;
    if (clientKey != null) {
      for (final item in opened) {
        if (item.clientKey == clientKey) return item.id;
      }
    }
    final id = 'ticket-${opened.length + 1}';
    opened.add((
      id: id,
      subject: subject.trim(),
      body: body.trim(),
      category: switch (category) {
        'advertising' => 'advertising',
        'account' => 'account',
        _ => 'technical',
      },
      clientKey: clientKey,
    ));
    return id;
  }

  @override
  Future<void> sendSupportMessage({
    required String ticketId,
    required String body,
    String? clientKey,
  }) async {
    await _guard();
    if (sendFailure != null) throw sendFailure!;
    if (clientKey != null && sent.any((item) => item.clientKey == clientKey)) {
      return;
    }
    sent.add((ticketId: ticketId, body: body.trim(), clientKey: clientKey));
  }

  @override
  Future<void> reopenSupportTicket(String ticketId) async {
    await _guard();
    ticketStatuses[ticketId] = 'open';
    if (!threadEvents.isClosed) threadEvents.add(null);
  }

  @override
  Stream<void> watchFollowGraph() => const Stream.empty();

  @override
  Stream<void> watchPublicSeller({required String id, required bool company}) =>
      const Stream.empty();

  @override
  Stream<void> watchSupportDesk() => deskEvents.stream;

  @override
  Future<bool> currentUserIsAdmin() => _value(isAdmin);

  @override
  Future<void> updateSupportTicket({
    required String ticketId,
    String? status,
    String? category,
  }) async {
    await _guard();
    if (status != null) {
      if (statusUpdateFailure != null) throw statusUpdateFailure!;
      supportStatusChanges.add((ticketId: ticketId, status: status));
      ticketStatuses[ticketId] = status;
      if (!deskEvents.isClosed) deskEvents.add(null);
      if (!threadEvents.isClosed) threadEvents.add(null);
    }
    if (category != null) {
      supportCategoryChanges.add((ticketId: ticketId, category: category));
    }
  }

  @override
  Stream<void> watchNotifications() => const Stream.empty();

  @override
  Stream<void> watchSupportThread(String ticketId) => threadEvents.stream;

  @override
  Future<Map<String, ({bool inApp, bool push})>>
  fetchNotificationPreferences() => _value(preferences);

  @override
  Future<void> setNotificationTypesEnabled(
    Set<String> types,
    bool enabled,
  ) async {
    await _guard();
    typeChanges.add((types: types, enabled: enabled));
    for (final type in types) {
      preferences[type] = (inApp: enabled, push: enabled);
    }
  }

  @override
  Future<void> markNotificationsForEntity({
    required String entityType,
    required String entityId,
  }) async {
    await _guard();
    for (var index = 0; index < notifications.length; index++) {
      final notice = notifications[index];
      if (notice.entityType == entityType && notice.entityId == entityId) {
        notifications[index] = notice.copyWith(read: true);
      }
    }
  }

  List<AppealTarget> appealTargets = const [];
  final submittedAppeals = <({String kind, String targetId, String message})>[];

  @override
  Future<List<AppealTarget>> myAppealTargets() => _value(appealTargets);

  @override
  Future<void> submitAppeal({
    required String kind,
    required String targetId,
    required String message,
  }) async {
    await _guard();
    submittedAppeals.add((kind: kind, targetId: targetId, message: message));
  }

  List<ListingReportAppeal> listingReports = const [];
  final listingAppeals =
      <({String listingId, String reportId, String reason, String message})>[];

  @override
  Future<List<ListingReportAppeal>> listingReportsForAppeal(String listingId) =>
      _value(listingReports);

  @override
  Future<void> submitListingAppeal({
    required String listingId,
    required String reportId,
    required String reason,
    required String message,
  }) async {
    await _guard();
    listingAppeals.add((
      listingId: listingId,
      reportId: reportId,
      reason: reason,
      message: message,
    ));
  }

  void _markFollow(String? subjectId, bool following) {
    if (subjectId == null) return;
    for (var index = 0; index < followers.length; index++) {
      if (followers[index].subjectId == subjectId) {
        followers[index] = followers[index].copyWith(isFollowing: following);
      }
    }
    if (!following) {
      this.following.removeWhere((entry) => entry.subjectId == subjectId);
    }
  }

  Future<T> _value<T>(T value) async {
    await _guard();
    return value;
  }

  Future<void> _guard() async {
    if (failure != null) throw failure!;
  }
}
