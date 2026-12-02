import '../domain/chat_models.dart';

/// Conversations already stored in `conversations` and `messages`.
abstract interface class ChatRepository {
  Future<List<ChatSummary>> listConversations();

  Future<ChatSummary> fetchConversation(String id);

  /// Latest messages, oldest first. Pass [before] to load the previous page.
  Future<List<ChatMessage>> fetchMessages(
    String conversationId, {
    DateTime? before,
    String? beforeId,
    int limit = 40,
  });

  /// Opens the listing thread. Following is not required.
  Future<String> startListingChat(String listingId);

  /// Opens a direct thread with a user or an approved company.
  ///
  /// Exactly one of [userId] and [companyId] is set. A second call for the
  /// same pair returns the existing conversation.
  Future<String> startDirectChat({String? userId, String? companyId});

  /// Opens the signed-in user's conversation with the designated support account.
  Future<String> startSupportChat();

  /// Closes the active support thread. Only the designated support account may call it.
  Future<ChatMessage> closeSupportConversation(String conversationId);

  /// An administrator opens or reuses a direct conversation with [userId].
  Future<String> adminStartChat(String userId);

  Future<List<ChatPerson>> searchUsers(String query);

  Future<ChatMessage> sendText({
    required String conversationId,
    required String body,
    String? clientMessageId,
  });

  /// Marks the open thread read. This is separate from delivery.
  Future<void> markConversationRead(String conversationId);

  /// Records that a message reached this device without opening the thread.
  Future<void> markConversationDelivered(String conversationId);

  /// Hides the thread for the signed-in user. The other person keeps it.
  Future<void> deleteConversation(String conversationId);

  /// Blocks [userId] for the signed-in user. A repeated call stays blocked.
  Future<void> blockUser(String userId);

  /// Removes only the signed-in user's block.
  Future<void> unblockUser(String userId);

  /// True when the signed-in user blocked [userId].
  Future<bool> isBlocked(String userId);

  /// Own block plus whether either person has closed messaging.
  Future<BlockState> blockState(String userId);

  /// People the signed-in user has blocked, newest first.
  Future<List<BlockedUser>> listBlockedUsers();

  Future<ChatReceipt> fetchReceipts(String conversationId);

  Stream<ChatReceipt> watchReceipts(String conversationId);

  Stream<ChatMessage> watchMessages(String conversationId);

  /// New messages in any visible conversation, used to refresh the inbox.
  Stream<ChatMessage> watchInbox();

  Stream<bool> watchTyping(String conversationId);

  Future<void> setTyping({
    required String conversationId,
    required bool typing,
  });

  Future<Map<String, UserPresenceView>> presenceFor(List<String> userIds);

  Stream<void> watchPresence();

  /// Foreground presence. Background and close clear it.
  Future<void> setAppActive(bool active);

  /// Official live-support account, when one is configured.
  Future<String?> supportRecipientId();

  /// Stores the welcome message once. A second call does not add another.
  Future<void> ensureSupportWelcome(String conversationId);
}

class UnavailableChatRepository implements ChatRepository {
  const UnavailableChatRepository();

  @override
  Future<List<ChatSummary>> listConversations() => _refuse();

  @override
  Future<ChatSummary> fetchConversation(String id) => _refuse();

  @override
  Future<List<ChatMessage>> fetchMessages(
    String conversationId, {
    DateTime? before,
    String? beforeId,
    int limit = 40,
  }) => _refuse();

  @override
  Future<String> startListingChat(String listingId) => _refuse();

  @override
  Future<String> startDirectChat({String? userId, String? companyId}) =>
      _refuse();

  @override
  Future<String> startSupportChat() => _refuse();

  @override
  Future<ChatMessage> closeSupportConversation(String conversationId) =>
      _refuse();

  @override
  Future<String> adminStartChat(String userId) => _refuse();

  @override
  Future<List<ChatPerson>> searchUsers(String query) => _refuse();

  @override
  Future<ChatMessage> sendText({
    required String conversationId,
    required String body,
    String? clientMessageId,
  }) => _refuse();

  @override
  Future<void> markConversationRead(String conversationId) => _refuse();

  @override
  Future<void> markConversationDelivered(String conversationId) => _refuse();

  @override
  Future<void> deleteConversation(String conversationId) => _refuse();

  @override
  Future<void> blockUser(String userId) => _refuse();

  @override
  Future<void> unblockUser(String userId) => _refuse();

  @override
  Future<bool> isBlocked(String userId) => _refuse();

  @override
  Future<BlockState> blockState(String userId) => _refuse();

  @override
  Future<List<BlockedUser>> listBlockedUsers() => _refuse();

  @override
  Future<ChatReceipt> fetchReceipts(String conversationId) => _refuse();

  @override
  Stream<ChatReceipt> watchReceipts(String conversationId) {
    return Stream<ChatReceipt>.error(const ChatFailure('not_configured'));
  }

  @override
  Stream<ChatMessage> watchMessages(String conversationId) {
    return Stream<ChatMessage>.error(const ChatFailure('not_configured'));
  }

  @override
  Stream<ChatMessage> watchInbox() {
    return Stream<ChatMessage>.error(const ChatFailure('not_configured'));
  }

  @override
  Stream<bool> watchTyping(String conversationId) {
    return Stream<bool>.error(const ChatFailure('not_configured'));
  }

  @override
  Future<void> setTyping({
    required String conversationId,
    required bool typing,
  }) => _refuse();

  @override
  Future<Map<String, UserPresenceView>> presenceFor(List<String> userIds) =>
      _refuse();

  @override
  Stream<void> watchPresence() {
    return Stream<void>.error(const ChatFailure('not_configured'));
  }

  @override
  Future<void> setAppActive(bool active) => _refuse();

  @override
  Future<String?> supportRecipientId() => _refuse();

  @override
  Future<void> ensureSupportWelcome(String conversationId) => _refuse();

  Future<T> _refuse<T>() async {
    throw const ChatFailure('not_configured');
  }
}
