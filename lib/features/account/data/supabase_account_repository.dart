import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/cache/recent_value.dart';
import '../../ads/data/public_listing.dart';

import '../domain/account_failure.dart';
import '../domain/received_likes.dart';
import '../domain/account_models.dart';
import '../domain/appeal_reasons.dart';
import '../domain/notification_preferences.dart';
import 'account_repository.dart';
import 'account_rows.dart';

/// Reads and writes the signed-in user's rows through existing grants and RLS.
///
/// Support threads also reload when a realtime message arrives.
class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._client);

  final SupabaseClient _client;
  final RecentValue<List<FavoriteItem>> _favorites = RecentValue();

  /// Serializes preference writes so an older toggle cannot overwrite a newer one.
  Future<void> _preferenceWrites = Future<void>.value();

  static const String _listingColumns = '''
id, title, status, price_kwd, created_at, expires_at, contact_phone,
cities(name_en, name_ar)
''';

  static const String _favoriteColumns = '''
id, listing_id,
listings(id, title, price_kwd, status, expires_at, created_at, pinned_at, attributes, pricing_mode, offer_kwd,
cities(name_en, name_ar),
categories(slug),
listing_media(media_type, storage_path, position, mime_type),
profiles!listings_owner_id_fkey(is_verified),
companies(is_verified))
''';

  static const String _followingColumns = '''
id,
followed_user:profiles!follows_followed_user_id_fkey(id, display_name, username, avatar_path, follower_count),
followed_company:companies!follows_followed_company_id_fkey(id, name_en, name_ar, logo_path, follower_count)
''';

  static const String _followerColumns = '''
id,
follower:profiles!follows_follower_id_fkey(id, display_name, username, avatar_path, follower_count)
''';

  @override
  Future<List<OwnedListing>> fetchMyListings() {
    return _guard(() async {
      final userId = _requireUser();
      final raw = await _client
          .from('listings')
          .select(_listingColumns)
          .eq('owner_id', userId)
          .order('created_at', ascending: false);
      final items = [for (final row in readRows(raw)) ?parseOwnedListing(row)];
      return _withActivity(await _withReactionCounts(items));
    });
  }

  Future<List<OwnedListing>> _withReactionCounts(
    List<OwnedListing> items,
  ) async {
    if (items.isEmpty) return items;
    try {
      final raw = await _client
          .from('listing_stats')
          .select('listing_id, reaction_up_count, reaction_down_count')
          .inFilter('listing_id', [for (final item in items) item.id]);
      final counts = <String, (int, int)>{};
      for (final row in readRows(raw)) {
        final id = readText(row['listing_id']);
        if (id.isEmpty) continue;
        counts[id] = (
          _reactionCount(row['reaction_up_count']),
          _reactionCount(row['reaction_down_count']),
        );
      }
      return [
        for (final item in items)
          if (counts[item.id] case final pair?)
            item.copyWith(reactionUpCount: pair.$1, reactionDownCount: pair.$2)
          else
            item,
      ];
    } catch (error) {
      if (_reactionStorageMissing(error)) return items;
      rethrow;
    }
  }

  Future<List<OwnedListing>> _withActivity(List<OwnedListing> items) async {
    if (items.isEmpty) return items;
    final ids = [for (final item in items) item.id];
    var next = items;
    try {
      final raw = await _client
          .from('listing_stats')
          .select(
            'listing_id, view_count, contact_count, favorite_count, share_count',
          )
          .inFilter('listing_id', ids);
      final counts = <String, (int, int, int, int)>{};
      for (final row in readRows(raw)) {
        final id = readText(row['listing_id']);
        if (id.isEmpty) continue;
        counts[id] = (
          _reactionCount(row['view_count']),
          _reactionCount(row['contact_count']),
          _reactionCount(row['favorite_count']),
          _reactionCount(row['share_count']),
        );
      }
      next = [
        for (final item in next)
          if (counts[item.id] case final stats?)
            item.copyWith(
              viewCount: stats.$1,
              contactCount: stats.$2,
              favoriteCount: stats.$3,
              shareCount: stats.$4,
            )
          else
            item,
      ];
    } catch (_) {
      return items;
    }
    try {
      final start = DateTime.now().toUtc().subtract(const Duration(days: 30));
      final day =
          '${start.year.toString().padLeft(4, '0')}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';
      final raw = await _client
          .from('listing_daily_stats')
          .select('listing_id, day, views')
          .inFilter('listing_id', ids)
          .gte('day', day);
      final week = DateTime.now().toUtc().subtract(const Duration(days: 7));
      final views30 = <String, int>{};
      final views7 = <String, int>{};
      for (final row in readRows(raw)) {
        final id = readText(row['listing_id']);
        if (id.isEmpty) continue;
        final views = _reactionCount(row['views']);
        views30[id] = (views30[id] ?? 0) + views;
        final stamp = DateTime.tryParse(readText(row['day']));
        if (stamp != null &&
            !stamp.isBefore(DateTime(week.year, week.month, week.day))) {
          views7[id] = (views7[id] ?? 0) + views;
        }
      }
      next = [
        for (final item in next)
          item.copyWith(
            views7: views7[item.id] ?? 0,
            views30: views30[item.id] ?? 0,
          ),
      ];
    } catch (_) {
      return next;
    }
    return next;
  }

  @override
  Future<ListingReactionSummary> fetchListingReaction(String listingId) {
    return _guard(() => _readListingReaction(listingId));
  }

  @override
  Future<ListingReactionSummary> setListingReaction({
    required String listingId,
    required ListingReaction? reaction,
  }) {
    return _guard(() async {
      _requireUser();
      if (reaction != ListingReaction.up) {
        throw const AccountFailure(
          AccountFailureKind.invalid,
          code: 'like_is_permanent',
        );
      }
      final existing = await _client
          .from('listing_reactions')
          .select('reaction')
          .eq('listing_id', listingId)
          .maybeSingle();
      if (existing != null) return _readListingReaction(listingId);
      try {
        await _client.from('listing_reactions').insert({
          'listing_id': listingId,
          'reaction': 'up',
        });
      } on PostgrestException catch (error) {
        if (error.code != '23505') rethrow;
      }
      return _readListingReaction(listingId);
    });
  }

  Future<ListingReactionSummary> _readListingReaction(String listingId) async {
    final stats = await _client
        .from('listing_stats')
        .select('reaction_up_count, reaction_down_count')
        .eq('listing_id', listingId)
        .maybeSingle();
    final userId = _client.auth.currentUser?.id;
    String? mine;
    if (userId != null && userId.isNotEmpty) {
      final row = await _client
          .from('listing_reactions')
          .select('reaction')
          .eq('listing_id', listingId)
          .eq('user_id', userId)
          .maybeSingle();
      mine = row?['reaction'] as String?;
    }
    return ListingReactionSummary(
      upCount: _reactionCount(stats?['reaction_up_count']),
      downCount: _reactionCount(stats?['reaction_down_count']),
      mine: switch (mine) {
        'up' => ListingReaction.up,
        'down' => ListingReaction.down,
        _ => null,
      },
    );
  }

  @override
  Future<int> countMyListings() {
    return _guard(() async {
      final userId = _requireUser();
      return _client.from('listings').count().eq('owner_id', userId);
    });
  }

  @override
  Future<int> receivedLikeCount({
    required String profileId,
    bool company = false,
  }) {
    return _guard(() async {
      final id = profileId.trim();
      if (id.isEmpty) return 0;
      try {
        final filtered = company
            ? _client
                  .from('listings')
                  .select('listing_stats(reaction_up_count)')
                  .eq('company_id', id)
            : _client
                  .from('listings')
                  .select('listing_stats(reaction_up_count)')
                  .eq('owner_id', id);
        final raw = await filtered;
        return sumReceivedListingLikes(readRows(raw));
      } catch (error) {
        if (_reactionStorageMissing(error)) return 0;
        rethrow;
      }
    });
  }

  @override
  Future<List<SavedSearch>> fetchSavedSearches() {
    return _guard(() async {
      final userId = _requireUser();
      final raw = await _client
          .from('saved_searches')
          .select('id, name, query')
          .eq('user_id', userId)
          .order('updated_at', ascending: false);
      return [
        for (final row in readRows(raw))
          if (readText(row['id']).isNotEmpty &&
              readText(row['name']).isNotEmpty)
            SavedSearch(
              id: readText(row['id']),
              name: readText(row['name']),
              query: readText(row['query']),
            ),
      ];
    });
  }

  Future<void> createSavedSearch({
    required String name,
    required String query,
    required Map<String, Object> filters,
  }) {
    return _guard(() async {
      _requireUser();
      final label = name.trim().isEmpty ? query.trim() : name.trim();
      final stored = label.isEmpty ? 'Search' : label;
      await _client.from('saved_searches').insert({
        'name': stored.length > 80 ? stored.substring(0, 80) : stored,
        'query': query.length > 200 ? query.substring(0, 200) : query,
        'filters': filters,
        'notify_new_listings': true,
      });
    });
  }

  @override
  Future<void> deleteSavedSearch(String id) {
    return _guard(() async {
      final userId = _requireUser();
      await _client
          .from('saved_searches')
          .delete()
          .eq('id', id)
          .eq('user_id', userId);
    });
  }

  @override
  void invalidateFavorites() => _favorites.forget();

  @override
  Future<bool> listingIsFavorite(String listingId) {
    return _guard(() async {
      final userId = _userId;
      if (userId == null || listingId.isEmpty) return false;
      final row = await _client
          .from('favorites')
          .select('id')
          .eq('user_id', userId)
          .eq('listing_id', listingId)
          .maybeSingle();
      return row != null;
    });
  }

  @override
  Future<void> setFavorite({required String listingId, required bool saved}) {
    return _guard(() async {
      final userId = _requireUser();
      if (saved) {
        try {
          await _client.from('favorites').insert({'listing_id': listingId});
        } catch (error) {
          if (!'$error'.contains('23505')) rethrow;
        }
      } else {
        await _client
            .from('favorites')
            .delete()
            .eq('user_id', userId)
            .eq('listing_id', listingId);
      }
      _favorites.forget();
    });
  }

  String? get _userId {
    try {
      return _requireUser();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<FavoriteItem>> fetchFavorites() {
    return _favorites.remember(
      () => _guard(() async {
        final userId = _requireUser();
        final raw = await _client
            .from('favorites')
            .select(_favoriteColumns)
            .eq('user_id', userId)
            .order('created_at', ascending: false);
        return [
          for (final row in readRows(raw))
            ?parseFavorite(
              row,
              imageUrl: (path) =>
                  _client.storage.from(listingImagesBucket).getPublicUrl(path),
            ),
        ];
      }),
    );
  }

  @override
  Future<List<FollowEntry>> fetchFollowers() {
    return _guard(() async {
      final userId = _requireUser();
      final raw = await _client
          .from('follows')
          .select(_followerColumns)
          .eq('followed_user_id', userId)
          .order('created_at', ascending: false);
      return [
        for (final row in readRows(raw)) ?_withAvatar(parseFollower(row)),
      ];
    });
  }

  @override
  Future<List<FollowEntry>> fetchFollowing() {
    return _guard(() async {
      final userId = _requireUser();
      final raw = await _client
          .from('follows')
          .select(_followingColumns)
          .eq('follower_id', userId)
          .order('created_at', ascending: false);
      return [
        for (final row in readRows(raw)) ?_withAvatar(parseFollowed(row)),
      ];
    });
  }

  @override
  Future<PublicProfile> fetchUserProfile(String id) {
    return _guard(() async {
      final row = await _profileIdentity(id);
      if (row == null) {
        throw const AccountFailure(AccountFailureKind.notFound);
      }
      final me = _client.auth.currentUser?.id;
      final following = me == null || me == id
          ? false
          : await _isFollowing(me, userId: id);
      final listings = await _publicListings(ownerId: id);
      return PublicProfile(
        id: readText(row['id']),
        name: readText(row['display_name']),
        alternateName: null,
        bio: readText(row['bio']),
        followerCount: readNum(row['follower_count'])?.toInt() ?? 0,
        isCompany: false,
        isFollowing: following,
        avatarUrl: _publicAvatar(readText(row['avatar_path'])),
        listings: listings,
        verified: row['is_verified'] == true,
        userNumber: _optionalNumber(row['user_number']),
      );
    });
  }

  Future<Map<String, dynamic>?> _companyRow(String id) async {
    const base =
        'id, name_en, name_ar, description, follower_count, owner_id, logo_path, is_verified, phone, website, countries(name_en, name_ar)';
    try {
      return await _client
          .from('companies')
          .select('$base, public_license_number')
          .eq('id', id)
          .maybeSingle();
    } on PostgrestException catch (error) {
      final missing =
          error.code == '42703' ||
          error.code == 'PGRST204' ||
          error.message.contains('public_license_number');
      if (!missing) rethrow;
      return _client.from('companies').select(base).eq('id', id).maybeSingle();
    }
  }

  Future<Map<String, dynamic>?> _profileIdentity(String id) async {
    const base =
        'id, display_name, bio, follower_count, avatar_path, is_verified';
    try {
      return await _client
          .from('profiles')
          .select('$base, user_number')
          .eq('id', id)
          .maybeSingle();
    } on PostgrestException catch (error) {
      final missing =
          error.code == '42703' ||
          error.code == 'PGRST204' ||
          error.message.contains('user_number');
      if (!missing) rethrow;
      return _client.from('profiles').select(base).eq('id', id).maybeSingle();
    }
  }

  int? _optionalNumber(Object? value) {
    if (value is int && value > 0) return value;
    if (value is num && value > 0) return value.round();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  Future<PublicProfile> fetchCompanyProfile(String id) {
    return _guard(() async {
      final row = await _companyRow(id);
      if (row == null) {
        throw const AccountFailure(AccountFailureKind.notFound);
      }
      final me = _client.auth.currentUser?.id;
      final ownerId = readText(row['owner_id']);
      final following = me == null || me == ownerId
          ? false
          : await _isFollowing(me, companyId: id);
      final english = readText(row['name_en']);
      final arabic = readText(row['name_ar']);
      final listings = await _publicListings(companyId: id);
      return PublicProfile(
        id: readText(row['id']),
        name: english,
        alternateName: arabic.isEmpty ? null : arabic,
        bio: readText(row['description']),
        followerCount: readNum(row['follower_count'])?.toInt() ?? 0,
        isCompany: true,
        isFollowing: following,
        ownerId: ownerId.isEmpty ? null : ownerId,
        avatarUrl: _publicAvatar(readText(row['logo_path'])),
        listings: listings,
        verified: row['is_verified'] == true,
        licenseNumber: readText(row['public_license_number']).isEmpty
            ? null
            : readText(row['public_license_number']),
        phone: readText(row['phone']).isEmpty ? null : readText(row['phone']),
        website: readText(row['website']).isEmpty
            ? null
            : readText(row['website']),
        countryName: _countryName(row['countries'], arabic: false),
        countryNameAr: _countryName(row['countries'], arabic: true),
      );
    });
  }

  @override
  Future<void> setFollowing({
    String? userId,
    String? companyId,
    required bool following,
  }) {
    return _guard(() async {
      final me = _requireUser();
      final user = userId?.trim() ?? '';
      final company = companyId?.trim() ?? '';
      if ((user.isEmpty && company.isEmpty) ||
          (user.isNotEmpty && company.isNotEmpty)) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      if (user == me) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      if (!following) {
        var delete = _client.from('follows').delete().eq('follower_id', me);
        delete = user.isNotEmpty
            ? delete.eq('followed_user_id', user)
            : delete.eq('followed_company_id', company);
        await delete;
        return;
      }
      try {
        await _client.from('follows').insert({
          if (user.isNotEmpty) 'followed_user_id': user,
          if (company.isNotEmpty) 'followed_company_id': company,
        });
      } on PostgrestException catch (error) {
        if (error.code == '23505') return;
        rethrow;
      }
    });
  }

  @override
  Stream<void> watchFollowGraph() => _watch('follows');

  @override
  Stream<void> watchPublicSeller({required String id, required bool company}) {
    final profile = _watch(
      company ? 'companies' : 'profiles',
      column: 'id',
      value: id,
    );
    return _merge(profile, _watch('follows'));
  }

  @override
  Stream<void> watchNotifications() => _watch('notifications');

  @override
  Stream<void> watchSupportDesk() {
    return _merge(
      _watch('support_tickets'),
      _merge(_watch('support_messages'), _watch('notifications')),
    );
  }

  @override
  Future<bool> currentUserIsAdmin() {
    return _guard(() async {
      _requireUser();
      try {
        final value = await _client.rpc('current_user_is_admin');
        return value == true;
      } on PostgrestException {
        return false;
      }
    });
  }

  @override
  Future<void> updateSupportTicket({
    required String ticketId,
    String? status,
    String? category,
  }) {
    return _guard(() async {
      _requireUser();
      await _client.rpc(
        'admin_update_support_ticket',
        params: {
          'p_ticket_id': ticketId,
          'p_status': ?status,
          'p_category': ?category,
        },
      );
    });
  }

  @override
  Stream<void> watchSupportThread(String ticketId) {
    return _merge(
      _watch('support_messages', column: 'ticket_id', value: ticketId),
      _watch('support_tickets', column: 'id', value: ticketId),
    );
  }

  @override
  Future<Map<String, ({bool inApp, bool push})>>
  fetchNotificationPreferences() {
    return _guard(() async {
      _requireUser();
      final raw = await _client
          .from('notification_preferences')
          .select('notification_type, in_app_enabled, push_enabled');
      return {
        for (final row in readRows(raw))
          if (readText(row['notification_type']).isNotEmpty)
            readText(row['notification_type']): (
              inApp: row['in_app_enabled'] != false,
              push: row['push_enabled'] != false,
            ),
      };
    });
  }

  @override
  Future<void> setNotificationTypesEnabled(Set<String> types, bool enabled) {
    final known = types.where(kNotificationTypes.contains).toList();
    return _enqueuePreferences(() => _writePreferenceTypes(known, enabled));
  }

  @override
  Future<void> markNotificationsForEntity({
    required String entityType,
    required String entityId,
  }) {
    return _guard(() async {
      final userId = _requireUser();
      await _client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('user_id', userId)
          .eq('entity_type', entityType)
          .eq('entity_id', entityId)
          .isFilter('read_at', null);
    });
  }

  Future<bool> _isFollowing(
    String me, {
    String? userId,
    String? companyId,
  }) async {
    var query = _client.from('follows').select('id').eq('follower_id', me);
    query = userId != null
        ? query.eq('followed_user_id', userId)
        : query.eq('followed_company_id', companyId!);
    final row = await query.maybeSingle();
    return row != null;
  }

  @override
  Future<List<InboxNotice>> fetchNotifications() {
    return _guard(() async {
      final userId = _requireUser();
      final raw = await _client
          .from('notifications')
          .select(
            'id, type, title_en, title_ar, body_en, body_ar, entity_type, entity_id, read_at, created_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(100);
      return [for (final row in readRows(raw)) ?parseNotice(row)];
    });
  }

  @override
  Future<void> markNotificationRead(String id) {
    return _guard(() async {
      _requireUser();
      await _client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', id);
    });
  }

  @override
  Future<void> markAllNotificationsRead() {
    return _guard(() async {
      _requireUser();
      await _client.rpc('mark_all_notifications_read');
    });
  }

  @override
  Future<void> deleteNotification(String id) {
    return _guard(() async {
      final userId = _requireUser();
      await _client
          .from('notifications')
          .delete()
          .eq('id', id)
          .eq('user_id', userId);
    });
  }

  @override
  Future<void> deleteAllNotifications() {
    return _guard(() async {
      final userId = _requireUser();
      await _client.from('notifications').delete().eq('user_id', userId);
    });
  }

  @override
  Future<bool> notificationsEnabled() {
    return _guard(() async {
      _requireUser();
      final raw = await _client
          .from('notification_preferences')
          .select('notification_type, in_app_enabled, push_enabled');
      return notificationsAreEnabled(readRows(raw));
    });
  }

  @override
  Future<void> setAllNotificationsEnabled(bool enabled) {
    return _enqueuePreferences(
      () => _writePreferenceTypes(kNotificationTypes, enabled),
    );
  }

  @override
  Future<List<SupportTicketSummary>> fetchSupportTickets({
    String query = '',
    String? status,
    String? category,
    String? department,
  }) {
    return _guard(() async {
      _requireUser();
      try {
        final raw = await _client.rpc(
          'list_support_tickets',
          params: {
            'p_query': query,
            'p_status': status == null || status.isEmpty ? null : status,
            'p_category': category == null || category.isEmpty ? '' : category,
            'p_department': department == null || department.isEmpty
                ? ''
                : department,
          },
        );
        final unread = await _unreadSupportTickets();
        return [
          for (final row in readRows(raw))
            if (parseTicket(row) case final ticket?)
              SupportTicketSummary(
                id: ticket.id,
                subject: ticket.subject,
                status: ticket.status,
                category: ticket.category,
                updatedAt: ticket.updatedAt,
                requesterName: ticket.requesterName,
                unread: unread.contains(ticket.id),
              ),
        ];
      } on PostgrestException catch (error) {
        if (!_missingRpc(error)) rethrow;
      }
      try {
        return await _fetchSupportTicketsDirect(
          query: query,
          status: status,
          category: category,
          department: department,
        );
      } on PostgrestException catch (error) {
        if (!_missingColumn(error)) rethrow;
        return _fetchSupportTicketsDirect(
          query: query,
          status: status,
          category:
              category ??
              (department == 'advertising'
                  ? 'advertising'
                  : department == 'verification'
                  ? 'account'
                  : department == 'administration'
                  ? 'other'
                  : null),
          includeDepartment: false,
        );
      }
    });
  }

  /// Ticket rows without embedding `profiles`. A non-null profile foreign key
  /// is an inner join, so a profile the caller cannot read would hide a ticket
  /// that was already saved.
  Future<List<SupportTicketSummary>> _fetchSupportTicketsDirect({
    required String query,
    required String? status,
    required String? category,
    String? department,
    bool includeDepartment = true,
  }) async {
    var request = _client
        .from('support_tickets')
        .select(
          includeDepartment
              ? 'id, subject, status, category, department, updated_at, created_at, user_id'
              : 'id, subject, status, category, updated_at, created_at, user_id',
        );
    final cleaned = query.trim().replaceAll(RegExp(r'[%_,]'), '');
    if (cleaned.isNotEmpty) request = request.ilike('subject', '%$cleaned%');
    if (status != null && status.isNotEmpty) {
      request = request.eq('status', status);
    }
    final wanted = category == null || category.isEmpty ? null : category;
    final desk = department == null || department.isEmpty ? null : department;
    if (includeDepartment && desk != null) {
      request = request.eq('department', desk);
    }
    if (wanted != null) request = request.eq('category', wanted);
    final raw = await request.order('updated_at', ascending: false).limit(40);
    final rows = [
      for (final row in readRows(raw))
        if (desk != null ||
            wanted != null ||
            readText(row['category']) != 'advertising')
          row,
    ];
    final names = await _profileNames({
      for (final row in rows)
        if (readText(row['user_id']).isNotEmpty) readText(row['user_id']),
    });
    final unread = await _unreadSupportTickets();
    return [
      for (final row in rows)
        if (parseTicket({
              ...row,
              'requester_name': names[readText(row['user_id'])],
            })
            case final ticket?)
          SupportTicketSummary(
            id: ticket.id,
            subject: ticket.subject,
            status: ticket.status,
            category: ticket.category,
            updatedAt: ticket.updatedAt,
            requesterName: ticket.requesterName,
            unread: unread.contains(ticket.id),
          ),
    ];
  }

  @override
  Future<SupportThread> fetchSupportThread(String ticketId) {
    return _guard(() async {
      _requireUser();
      if (ticketId.trim().isEmpty) {
        throw const AccountFailure(AccountFailureKind.notFound);
      }
      try {
        final raw = await _client.rpc(
          'support_thread',
          params: {'p_ticket_id': ticketId},
        );
        if (raw is Map) {
          final ticket = readMap(raw['ticket']);
          if (ticket == null || readText(ticket['subject']).isEmpty) {
            throw const AccountFailure(AccountFailureKind.notFound);
          }
          final category = readText(ticket['category']);
          final requester = readText(ticket['requester_name']);
          return SupportThread(
            subject: readText(ticket['subject']),
            status: readText(ticket['status']),
            category: category.isEmpty ? 'other' : category,
            requesterName: requester.isEmpty ? null : requester,
            messages: [
              for (final row in readRows(raw['messages']))
                ?parseSupportMessage(row),
            ],
          );
        }
      } on PostgrestException catch (error) {
        if (!_missingRpc(error)) rethrow;
      }
      final ticket = await _client
          .from('support_tickets')
          .select('id, subject, status, category, user_id')
          .eq('id', ticketId)
          .maybeSingle();
      if (ticket == null) {
        throw const AccountFailure(AccountFailureKind.notFound);
      }
      final raw = await _client
          .from('support_messages')
          .select('id, body, is_staff, author_id, created_at')
          .eq('ticket_id', ticketId)
          .order('created_at', ascending: true);
      final names = await _profileNames({readText(ticket['user_id'])});
      final requester = names[readText(ticket['user_id'])] ?? '';
      final category = readText(ticket['category']);
      return SupportThread(
        subject: readText(ticket['subject']),
        status: readText(ticket['status']),
        category: category.isEmpty ? 'other' : category,
        requesterName: requester.isEmpty ? null : requester,
        messages: [for (final row in readRows(raw)) ?parseSupportMessage(row)],
      );
    });
  }

  @override
  Future<String> openSupportTicket({
    required String subject,
    required String body,
    String category = 'technical',
    String? clientKey,
    String? department,
  }) {
    return _guard(() async {
      _requireUser();
      final field = validateSupportDraft(subject: subject, body: body);
      if (field != null) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final trimmedSubject = subject.trim();
      final trimmedBody = body.trim();
      final storedCategory = switch (category) {
        'advertising' => 'advertising',
        'account' => 'account',
        'other' => 'other',
        _ => 'technical',
      };
      final storedDepartment = switch (department) {
        'administration' => 'administration',
        'advertising' => 'advertising',
        'verification' => 'verification',
        _ =>
          storedCategory == 'advertising'
              ? 'advertising'
              : storedCategory == 'account'
              ? 'verification'
              : 'technical',
      };
      if (storedCategory == 'account') {
        return _insertSupportTicket(
          subject: trimmedSubject,
          body: trimmedBody,
          category: storedCategory,
        );
      }
      try {
        final created = await _client.rpc(
          'open_support_ticket',
          params: {
            'p_subject': trimmedSubject,
            'p_body': trimmedBody,
            'p_category': storedCategory,
            'p_client_key': clientKey,
            'p_department': storedDepartment,
          },
        );
        final id = created is String ? created : created?.toString() ?? '';
        if (id.isEmpty) throw const AccountFailure(AccountFailureKind.unknown);
        return id;
      } on PostgrestException catch (error) {
        if (!_missingRpc(error)) rethrow;
      }
      Map<String, dynamic> inserted;
      try {
        inserted = await _client
            .from('support_tickets')
            .insert({
              'subject': trimmedSubject,
              'category': storedCategory,
              'department': storedDepartment,
            })
            .select('id')
            .single();
      } on PostgrestException catch (error) {
        if (!_missingColumn(error)) rethrow;
        inserted = await _client
            .from('support_tickets')
            .insert({'subject': trimmedSubject, 'category': storedCategory})
            .select('id')
            .single();
      }
      final id = inserted['id'];
      if (id is! String || id.isEmpty) {
        throw const AccountFailure(AccountFailureKind.unknown);
      }
      try {
        await _client.from('support_messages').insert({
          'ticket_id': id,
          'body': trimmedBody,
        });
      } catch (error) {
        try {
          await _client.from('support_tickets').delete().eq('id', id);
        } catch (_) {}
        rethrow;
      }
      return id;
    });
  }

  /// Stores an account-verification ticket with the existing `account`
  /// category. `open_support_ticket` only persists `advertising` or
  /// `technical`, so this uses the granted ticket insert. The insert trigger
  /// sets the authenticated user's id.
  Future<String> _insertSupportTicket({
    required String subject,
    required String body,
    required String category,
  }) async {
    final inserted = await _client
        .from('support_tickets')
        .insert({'subject': subject, 'category': category})
        .select('id')
        .single();
    final id = inserted['id'];
    if (id is! String || id.isEmpty) {
      throw const AccountFailure(AccountFailureKind.unknown);
    }
    try {
      await _client.from('support_messages').insert({
        'ticket_id': id,
        'body': body,
      });
    } catch (error) {
      try {
        await _client.from('support_tickets').delete().eq('id', id);
      } catch (_) {}
      rethrow;
    }
    return id;
  }

  @override
  Future<void> sendSupportMessage({
    required String ticketId,
    required String body,
    String? clientKey,
  }) {
    return _guard(() async {
      _requireUser();
      final trimmed = body.trim();
      if (ticketId.trim().isEmpty) {
        throw const AccountFailure(AccountFailureKind.notFound);
      }
      if (trimmed.isEmpty || trimmed.length > 5000) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      try {
        await _client.rpc(
          'send_support_message',
          params: {
            'p_ticket_id': ticketId,
            'p_body': trimmed,
            'p_client_key': clientKey,
          },
        );
        return;
      } on PostgrestException catch (error) {
        if (!_missingRpc(error)) rethrow;
      }
      await _client.from('support_messages').insert({
        'ticket_id': ticketId,
        'body': trimmed,
      });
    });
  }

  @override
  Future<void> reopenSupportTicket(String ticketId) {
    return _guard(() async {
      _requireUser();
      if (ticketId.trim().isEmpty) {
        throw const AccountFailure(AccountFailureKind.notFound);
      }
      await _client.rpc(
        'reopen_support_ticket',
        params: {'p_ticket_id': ticketId},
      );
    });
  }

  Future<void> _enqueuePreferences(Future<void> Function() write) {
    final run = _preferenceWrites.then((_) => _guard(write));
    _preferenceWrites = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _writePreferenceTypes(List<String> types, bool enabled) async {
    _requireUser();
    if (types.isEmpty) return;
    List<Map<String, dynamic>> existing;
    try {
      final raw = await _client
          .from('notification_preferences')
          .select('notification_type')
          .inFilter('notification_type', types);
      existing = readRows(raw);
    } on PostgrestException catch (error) {
      if (error.code != '22P02') rethrow;
      existing = [];
      for (final type in types) {
        try {
          final raw = await _client
              .from('notification_preferences')
              .select('notification_type')
              .eq('notification_type', type);
          existing.addAll(readRows(raw));
        } on PostgrestException catch (single) {
          if (single.code != '22P02') rethrow;
        }
      }
    }
    final present = {
      for (final row in existing) readText(row['notification_type']),
    };
    final missing = [
      for (final type in types)
        if (!present.contains(type))
          {
            'notification_type': type,
            'in_app_enabled': enabled,
            'push_enabled': enabled,
          },
    ];
    final writable = <String>[...present];
    if (missing.isNotEmpty) {
      try {
        await _client.from('notification_preferences').insert(missing);
        writable.addAll([
          for (final row in missing) row['notification_type']! as String,
        ]);
      } on PostgrestException catch (error) {
        if (error.code != '23505' && error.code != '22P02') rethrow;
        for (final row in missing) {
          final type = row['notification_type']! as String;
          try {
            await _client.from('notification_preferences').insert(row);
            writable.add(type);
          } on PostgrestException catch (single) {
            if (single.code == '23505') {
              writable.add(type);
            } else if (single.code != '22P02') {
              rethrow;
            }
          }
        }
      }
    }
    if (writable.isEmpty) return;
    await _client
        .from('notification_preferences')
        .update({'in_app_enabled': enabled, 'push_enabled': enabled})
        .inFilter('notification_type', writable);
  }

  Future<List<SellerListing>> _publicListings({
    String? ownerId,
    String? companyId,
  }) async {
    var query = _client
        .from('listings')
        .select('id, title, price_kwd')
        .eq('status', 'active');
    if (companyId != null) {
      query = query.eq('company_id', companyId);
    } else {
      query = query.eq('owner_id', ownerId!).isFilter('company_id', null);
    }
    final raw = await query.order('created_at', ascending: false).limit(30);
    return [
      for (final row in readRows(raw))
        if (readText(row['id']).isNotEmpty && readText(row['title']).isNotEmpty)
          SellerListing(
            id: readText(row['id']),
            title: readText(row['title']),
            price: readNum(row['price_kwd']),
          ),
    ];
  }

  String? _countryName(Object? value, {required bool arabic}) {
    if (value is! Map) return null;
    final name = readText(arabic ? value['name_ar'] : value['name_en']);
    if (name.isNotEmpty) return name;
    final other = readText(arabic ? value['name_en'] : value['name_ar']);
    return other.isEmpty ? null : other;
  }

  String? _publicAvatar(String path) {
    if (path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return _client.storage.from('avatars').getPublicUrl(path);
  }

  bool _missingColumn(PostgrestException error) {
    final text = error.message.toLowerCase();
    return error.code == '42703' ||
        error.code == 'PGRST204' ||
        text.contains('department') ||
        text.contains('pricing_mode');
  }

  bool _missingRpc(PostgrestException error) {
    return error.code == 'PGRST202' ||
        error.message.contains('Could not find the function');
  }

  Future<Map<String, String>> _profileNames(Set<String> ids) async {
    final wanted = ids.where((id) => id.isNotEmpty).toList();
    if (wanted.isEmpty) return const {};
    try {
      final raw = await _client
          .from('profiles')
          .select('id, display_name')
          .inFilter('id', wanted);
      return {
        for (final row in readRows(raw))
          if (readText(row['id']).isNotEmpty)
            readText(row['id']): readText(row['display_name']),
      };
    } catch (_) {
      return const {};
    }
  }

  Future<Set<String>> _unreadSupportTickets() async {
    final raw = await _client
        .from('notifications')
        .select('entity_id')
        .eq('type', 'support_reply')
        .inFilter('entity_type', ['support_ticket', 'advertising_inquiry'])
        .isFilter('read_at', null);
    return {
      for (final row in readRows(raw))
        if (readText(row['entity_id']).isNotEmpty) readText(row['entity_id']),
    };
  }

  Stream<void> _merge(Stream<void> first, Stream<void> second) {
    final controller = StreamController<void>();
    final left = first.listen((_) {
      if (!controller.isClosed) controller.add(null);
    }, onError: controller.addError);
    final right = second.listen((_) {
      if (!controller.isClosed) controller.add(null);
    }, onError: controller.addError);
    controller.onCancel = () async {
      await left.cancel();
      await right.cancel();
    };
    return controller.stream;
  }

  FollowEntry? _withAvatar(FollowEntry? entry) {
    if (entry == null) return null;
    final path = entry.avatarUrl;
    if (path == null || path.startsWith('http')) return entry;
    return FollowEntry(
      id: entry.id,
      name: entry.name,
      alternateName: entry.alternateName,
      isCompany: entry.isCompany,
      unavailable: entry.unavailable,
      subjectId: entry.subjectId,
      avatarUrl: _client.storage.from('avatars').getPublicUrl(path),
      followerCount: entry.followerCount,
      isFollowing: entry.isFollowing,
    );
  }

  Stream<void> _watch(String table, {String? column, String? value}) {
    final controller = StreamController<void>();
    final channel = _client.channel(
      '$table:${value ?? _client.auth.currentUser?.id}',
    );
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: column == null || value == null
              ? null
              : PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: column,
                  value: value,
                ),
          callback: (_) {
            if (!controller.isClosed) controller.add(null);
          },
        )
        .subscribe();
    controller.onCancel = () {
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  int _reactionCount(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  bool _reactionStorageMissing(Object error) {
    final text = '$error'.toLowerCase();
    return text.contains('reaction_up_count') ||
        text.contains('reaction_down_count') ||
        text.contains('listing_reactions') ||
        text.contains('pgrst204') ||
        text.contains('42p01') ||
        text.contains('42703');
  }

  Future<ServiceQuote> serviceQuote(String key) async {
    try {
      final row = await _client
          .from('monetization_services')
          .select('enabled, price, currency')
          .eq('key', key)
          .maybeSingle();
      if (row == null) return const ServiceQuote.free();
      final price = readNum(row['price']) ?? 0;
      return ServiceQuote(
        enabled: row['enabled'] == true,
        price: price < 0 ? 0 : price,
        currency: readText(row['currency']).isEmpty
            ? 'KWD'
            : readText(row['currency']),
      );
    } catch (_) {
      return const ServiceQuote.free();
    }
  }

  Future<List<CompanyCategoryChoice>> companyCategories() {
    return _guard(() async {
      final raw = await _client
          .from('categories')
          .select('id, name_en, name_ar, parent_id')
          .eq('is_active', true)
          .order('sort_order');
      return [
        for (final row in readRows(raw))
          if (row['parent_id'] == null && readText(row['id']).isNotEmpty)
            CompanyCategoryChoice(
              id: readText(row['id']),
              nameEn: readText(row['name_en']),
              nameAr: readText(row['name_ar']),
            ),
      ];
    });
  }

  /// Creates or updates the signed-in owner's company. Documents stay in the
  /// private bucket. Status and verification are left for an administrator.
  Future<void> saveCompany({
    required String tradeName,
    required String countryId,
    required String licenseNumber,
    required String authority,
    required DateTime expiresOn,
    String? description,
    String? categoryId,
    String? phone,
    String? email,
    Uint8List? documentBytes,
    String? documentName,
    String? documentMime,
  }) {
    return _guard(() async {
      final userId = _requireUser();
      final name = tradeName.trim();
      if (name.length < 2 || name.length > 120) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final license = licenseNumber.trim();
      if (license.isEmpty || license.length > 60) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      final contactPhone = phone?.trim() ?? '';
      final contactEmail = email?.trim() ?? '';
      final phoneOk = RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch(contactPhone);
      final emailOk = RegExp(
        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
      ).hasMatch(contactEmail);
      if (!phoneOk || !emailOk || contactEmail.length > 254) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      await _client
          .from('profiles')
          .update({'account_type': 'company'})
          .eq('id', userId);
      final existing = await _client
          .from('companies')
          .select('id')
          .eq('owner_id', userId)
          .limit(1)
          .maybeSingle();
      final values = <String, Object?>{
        'name_en': name,
        'name_ar': name,
        'country_id': countryId,
        'description': ?_optional(description),
        'phone': contactPhone,
        'email': contactEmail,
        'category_id': ?_optional(categoryId),
      };
      final String companyId;
      if (existing == null) {
        final slug =
            'co-${userId.substring(0, 8)}-${DateTime.now().millisecondsSinceEpoch % 100000}';
        final inserted = await _client
            .from('companies')
            .insert({...values, 'slug': slug})
            .select('id')
            .single();
        companyId = readText(inserted['id']);
      } else {
        companyId = readText(existing['id']);
        await _client.from('companies').update(values).eq('id', companyId);
      }
      if (companyId.isEmpty) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      String? documentId;
      if (documentBytes != null &&
          documentBytes.isNotEmpty &&
          documentMime != null) {
        final extension = documentMime == 'image/png' ? 'png' : 'jpg';
        final path =
            '$companyId/license-${DateTime.now().millisecondsSinceEpoch}.$extension';
        await _client.storage
            .from('company-documents')
            .uploadBinary(
              path,
              documentBytes,
              fileOptions: FileOptions(contentType: documentMime),
            );
        final document = await _client
            .from('company_documents')
            .insert({
              'company_id': companyId,
              'document_type': 'commercial_license',
              'storage_path': path,
              'file_name': (documentName ?? 'license.$extension').length > 200
                  ? 'license.$extension'
                  : (documentName ?? 'license.$extension'),
              'mime_type': documentMime,
              'size_bytes': documentBytes.length,
            })
            .select('id')
            .single();
        documentId = readText(document['id']);
      }
      await _client.from('company_licenses').insert({
        'company_id': companyId,
        'license_number': license,
        'issuing_authority': authority.trim(),
        'country_id': countryId,
        'expires_on':
            '${expiresOn.year.toString().padLeft(4, '0')}-${expiresOn.month.toString().padLeft(2, '0')}-${expiresOn.day.toString().padLeft(2, '0')}',
        'document_id': ?_optional(documentId),
      });
    });
  }

  String? _optional(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  @override
  Future<List<AppealTarget>> myAppealTargets() {
    return _guard(() async {
      final userId = _requireUser();
      final sanctions = await _client
          .from('user_sanctions')
          .select('id, reason, sanction_type, revoked_at, ends_at')
          .eq('user_id', userId);
      final listings = await _client
          .from('listings')
          .select('id, title, status')
          .eq('owner_id', userId)
          .eq('status', 'suspended');
      List<Map<String, dynamic>> companies = const [];
      try {
        final raw = await _client
            .from('companies')
            .select('id, name_en, name_ar, status')
            .eq('owner_id', userId)
            .inFilter('status', ['rejected', 'suspended']);
        companies = readRows(raw);
      } catch (_) {
        companies = const [];
      }
      final appeals = await _client
          .from('appeals')
          .select(
            'status, sanction_id, listing_id, company_id, review_id, created_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      final latest = <String, String>{};
      for (final row in readRows(appeals)) {
        final key = _appealKey(row);
        if (key != null && !latest.containsKey(key)) {
          latest[key] = readText(row['status']);
        }
      }
      final now = DateTime.now().toUtc();
      final targets = <AppealTarget>[];
      for (final row in readRows(sanctions)) {
        if (readText(row['revoked_at']).isNotEmpty) continue;
        final ends = DateTime.tryParse(readText(row['ends_at']));
        if (ends != null && !ends.toUtc().isAfter(now)) continue;
        final id = readText(row['id']);
        if (id.isEmpty) continue;
        final reason = readText(row['reason']);
        targets.add(
          AppealTarget(
            kind: 'sanction',
            id: id,
            title: reason.isEmpty ? readText(row['sanction_type']) : reason,
            appealStatus: latest['sanction:$id'],
          ),
        );
      }
      for (final row in readRows(listings)) {
        final id = readText(row['id']);
        if (id.isEmpty) continue;
        targets.add(
          AppealTarget(
            kind: 'listing',
            id: id,
            title: readText(row['title']),
            appealStatus: latest['listing:$id'],
          ),
        );
      }
      for (final row in companies) {
        final id = readText(row['id']);
        if (id.isEmpty) continue;
        final name = readText(row['name_ar']).isNotEmpty
            ? readText(row['name_ar'])
            : readText(row['name_en']);
        targets.add(
          AppealTarget(
            kind: 'company',
            id: id,
            title: name,
            appealStatus: latest['company:$id'],
          ),
        );
      }
      try {
        final reviews = await _client
            .from('reviews')
            .select('id, title, body, status')
            .eq('reviewer_id', userId)
            .inFilter('status', ['hidden', 'rejected']);
        for (final row in readRows(reviews)) {
          final id = readText(row['id']);
          if (id.isEmpty) continue;
          final title = readText(row['title']);
          final body = readText(row['body']);
          targets.add(
            AppealTarget(
              kind: 'review',
              id: id,
              title: title.isNotEmpty
                  ? title
                  : (body.length > 80 ? body.substring(0, 80) : body),
              appealStatus: latest['review:$id'],
            ),
          );
        }
      } catch (_) {
        // A review the caller cannot read is simply not offered.
      }
      return targets;
    });
  }

  @override
  Future<List<ListingReportAppeal>> listingReportsForAppeal(String listingId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'listing_reports_for_appeal',
        params: {'p_listing_id': listingId},
      );
      return [
        for (final row in readRows(raw))
          if (readText(row['id']).isNotEmpty)
            ListingReportAppeal(
              id: readText(row['id']),
              reason: readText(row['reason']),
              createdAt:
                  DateTime.tryParse(readText(row['created_at'])) ??
                  DateTime.fromMillisecondsSinceEpoch(0),
              appealStatus: readText(row['appeal_status']).isEmpty
                  ? null
                  : readText(row['appeal_status']),
            ),
      ];
    });
  }

  @override
  Future<void> submitListingAppeal({
    required String listingId,
    required String reportId,
    required String reason,
    required String message,
  }) {
    return _guard(() async {
      _requireUser();
      final text = message.trim();
      if (listingId.isEmpty ||
          reportId.isEmpty ||
          !listingAppealReasonCodes.contains(reason) ||
          text.length < 10) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      await _client.from('appeals').insert({
        'listing_id': listingId,
        'report_id': reportId,
        'reason': reason,
        'message': text,
      });
    });
  }

  @override
  Future<void> submitAppeal({
    required String kind,
    required String targetId,
    required String message,
  }) {
    return _guard(() async {
      _requireUser();
      final column = switch (kind) {
        'sanction' => 'sanction_id',
        'listing' => 'listing_id',
        'company' => 'company_id',
        'review' => 'review_id',
        _ => null,
      };
      if (column == null) {
        throw const AccountFailure(AccountFailureKind.invalid);
      }
      await _client.from('appeals').insert({
        column: targetId,
        'message': message.trim(),
      });
    });
  }

  String? _appealKey(Map<String, dynamic> row) {
    final sanction = readText(row['sanction_id']);
    if (sanction.isNotEmpty) return 'sanction:$sanction';
    final listing = readText(row['listing_id']);
    if (listing.isNotEmpty) return 'listing:$listing';
    final company = readText(row['company_id']);
    if (company.isNotEmpty) return 'company:$company';
    final review = readText(row['review_id']);
    if (review.isNotEmpty) return 'review:$review';
    return null;
  }

  String _requireUser() {
    final id = _client.auth.currentUser?.id;
    if (id == null || id.isEmpty) {
      throw const AccountFailure(AccountFailureKind.notAuthenticated);
    }
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }
}
