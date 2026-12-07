import 'dart:async';

import 'package:foursale_pro/features/chats/data/chat_repository.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/features/chats/presentation/live_support_prompts.dart';

/// In-memory chats. A second open for the same person returns the same id.
class ScriptedChatRepository implements ChatRepository {
  ScriptedChatRepository({
    this.selfId,
    List<ChatSummary>? conversations,
    Map<String, List<ChatMessage>>? messages,
    List<ChatPerson>? people,
    this.receipt = const ChatReceipt(),
    Map<String, UserPresenceView>? presence,
    Set<String>? blockedIds,
    Set<String>? blockedBy,
    this.failBlocks = false,
  }) : conversations = [...?conversations],
       messages = {
         for (final entry in (messages ?? {}).entries)
           entry.key: [...entry.value],
       },
       people = [...?people],
       presence = {...?presence},
       blockedIds = {...?blockedIds},
       blockedBy = {...?blockedBy};

  final String? selfId;
  final List<ChatSummary> conversations;
  final Map<String, List<ChatMessage>> messages;
  final List<ChatPerson> people;
  final Map<String, UserPresenceView> presence;
  final Set<String> blockedIds;
  final Set<String> blockedBy;
  final bool failBlocks;
  final blockAttempts = <String>[];
  ChatReceipt receipt;
  final startedDirect = <({String? userId, String? companyId})>[];
  final startedListings = <String>[];
  final readIds = <String>[];
  final deliveredIds = <String>[];
  final deletedIds = <String>[];
  final typing = <String, bool>{};
  var appActive = false;
  final controllers = <String, StreamController<ChatMessage>>{};
  final receiptControllers = <String, StreamController<ChatReceipt>>{};
  final typingControllers = <String, StreamController<bool>>{};
  final inboxController = StreamController<ChatMessage>.broadcast();
  final presenceController = StreamController<void>.broadcast();

  @override
  Future<List<ChatSummary>> listConversations() async {
    final copy = [...conversations];
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }

  @override
  Future<ChatSummary> fetchConversation(String id) async {
    for (final item in conversations) {
      if (item.id == id) return item;
    }
    throw const ChatFailure('conversation_not_found');
  }

  @override
  Future<List<ChatMessage>> fetchMessages(
    String conversationId, {
    DateTime? before,
    String? beforeId,
    int limit = 40,
  }) async {
    final rows = [...?messages[conversationId]];
    if (before == null) return rows;
    return [
      for (final message in rows)
        if (message.createdAt.isBefore(before)) message,
    ];
  }

  Duration startListingDelay = Duration.zero;

  @override
  Future<String> startListingChat(String listingId) async {
    final delay = startListingDelay;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    startedListings.add(listingId);
    return _open('listing-$listingId', 'Listing', listingId: listingId);
  }

  @override
  Future<String> startDirectChat({String? userId, String? companyId}) async {
    final user = userId?.trim() ?? '';
    final company = companyId?.trim() ?? '';
    if ((user.isEmpty && company.isEmpty) ||
        (user.isNotEmpty && company.isNotEmpty) ||
        (user.isNotEmpty && user == selfId)) {
      throw const ChatFailure('cannot_message_self');
    }
    if (user.isNotEmpty &&
        (blockedIds.contains(user) || blockedBy.contains(user))) {
      throw const ChatFailure('user_blocked');
    }
    startedDirect.add((
      userId: user.isEmpty ? null : user,
      companyId: company.isEmpty ? null : company,
    ));
    final id = user.isNotEmpty ? 'direct-$user' : 'company-$company';
    return _open(id, user.isNotEmpty ? 'Noura' : 'Company');
  }

  final supportStarts = <int>[];
  String? supportError;

  @override
  Future<String> startSupportChat() async {
    supportStarts.add(supportStarts.length + 1);
    final error = supportError;
    if (error != null) throw ChatFailure(error);
    return _open('support-official', 'السور | ALSOOR');
  }

  final closedSupport = <String>[];

  @override
  Future<ChatMessage> closeSupportConversation(String conversationId) async {
    if (selfId == null || selfId != supportId) {
      throw const ChatFailure('support_close_forbidden');
    }
    final index = conversations.indexWhere((item) => item.id == conversationId);
    if (index < 0) throw const ChatFailure('conversation_not_found');
    final current = conversations[index];
    if (current.supportResolved) {
      throw const ChatFailure('support_conversation_resolved');
    }
    if (current.peerId == null || current.listingId != null) {
      throw const ChatFailure('conversation_not_found');
    }
    conversations[index] = ChatSummary(
      id: current.id,
      title: current.title,
      updatedAt: DateTime.utc(2026, 11, 13, 12),
      listingId: current.listingId,
      unreadCount: current.unreadCount,
      peerId: current.peerId,
      blockUserId: current.blockUserId,
      preview: current.preview,
      avatarUrl: current.avatarUrl,
      peerVerified: current.peerVerified,
      peerCompany: current.peerCompany,
      companyId: current.companyId,
      supportStatus: 'resolved',
      supportClosedAt: DateTime.utc(2026, 11, 13, 12),
      supportClosedBy: selfId,
    );
    final message = ChatMessage(
      id: 'resolved-$conversationId',
      senderId: null,
      body: liveSupportResolvedNotice,
      createdAt: DateTime.utc(2026, 11, 13, 12),
      mine: false,
      kind: 'system',
      conversationId: conversationId,
    );
    messages.putIfAbsent(conversationId, () => []).add(message);
    closedSupport.add(conversationId);
    controllers[conversationId]?.add(message);
    return message;
  }

  final adminStarts = <String>[];

  @override
  Future<String> adminStartChat(String userId) async {
    final user = userId.trim();
    if (user.isEmpty || user == selfId) {
      throw const ChatFailure('cannot_message_self');
    }
    adminStarts.add(user);
    return _open('admin-$user', 'Member');
  }

  @override
  Future<List<ChatPerson>> searchUsers(String query) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    return [
      for (final person in people)
        if (person.id != selfId && person.name.toLowerCase().contains(needle))
          person,
    ];
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    readIds.add(conversationId);
    final index = conversations.indexWhere((item) => item.id == conversationId);
    if (index >= 0) {
      conversations[index] = conversations[index].copyWith(unreadCount: 0);
    }
  }

  @override
  Future<void> markConversationDelivered(String conversationId) async {
    if (readIds.contains(conversationId)) return;
    deliveredIds.add(conversationId);
  }

  @override
  Future<void> deleteConversation(String id) async {
    deletedIds.add(id);
    conversations.removeWhere((item) => item.id == id);
    messages.remove(id);
  }

  @override
  Future<void> blockUser(String userId) async {
    blockAttempts.add(userId);
    if (failBlocks) throw const ChatFailure('block_failed');
    if (userId == selfId) throw const ChatFailure('cannot_block_self');
    blockedIds.add(userId);
  }

  @override
  Future<void> unblockUser(String userId) async {
    if (failBlocks) throw const ChatFailure('block_failed');
    blockedIds.remove(userId);
  }

  @override
  Future<bool> isBlocked(String userId) async => blockedIds.contains(userId);

  @override
  Future<BlockState> blockState(String userId) async {
    final mine = blockedIds.contains(userId);
    return BlockState(
      blockedByMe: mine,
      messagingClosed: mine || blockedBy.contains(userId),
    );
  }

  @override
  Future<List<BlockedUser>> listBlockedUsers() async {
    final peopleById = {for (final person in people) person.id: person.name};
    return [
      for (final id in blockedIds)
        BlockedUser(
          id: id,
          name: peopleById[id] ?? id,
          blockedAt: DateTime.utc(2026, 11, 9),
        ),
    ];
  }

  @override
  Future<ChatReceipt> fetchReceipts(String conversationId) async => receipt;

  @override
  Stream<ChatReceipt> watchReceipts(String conversationId) {
    return receiptControllers
        .putIfAbsent(
          conversationId,
          () => StreamController<ChatReceipt>.broadcast(),
        )
        .stream;
  }

  var failNextSend = false;
  final Map<String, ChatMessage> sentByClient = {};

  @override
  Future<ChatMessage> sendText({
    required String conversationId,
    required String body,
    String? clientMessageId,
  }) async {
    final text = body.trim();
    if (text.isEmpty || text.length > 4000) {
      throw const ChatFailure('invalid_message');
    }
    for (final item in conversations) {
      if (item.id == conversationId && item.supportResolved) {
        throw const ChatFailure('support_conversation_resolved');
      }
    }
    if (failNextSend) {
      failNextSend = false;
      throw const ChatFailure('send_failed');
    }
    final existing = clientMessageId == null
        ? null
        : sentByClient[clientMessageId];
    if (existing != null) return existing;
    String? peer;
    for (final item in conversations) {
      if (item.id == conversationId) {
        peer = item.blockUserId ?? item.peerId;
        break;
      }
    }
    if (peer != null &&
        (blockedIds.contains(peer) || blockedBy.contains(peer))) {
      throw const ChatFailure('user_blocked');
    }
    final message = ChatMessage(
      id: 'message-${messages[conversationId]?.length ?? 0}-$text',
      senderId: selfId,
      body: text,
      createdAt: DateTime.utc(2026, 1, 2, 3, 4),
      mine: true,
      conversationId: conversationId,
      clientMessageId: clientMessageId,
    );
    if (clientMessageId != null) sentByClient[clientMessageId] = message;
    messages.putIfAbsent(conversationId, () => []).add(message);
    final next = [
      for (final item in conversations)
        if (item.id == conversationId)
          item.copyWith(
            preview: text,
            updatedAt: message.createdAt,
            unreadCount: 0,
          )
        else
          item,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    conversations
      ..clear()
      ..addAll(next);
    controllers[conversationId]?.add(message);
    if (!inboxController.isClosed) inboxController.add(message);
    return message;
  }

  @override
  Stream<ChatMessage> watchMessages(String conversationId) {
    return controllers
        .putIfAbsent(
          conversationId,
          () => StreamController<ChatMessage>.broadcast(),
        )
        .stream;
  }

  @override
  Stream<ChatMessage> watchInbox() => inboxController.stream;

  @override
  Stream<bool> watchTyping(String conversationId) {
    return typingControllers
        .putIfAbsent(conversationId, () => StreamController<bool>.broadcast())
        .stream;
  }

  @override
  Future<void> setTyping({
    required String conversationId,
    required bool typing,
  }) async {
    this.typing[conversationId] = typing;
    typingControllers[conversationId]?.add(typing);
  }

  @override
  Future<Map<String, UserPresenceView>> presenceFor(
    List<String> userIds,
  ) async {
    return {
      for (final id in userIds)
        if (presence.containsKey(id)) id: presence[id]!,
    };
  }

  @override
  Stream<void> watchPresence() => presenceController.stream;

  @override
  Future<void> setAppActive(bool active) async {
    appActive = active;
  }

  String? supportId;

  @override
  Future<String?> supportRecipientId() async => supportId;

  final welcomed = <String>[];

  @override
  Future<void> ensureSupportWelcome(String conversationId) async {
    if (welcomed.contains(conversationId)) return;
    welcomed.add(conversationId);
  }

  String _open(String id, String title, {String? listingId}) {
    if (conversations.every((item) => item.id != id)) {
      conversations.insert(
        0,
        ChatSummary(
          id: id,
          title: title,
          updatedAt: DateTime.utc(2026, 1, 1),
          listingId: listingId,
        ),
      );
    }
    messages.putIfAbsent(id, () => []);
    return id;
  }
}
