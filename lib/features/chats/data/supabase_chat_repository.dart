import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/cache/recent_value.dart';

import '../domain/chat_models.dart';
import 'chat_repository.dart';
import 'chat_rows.dart';

/// Uses the existing conversation RPCs. Realtime carries new messages,
/// receipt watermarks, typing, and live presence.
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;
  final RecentValue<List<ChatSummary>> _conversations = RecentValue(
    life: Duration.zero,
  );

  static const String _messageColumns =
      'id, conversation_id, sender_id, kind, body, created_at, deleted_at, client_message_id';

  final _typingChannels = <String, RealtimeChannel>{};
  final _receiptHubs = <String, _ReceiptHub>{};
  final _presenceEvents = StreamController<void>.broadcast();
  final _liveBeats = <String, DateTime>{};
  RealtimeChannel? _presenceChannel;
  Timer? _heartbeat;
  var _presenceBound = false;

  @override
  Future<List<ChatSummary>> listConversations() {
    return _conversations.remember(
      () => _guard(() async {
        final me = _requireUser();
        final rows = await _inboxRows();
        final names = await _namesFor(rows, me);
        await _attachPreviews(rows, names);
        final summaries = [
          for (final row in rows) _summary(row, me, names),
        ].whereType<ChatSummary>().toList();
        summaries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        return summaries;
      }),
    );
  }

  @override
  Future<ChatSummary> fetchConversation(String id) {
    return _guard(() async {
      final me = _requireUser();
      final row = await _conversationRow(id);
      if (row == null) throw const ChatFailure('conversation_not_found');
      final names = await _namesFor([row], me);
      final summary = _summary(row, me, names);
      if (summary == null) throw const ChatFailure('conversation_not_found');
      return summary;
    });
  }

  @override
  Future<List<ChatMessage>> fetchMessages(
    String conversationId, {
    DateTime? before,
    String? beforeId,
    int limit = 40,
  }) {
    return _guard(() async {
      final me = _requireUser();
      if (before == null) await markConversationRead(conversationId);
      final size = limit.clamp(1, 80);
      var query = _client
          .from('messages')
          .select(_messageColumns)
          .eq('conversation_id', conversationId);
      if (before != null && beforeId != null) {
        final stamp = '"${before.toUtc().toIso8601String()}"';
        final safeId = beforeId.replaceAll(RegExp(r'[^0-9a-fA-F-]'), '');
        query = query.or(
          'created_at.lt.$stamp,and(created_at.eq.$stamp,id.lt.$safeId)',
        );
      }
      final raw = await query
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .limit(size);
      final messages = [
        for (final row in chatRows(raw))
          ?parseChatMessage(row, currentUserId: me),
      ];
      return messages.reversed.toList();
    });
  }

  @override
  Future<String> startListingChat(String listingId) {
    return _guard(() async {
      _requireUser();
      final row = await _client.rpc(
        'start_conversation',
        params: {'p_listing_id': listingId},
      );
      final id = _conversationId(row);
      if (id == null) throw const ChatFailure('conversation_not_found');
      return id;
    });
  }

  @override
  Future<String> startDirectChat({String? userId, String? companyId}) {
    return _guard(() async {
      final me = _requireUser();
      final user = userId?.trim() ?? '';
      final company = companyId?.trim() ?? '';
      if ((user.isEmpty && company.isEmpty) ||
          (user.isNotEmpty && company.isNotEmpty) ||
          user == me) {
        throw const ChatFailure('cannot_message_self');
      }
      final row = await _client.rpc(
        'start_direct_conversation',
        params: {
          'p_user_id': user.isEmpty ? null : user,
          'p_company_id': company.isEmpty ? null : company,
        },
      );
      final id = _conversationId(row);
      if (id == null) throw const ChatFailure('conversation_not_found');
      return id;
    });
  }

  @override
  Future<String?> supportRecipientId() {
    return _guard(() async {
      final raw = await _client.rpc('support_recipient_id');
      if (raw is String && raw.isNotEmpty) return raw;
      return null;
    });
  }

  @override
  Future<void> ensureSupportWelcome(String conversationId) {
    return _guard(() async {
      _requireUser();
      await _client.rpc(
        'ensure_support_welcome',
        params: {'p_conversation_id': conversationId},
      );
    });
  }

  @override
  Future<ChatMessage> closeSupportConversation(String conversationId) {
    return _guard(() async {
      final me = _requireUser();
      final raw = await _client.rpc(
        'close_support_conversation',
        params: {'p_conversation_id': conversationId},
      );
      final message = parseChatMessage(chatMap(raw) ?? {}, currentUserId: me);
      if (message == null) throw const ChatFailure('support_close_failed');
      return message;
    });
  }

  @override
  Future<String> startSupportChat() {
    return _guard(() async {
      _requireUser();
      final row = await _client.rpc('start_support_conversation');
      final id = _conversationId(row);
      if (id == null) throw const ChatFailure('conversation_not_found');
      return id;
    });
  }

  @override
  Future<String> adminStartChat(String userId) {
    return _guard(() async {
      _requireUser();
      final user = userId.trim();
      if (user.isEmpty) throw const ChatFailure('user_not_available');
      final row = await _client.rpc(
        'admin_start_direct_conversation',
        params: {'p_user_id': user},
      );
      final id = _conversationId(row);
      if (id == null) throw const ChatFailure('conversation_not_found');
      return id;
    });
  }

  @override
  Future<List<ChatPerson>> searchUsers(String query) {
    return _guard(() async {
      final me = _requireUser();
      final safe = query.trim().replaceAll(RegExp(r'[%_\\]'), '');
      if (safe.isEmpty) return const [];
      final raw = await _client
          .from('profiles')
          .select('id, display_name')
          .ilike('display_name', '%$safe%')
          .limit(20);
      return [
        for (final row in chatRows(raw))
          if (chatText(row['id']).isNotEmpty &&
              chatText(row['id']) != me &&
              chatText(row['display_name']).isNotEmpty)
            ChatPerson(
              id: chatText(row['id']),
              name: chatText(row['display_name']),
            ),
      ];
    });
  }

  @override
  Future<ChatMessage> sendText({
    required String conversationId,
    required String body,
    String? clientMessageId,
  }) {
    return _guard(() async {
      final me = _requireUser();
      final text = body.trim();
      if (text.isEmpty || text.length > 4000) {
        throw const ChatFailure('invalid_message');
      }
      final payload = <String, Object?>{
        'conversation_id': conversationId,
        'kind': 'text',
        'body': text,
        if (clientMessageId != null && clientMessageId.isNotEmpty)
          'client_message_id': clientMessageId,
      };
      try {
        final row = await _client
            .from('messages')
            .insert(payload)
            .select(_messageColumns)
            .single();
        final message = parseChatMessage(row, currentUserId: me);
        if (message == null) throw const ChatFailure('invalid_message');
        return message;
      } on PostgrestException catch (error) {
        if (error.code != '23505' ||
            clientMessageId == null ||
            clientMessageId.isEmpty) {
          rethrow;
        }
        final existing = await _client
            .from('messages')
            .select(_messageColumns)
            .eq('conversation_id', conversationId)
            .eq('client_message_id', clientMessageId)
            .maybeSingle();
        final message = existing == null
            ? null
            : parseChatMessage(existing, currentUserId: me);
        if (message == null) rethrow;
        return message;
      }
    });
  }

  @override
  Future<void> markConversationRead(String conversationId) {
    return _guard(() async {
      _requireUser();
      await _client.rpc(
        'mark_conversation_read',
        params: {'p_conversation_id': conversationId},
      );
      unawaited(_notifyReceipts(conversationId));
    });
  }

  @override
  Future<void> markConversationDelivered(String conversationId) {
    return _guard(() async {
      _requireUser();
      await _client.rpc(
        'mark_conversation_delivered',
        params: {'p_conversation_id': conversationId},
      );
      unawaited(_notifyReceipts(conversationId));
    });
  }

  @override
  Future<void> deleteConversation(String conversationId) {
    return _guard(() async {
      _requireUser();
      final summary = await fetchConversation(conversationId);
      final supportId = await supportRecipientId();
      if (isLiveSupportConversation(summary, supportId)) {
        throw const ChatFailure('support_conversation_permanent');
      }
      await _client.rpc(
        'delete_conversation_for_me',
        params: {'p_conversation_id': conversationId},
      );
    });
  }

  @override
  Future<void> blockUser(String userId) {
    return _guard(() async {
      final me = _requireUser();
      if (userId.trim().isEmpty || userId == me) {
        throw const ChatFailure('cannot_block_self');
      }
      await _client.rpc('block_user', params: {'p_blocked_id': userId});
    });
  }

  @override
  Future<void> unblockUser(String userId) {
    return _guard(() async {
      _requireUser();
      await _client.from('user_blocks').delete().eq('blocked_id', userId);
    });
  }

  @override
  Future<bool> isBlocked(String userId) {
    return _guard(() async {
      final state = await blockState(userId);
      return state.blockedByMe;
    });
  }

  @override
  Future<BlockState> blockState(String userId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'conversation_block_state',
        params: {'p_user_id': userId},
      );
      final row =
          chatMap(raw) ?? (chatRows(raw).isEmpty ? null : chatRows(raw).first);
      if (row == null) return const BlockState();
      return BlockState(
        blockedByMe: row['blocked_by_me'] == true,
        messagingClosed: row['messaging_closed'] == true,
      );
    });
  }

  @override
  Future<List<BlockedUser>> listBlockedUsers() {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc('list_blocked_users');
      return [
        for (final row in chatRows(raw))
          if (chatText(row['user_id']).isNotEmpty)
            BlockedUser(
              id: chatText(row['user_id']),
              name: chatText(row['display_name']),
              blockedAt: chatTime(row['blocked_at']),
            ),
      ];
    });
  }

  @override
  Future<ChatReceipt> fetchReceipts(String conversationId) {
    return _guard(() async {
      _requireUser();
      final raw = await _client.rpc(
        'get_conversation_receipts',
        params: {'p_conversation_id': conversationId},
      );
      DateTime? delivered;
      DateTime? read;
      for (final row in chatRows(raw)) {
        final deliveredAt = _optionalTime(row['last_delivered_at']);
        final readAt = _optionalTime(row['last_read_at']);
        if (deliveredAt != null &&
            (delivered == null || deliveredAt.isAfter(delivered))) {
          delivered = deliveredAt;
        }
        if (readAt != null && (read == null || readAt.isAfter(read))) {
          read = readAt;
        }
      }
      return ChatReceipt(deliveredAt: delivered, readAt: read);
    });
  }

  @override
  Stream<ChatReceipt> watchReceipts(String conversationId) {
    final hub = _receiptHub(conversationId);
    final controller = StreamController<ChatReceipt>();
    hub.controllers.add(controller);
    controller.onCancel = () {
      hub.controllers.remove(controller);
      if (hub.controllers.isNotEmpty) return;
      final current = _receiptHubs.remove(conversationId);
      if (current != null) _client.removeChannel(current.channel);
    };
    return controller.stream;
  }

  @override
  Stream<ChatMessage> watchMessages(String conversationId) {
    final me = _client.auth.currentUser?.id;
    final controller = StreamController<ChatMessage>();
    final channel = _client.channel('messages:$conversationId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            final message = parseChatMessage(
              payload.newRecord,
              currentUserId: me,
            );
            if (message != null && !controller.isClosed) {
              controller.add(message);
            }
          },
        )
        .subscribe();
    controller.onCancel = () {
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Stream<ChatMessage> watchInbox() {
    final me = _client.auth.currentUser?.id;
    final controller = StreamController<ChatMessage>();
    final channel = _client.channel('inbox:${me ?? 'signed-out'}');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final message = parseChatMessage(
              payload.newRecord,
              currentUserId: me,
            );
            if (message != null && !controller.isClosed) {
              controller.add(message);
            }
          },
        )
        .subscribe();
    controller.onCancel = () {
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Stream<bool> watchTyping(String conversationId) {
    final me = _client.auth.currentUser?.id;
    final controller = StreamController<bool>();
    final channel = _typingChannel(conversationId);
    channel.onBroadcast(
      event: 'typing',
      callback: (payload) {
        final nested = payload['payload'];
        final source = nested is Map ? chatMap(nested) ?? payload : payload;
        final from = chatText(source['user_id']);
        if (from.isEmpty || from == me || controller.isClosed) return;
        controller.add(source['active'] == true);
      },
    );
    controller.onCancel = () {
      if (!controller.hasListener) {
        channel.sendBroadcastMessage(
          event: 'typing',
          payload: {'user_id': me, 'active': false},
        );
      }
    };
    return controller.stream;
  }

  @override
  Future<void> setTyping({
    required String conversationId,
    required bool typing,
  }) async {
    final me = _client.auth.currentUser?.id;
    if (me == null) return;
    final channel = _typingChannel(conversationId);
    try {
      await channel.sendBroadcastMessage(
        event: 'typing',
        payload: {'user_id': me, 'active': typing},
      );
    } catch (_) {}
  }

  @override
  Future<Map<String, UserPresenceView>> presenceFor(List<String> userIds) {
    return _guard(() async {
      _requireUser();
      final ids = userIds.where((id) => id.isNotEmpty).take(100).toList();
      if (ids.isEmpty) return const {};
      final raw = await _client.rpc(
        'get_user_presence',
        params: {'p_user_ids': ids},
      );
      final now = DateTime.now().toUtc();
      final views = <String, UserPresenceView>{};
      for (final row in chatRows(raw)) {
        final id = chatText(row['user_id']);
        if (id.isEmpty) continue;
        final beat = _liveBeats[_presenceKey(id)];
        final allowedOnline = row['is_online'] != null;
        final live = presenceIsFresh(
          tracked: beat != null,
          beatAt: beat,
          now: now,
        );
        views[id] = UserPresenceView(
          online: allowedOnline && live,
          lastSeen: _optionalTime(row['last_seen_at']),
        );
      }
      return views;
    });
  }

  @override
  Stream<void> watchPresence() => _presenceEvents.stream;

  @override
  Future<void> setAppActive(bool active) async {
    final me = _client.auth.currentUser?.id;
    if (me == null) return;
    if (!active) {
      _heartbeat?.cancel();
      _heartbeat = null;
      try {
        await _presenceChannel?.untrack();
      } catch (_) {}
      try {
        await _client.rpc('update_presence', params: {'p_is_online': false});
      } catch (_) {}
      return;
    }
    _bindPresence(me);
    try {
      await _presenceChannel?.track({
        'user_id': me,
        'at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 15), (_) {
      _presenceChannel?.track({
        'user_id': me,
        'at': DateTime.now().toUtc().toIso8601String(),
      });
      _readPresence();
    });
    try {
      await _client.rpc('update_presence', params: {'p_is_online': true});
    } catch (_) {}
  }

  void _bindPresence(String me) {
    _presenceChannel ??= _client.channel(
      'presence:app',
      opts: RealtimeChannelConfig(key: me, enabled: true),
    );
    if (_presenceBound) return;
    _presenceBound = true;
    _presenceChannel!
        .onPresenceSync((_) => _readPresence())
        .onPresenceLeave((_) => _readPresence())
        .subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            _presenceChannel?.track({
              'user_id': me,
              'at': DateTime.now().toUtc().toIso8601String(),
            });
          }
          if (status == RealtimeSubscribeStatus.closed ||
              status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) {
            _liveBeats.clear();
            if (!_presenceEvents.isClosed) _presenceEvents.add(null);
          }
        });
  }

  void _readPresence() {
    final now = DateTime.now().toUtc();
    final me = _presenceKey(_client.auth.currentUser?.id ?? '');
    final seen = <String>{};
    for (final state in _presenceChannel?.presenceState() ?? const []) {
      final ids = <String>{
        if (state.key.trim().isNotEmpty) _presenceKey(state.key),
      };
      for (final presence in state.presences) {
        final id = chatText(presence.payload['user_id']);
        if (id.isNotEmpty) ids.add(_presenceKey(id));
      }
      for (final id in ids) {
        if (id.isEmpty || id == me) continue;
        seen.add(id);
        // Stamp our own clock. The other device's timestamp can sit slightly
        // in the future, which used to look offline on the simulator.
        _liveBeats[id] = now;
      }
    }
    _liveBeats.removeWhere((id, _) => !seen.contains(id));
    if (!_presenceEvents.isClosed) _presenceEvents.add(null);
  }

  String _presenceKey(String id) => id.trim().toLowerCase();

  /// Participant rows are readable only by their owner, so postgres changes
  /// cannot carry the other person's read time. The broadcast is only a
  /// signal to call [fetchReceipts], which applies the privacy rules.
  /// The listener is bound before subscribe, and the send waits until the
  /// channel has joined. A send made during subscribe is dropped.
  _ReceiptHub _receiptHub(String conversationId) {
    return _receiptHubs.putIfAbsent(conversationId, () {
      final ready = Completer<void>();
      final channel = _client.channel(
        'receipts:$conversationId',
        opts: const RealtimeChannelConfig(self: false),
      );
      final hub = _ReceiptHub(channel, ready);
      channel.onBroadcast(
        event: 'receipt',
        callback: (_) async {
          final current = _receiptHubs[conversationId];
          if (current == null || current.controllers.isEmpty) return;
          try {
            final receipt = await fetchReceipts(conversationId);
            for (final controller in [...current.controllers]) {
              if (!controller.isClosed) controller.add(receipt);
            }
          } catch (_) {}
        },
      );
      channel.subscribe((status, _) {
        if (status != RealtimeSubscribeStatus.subscribed) return;
        hub.joined = true;
        if (!ready.isCompleted) ready.complete();
      });
      return hub;
    });
  }

  Future<void> _notifyReceipts(String conversationId) async {
    final me = _client.auth.currentUser?.id;
    if (me == null) return;
    final hub = _receiptHub(conversationId);
    try {
      await hub.ready.future.timeout(const Duration(seconds: 4));
    } catch (_) {}
    if (!_receiptHubs.containsValue(hub) || !hub.joined) return;
    try {
      await hub.channel.sendBroadcastMessage(
        event: 'receipt',
        payload: {'user_id': me},
      );
    } catch (_) {}
  }

  RealtimeChannel _typingChannel(String conversationId) {
    return _typingChannels.putIfAbsent(conversationId, () {
      final channel = _client.channel(
        'typing:$conversationId',
        opts: const RealtimeChannelConfig(self: false),
      );
      channel.subscribe();
      return channel;
    });
  }

  Future<List<Map<String, dynamic>>> _inboxRows() async {
    try {
      final raw = await _client.rpc(
        'list_my_conversations',
        params: {'p_limit': 50},
      );
      return [
        for (final row in chatRows(raw))
          {...row, 'id': row['conversation_id'] ?? row['id']},
      ];
    } catch (_) {
      final raw = await _client
          .from('conversations')
          .select(
            'id, listing_id, buyer_id, seller_id, company_id, last_message_at, created_at',
          );
      return chatRows(raw);
    }
  }

  Future<Map<String, String>> _namesFor(
    List<Map<String, dynamic>> rows,
    String me,
  ) async {
    final userIds = <String>{};
    final companyIds = <String>{};
    for (final row in rows) {
      final company = chatText(row['company_id']);
      if (company.isNotEmpty) companyIds.add(company);
      for (final key in ['buyer_id', 'seller_id']) {
        final id = chatText(row[key]);
        if (id.isNotEmpty && id != me) userIds.add(id);
      }
    }
    final names = <String, String>{};
    if (userIds.isNotEmpty) {
      final raw = await _client
          .from('profiles')
          .select('id, display_name, avatar_path, is_verified')
          .inFilter('id', userIds.toList());
      for (final row in chatRows(raw)) {
        final id = chatText(row['id']);
        names[id] = chatText(row['display_name']);
        if (row['is_verified'] == true) names['verified:$id'] = '1';
        final path = chatText(row['avatar_path']);
        if (path.isNotEmpty) {
          names['avatar:$id'] = _client.storage
              .from('avatars')
              .getPublicUrl(path);
        }
      }
    }
    if (companyIds.isNotEmpty) {
      final raw = await _client
          .from('companies')
          .select('id, name_en, name_ar, is_verified')
          .inFilter('id', companyIds.toList());
      for (final row in chatRows(raw)) {
        final english = chatText(row['name_en']);
        final arabic = chatText(row['name_ar']);
        final id = chatText(row['id']);
        names['company:$id'] = english.isNotEmpty ? english : arabic;
        if (row['is_verified'] == true) names['verified:company:$id'] = '1';
      }
    }
    return names;
  }

  Future<void> _attachPreviews(
    List<Map<String, dynamic>> rows,
    Map<String, String> names,
  ) async {
    final ids = [
      for (final row in rows)
        if (chatText(row['id']).isNotEmpty) chatText(row['id']),
    ];
    if (ids.isEmpty) return;
    try {
      final raw = await _client
          .from('messages')
          .select('conversation_id, body, kind')
          .inFilter('conversation_id', ids)
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false)
          .limit(200);
      for (final row in chatRows(raw)) {
        final id = chatText(row['conversation_id']);
        final key = 'preview:$id';
        if (id.isEmpty || names.containsKey(key)) continue;
        final body = chatText(row['body']);
        names[key] = body.isNotEmpty ? body : chatText(row['kind']);
      }
    } catch (_) {}
  }

  ChatSummary? _summary(
    Map<String, dynamic> row,
    String me,
    Map<String, String> names,
  ) {
    final id = chatText(row['id']);
    if (id.isEmpty) return null;
    final companyId = chatText(row['company_id']);
    final buyerId = chatText(row['buyer_id']);
    final sellerId = chatText(row['seller_id']);
    final peerId = buyerId == me ? sellerId : buyerId;
    final title = companyId.isNotEmpty
        ? (names['company:$companyId'] ?? '')
        : (names[peerId] ?? '');
    final listingId = chatText(row['listing_id']);
    final updated = row['last_message_at'] == null && row['created_at'] == null
        ? DateTime.fromMillisecondsSinceEpoch(0)
        : chatTime(row['last_message_at'] ?? row['created_at']);
    final unread = row['unread_count'];
    final unreadCount = unread is int
        ? unread
        : int.tryParse('${unread ?? ''}') ?? 0;
    final personId = companyId.isNotEmpty || peerId.isEmpty ? null : peerId;
    return ChatSummary(
      id: id,
      title: title,
      updatedAt: updated,
      listingId: listingId.isEmpty ? null : listingId,
      unreadCount: unreadCount,
      peerId: personId,
      blockUserId: peerId.isEmpty ? null : peerId,
      avatarUrl: personId == null ? null : names['avatar:$personId'],
      preview: names['preview:$id'] ?? '',
      peerVerified: companyId.isNotEmpty
          ? names['verified:company:$companyId'] == '1'
          : names['verified:$peerId'] == '1',
      peerCompany: companyId.isNotEmpty,
      companyId: companyId.isEmpty ? null : companyId,
      supportStatus: _supportStatus(row['support_status']),
      supportClosedAt: _optionalTime(row['support_closed_at']),
      supportClosedBy: chatText(row['support_closed_by']).isEmpty
          ? null
          : chatText(row['support_closed_by']),
    );
  }

  String? _supportStatus(Object? value) {
    final status = chatText(value);
    if (status == 'open' || status == 'resolved') return status;
    return null;
  }

  Future<Map<String, dynamic>?> _conversationRow(String id) async {
    const base =
        'id, listing_id, buyer_id, seller_id, company_id, last_message_at, created_at';
    const extended =
        '$base, support_status, support_closed_at, support_closed_by';
    try {
      return await _client
          .from('conversations')
          .select(extended)
          .eq('id', id)
          .maybeSingle();
    } catch (error) {
      final text = '$error';
      if (!text.contains('support_status') && !text.contains('42703')) {
        rethrow;
      }
      return _client
          .from('conversations')
          .select(base)
          .eq('id', id)
          .maybeSingle();
    }
  }

  String? _conversationId(Object? row) {
    final map = chatMap(row);
    final id = chatText(map?['id']);
    return id.isEmpty ? null : id;
  }

  DateTime? _optionalTime(Object? value) {
    if (value == null) return null;
    final parsed = chatTime(value);
    if (parsed.millisecondsSinceEpoch == 0) return null;
    return parsed;
  }

  String _requireUser() {
    final id = _client.auth.currentUser?.id;
    if (id == null || id.isEmpty) throw const ChatFailure('not_authenticated');
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ChatFailure {
      rethrow;
    } catch (error) {
      throw ChatFailure(error.toString());
    }
  }
}

class _ReceiptHub {
  _ReceiptHub(this.channel, this.ready);

  final RealtimeChannel channel;
  final Completer<void> ready;
  final controllers = <StreamController<ChatReceipt>>[];
  var joined = false;
}
