/// Official live-support direct message: the support account, no listing, no company.
bool isLiveSupportConversation(ChatSummary item, String? supportId) {
  if (supportId == null || supportId.isEmpty) return false;
  if (item.peerId != supportId) return false;
  final listing = item.listingId;
  final company = item.companyId;
  if (listing != null && listing.isNotEmpty) return false;
  if (company != null && company.isNotEmpty) return false;
  return true;
}

/// The designated support account is looking at a user's direct support thread.
bool isSupportAgentThread(ChatSummary item, String? myId, String? supportId) {
  if (myId == null || myId.isEmpty || supportId == null || supportId.isEmpty) {
    return false;
  }
  if (myId != supportId) return false;
  final listing = item.listingId;
  final company = item.companyId;
  if (listing != null && listing.isNotEmpty) return false;
  if (company != null && company.isNotEmpty) return false;
  final peer = item.peerId;
  return peer != null && peer.isNotEmpty && peer != myId;
}

/// One conversation in the signed-in user's inbox.
class ChatSummary {
  const ChatSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
    this.listingId,
    this.unreadCount = 0,
    this.peerId,
    this.blockUserId,
    this.preview = '',
    this.avatarUrl,
    this.peerVerified = false,
    this.peerCompany = false,
    this.companyId,
    this.supportStatus,
    this.supportClosedAt,
    this.supportClosedBy,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final String? listingId;
  final int unreadCount;

  /// The other person in a direct chat. Company threads leave this empty.
  final String? peerId;

  /// Person who can be reported or blocked. Company threads use the owner.
  final String? blockUserId;
  final String preview;
  final String? avatarUrl;

  /// The other account's current verification badge. Company threads use the company.
  final bool peerVerified;

  /// True when the other party is a company, so the badge is the company seal.
  final bool peerCompany;

  final String? companyId;

  /// `open` or `resolved` on a live-support thread. Null until the migration is applied.
  final String? supportStatus;
  final DateTime? supportClosedAt;
  final String? supportClosedBy;

  bool get supportResolved => supportStatus == 'resolved';

  ChatSummary copyWith({
    int? unreadCount,
    String? preview,
    DateTime? updatedAt,
    String? avatarUrl,
  }) {
    return ChatSummary(
      id: id,
      title: title,
      updatedAt: updatedAt ?? this.updatedAt,
      listingId: listingId,
      unreadCount: unreadCount ?? this.unreadCount,
      peerId: peerId,
      blockUserId: blockUserId,
      preview: preview ?? this.preview,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      peerVerified: peerVerified,
      peerCompany: peerCompany,
      companyId: companyId,
      supportStatus: supportStatus,
      supportClosedAt: supportClosedAt,
      supportClosedBy: supportClosedBy,
    );
  }
}

/// A registered person who can be invited into a private chat.
class ChatPerson {
  const ChatPerson({required this.id, required this.name});

  final String id;
  final String name;
}

/// The other participant's delivery and read watermarks.
///
/// [readAt] stays null when either person has turned read receipts off.
class ChatReceipt {
  const ChatReceipt({this.deliveredAt, this.readAt});

  final DateTime? deliveredAt;
  final DateTime? readAt;
}

enum MessageReceipt { sent, delivered, read }

/// Sent, then delivered, then read. Delivery never counts as read.
MessageReceipt messageReceipt({
  required DateTime createdAt,
  DateTime? deliveredAt,
  DateTime? readAt,
}) {
  if (readAt != null && !readAt.isBefore(createdAt)) {
    return MessageReceipt.read;
  }
  if (deliveredAt != null && !deliveredAt.isBefore(createdAt)) {
    return MessageReceipt.delivered;
  }
  return MessageReceipt.sent;
}

/// Online while this device has seen the person inside [timeout].
///
/// A timestamp a few seconds ahead still counts. The other phone's clock is
/// not the same clock, and rejecting that small gap hid a live user.
bool presenceIsFresh({
  required bool tracked,
  required DateTime? beatAt,
  required DateTime now,
  Duration timeout = const Duration(seconds: 30),
  Duration clockSkew = const Duration(minutes: 2),
}) {
  if (!tracked || beatAt == null) return false;
  final age = now.difference(beatAt);
  if (age.isNegative) return age.abs() <= clockSkew;
  return age <= timeout;
}

/// Privacy-filtered presence. [online] is already false when hidden or stale.
class UserPresenceView {
  const UserPresenceView({required this.online, this.lastSeen});

  final bool online;
  final DateTime? lastSeen;
}

enum ChatSendStatus { pending, sent, failed }

/// A text message, or a short label for an attachment the server already stores.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    required this.createdAt,
    required this.mine,
    this.kind = 'text',
    this.conversationId,
    this.clientMessageId,
    this.status = ChatSendStatus.sent,
  });

  final String id;
  final String? senderId;
  final String body;
  final DateTime createdAt;
  final bool mine;
  final String kind;
  final String? conversationId;

  /// Stable id sent with the insert so a retry cannot create a second row.
  final String? clientMessageId;
  final ChatSendStatus status;

  ChatMessage copyWith({
    String? id,
    DateTime? createdAt,
    ChatSendStatus? status,
    String? clientMessageId,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      senderId: senderId,
      body: body,
      createdAt: createdAt ?? this.createdAt,
      mine: mine,
      kind: kind,
      conversationId: conversationId,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      status: status ?? this.status,
    );
  }

  String display(String attachmentLabel) {
    if (kind.isEmpty || kind == 'text') return body;
    return body.isEmpty ? attachmentLabel : body;
  }
}

/// Whether the signed-in user blocked [blockedByMe], and whether either
/// person currently has a block that closes messaging.
class BlockState {
  const BlockState({this.blockedByMe = false, this.messagingClosed = false});

  final bool blockedByMe;
  final bool messagingClosed;
}

/// A person the signed-in user has blocked.
class BlockedUser {
  const BlockedUser({
    required this.id,
    required this.name,
    required this.blockedAt,
  });

  final String id;
  final String name;
  final DateTime blockedAt;
}

class ChatFailure implements Exception {
  const ChatFailure(this.message);

  final String message;

  bool get unavailable {
    final text = message.toLowerCase();
    return text.contains('seller_chat_disabled') ||
        text.contains('cannot_message_own_listing') ||
        text.contains('cannot_message_self') ||
        text.contains('user_blocked') ||
        text.contains('user_not_available') ||
        text.contains('company_not_available');
  }

  @override
  String toString() => message;
}
