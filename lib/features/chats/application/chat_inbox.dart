import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../auth/application/auth_controller.dart';
import '../data/chat_repository.dart';
import '../domain/chat_models.dart';

/// Shared unread counts for every chats surface.
///
/// Opening a thread clears its badge immediately. A message that arrives
/// while that thread is on screen is marked read. A message that arrives
/// anywhere else increases the badge. Counts restart from the server.
class ChatInbox extends ChangeNotifier {
  ChatInbox(this._chat, this._auth) {
    _auth.addListener(_onAuth);
    _onAuth();
  }

  final ChatRepository _chat;
  final AuthController _auth;
  StreamSubscription<ChatMessage>? _inbox;
  List<ChatSummary> conversations = const [];
  String? openId;
  Object? failure;
  var loaded = false;
  var _foreground = true;
  var _serial = 0;
  String? _userId;
  final _read = <String>{};

  int get unreadTotal =>
      conversations.fold(0, (sum, item) => sum + item.unreadCount);

  void _onAuth() {
    final next = _auth.isSignedIn ? _auth.account?.id : null;
    if (next == _userId) return;
    _userId = next;
    _inbox?.cancel();
    _inbox = null;
    _read.clear();
    openId = null;
    failure = null;
    if (next == null) {
      conversations = const [];
      loaded = true;
      notifyListeners();
      return;
    }
    _inbox = _chat.watchInbox().listen(_onMessage, onError: (_) {});
    refresh();
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    final id = openId;
    if (foreground && id != null) conversationOpened(id);
  }

  /// The thread is on screen, so its messages are read.
  void conversationOpened(String id) {
    openId = id;
    if (!_foreground) return;
    _read.add(id);
    _zero(id);
    notifyListeners();
    _chat.markConversationRead(id).ignore();
  }

  void conversationClosed(String id) {
    if (openId == id) openId = null;
  }

  /// Removes the thread from this inbox only. A failed call puts it back.
  Future<bool> deleteConversation(String id) async {
    ChatSummary? target;
    for (final item in conversations) {
      if (item.id == id) target = item;
    }
    if (target != null) {
      try {
        final supportId = await _chat.supportRecipientId();
        if (isLiveSupportConversation(target, supportId)) return false;
      } catch (_) {}
    }
    final previous = conversations;
    final wasOpen = openId == id;
    conversations = [
      for (final item in conversations)
        if (item.id != id) item,
    ];
    _read.remove(id);
    if (wasOpen) openId = null;
    _serial++;
    loaded = true;
    notifyListeners();
    try {
      await _chat.deleteConversation(id);
      conversations = [
        for (final item in conversations)
          if (item.id != id) item,
      ];
      _serial++;
      notifyListeners();
      return true;
    } catch (error) {
      conversations = previous;
      if (wasOpen) openId = id;
      failure = error;
      notifyListeners();
      return false;
    }
  }

  Future<void> refresh() async {
    if (!_auth.isSignedIn) return;
    final serial = ++_serial;
    try {
      final rows = await _chat.listConversations();
      if (serial != _serial) return;
      conversations = [
        for (final row in rows)
          if (_read.contains(row.id)) row.copyWith(unreadCount: 0) else row,
      ];
      failure = null;
      loaded = true;
    } catch (error) {
      if (serial != _serial) return;
      failure = error;
      loaded = true;
    }
    notifyListeners();
  }

  /// Puts the sender's thread at the top before the other person replies.
  void noteOutgoing({
    required String conversationId,
    required String preview,
    required DateTime at,
    String? title,
  }) {
    if (conversationId.isEmpty || preview.trim().isEmpty) return;
    _place(
      conversationId,
      preview: preview,
      at: at,
      title: title,
      unreadDelta: 0,
    );
    final stored = conversations.where((item) => item.id == conversationId);
    if (stored.isEmpty || stored.first.title.isEmpty) {
      unawaited(_fillTitle(conversationId));
    }
    notifyListeners();
  }

  void _onMessage(ChatMessage message) {
    final me = _auth.account?.id;
    final mine = message.mine || (me != null && message.senderId == me);
    final id = message.conversationId;
    if (id == null || id.isEmpty) return;
    if (mine) {
      if (message.status == ChatSendStatus.failed) return;
      _place(id, preview: message.body, at: message.createdAt, unreadDelta: 0);
      notifyListeners();
      return;
    }
    if (id == openId && _foreground) {
      _read.add(id);
      _zero(id);
      notifyListeners();
      _chat.markConversationRead(id).ignore();
      return;
    }
    _read.remove(id);
    _serial++;
    _place(id, preview: message.body, at: message.createdAt, unreadDelta: 1);
    if (!conversations.any((item) => item.id == id && item.title.isNotEmpty)) {
      unawaited(_fillTitle(id));
    }
    loaded = true;
    notifyListeners();
    _chat.markConversationDelivered(id).ignore();
  }

  void _place(
    String id, {
    required String preview,
    required DateTime at,
    String? title,
    required int unreadDelta,
  }) {
    _serial++;
    final index = conversations.indexWhere((item) => item.id == id);
    if (index < 0) {
      conversations = [
        ChatSummary(
          id: id,
          title: title ?? '',
          updatedAt: at,
          preview: preview,
          unreadCount: unreadDelta,
        ),
        ...conversations,
      ];
    } else {
      final current = conversations[index];
      conversations = [
        for (final item in conversations)
          if (item.id == id)
            item.copyWith(
              unreadCount: current.unreadCount + unreadDelta,
              preview: preview.isEmpty ? item.preview : preview,
              updatedAt: at,
            )
          else
            item,
      ];
    }
    conversations = [...conversations]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    loaded = true;
  }

  Future<void> _fillTitle(String id) async {
    try {
      final summary = await _chat.fetchConversation(id);
      final index = conversations.indexWhere((item) => item.id == id);
      if (index < 0) return;
      final current = conversations[index];
      conversations = [
        for (final item in conversations)
          if (item.id == id)
            ChatSummary(
              id: summary.id,
              title: summary.title.isEmpty ? current.title : summary.title,
              updatedAt: current.updatedAt,
              listingId: summary.listingId,
              unreadCount: current.unreadCount,
              peerId: summary.peerId,
              blockUserId: summary.blockUserId,
              preview: current.preview,
              avatarUrl: summary.avatarUrl,
              peerVerified: summary.peerVerified,
              peerCompany: summary.peerCompany,
              companyId: summary.companyId,
              supportStatus: summary.supportStatus,
              supportClosedAt: summary.supportClosedAt,
              supportClosedBy: summary.supportClosedBy,
            )
          else
            item,
      ];
      notifyListeners();
    } catch (_) {}
  }

  void _zero(String id) {
    conversations = [
      for (final item in conversations)
        if (item.id == id) item.copyWith(unreadCount: 0) else item,
    ];
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    _inbox?.cancel();
    super.dispose();
  }
}

class ChatInboxScope extends InheritedNotifier<ChatInbox> {
  const ChatInboxScope({
    super.key,
    required ChatInbox inbox,
    required super.child,
  }) : super(notifier: inbox);

  static ChatInbox of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ChatInboxScope>();
    assert(scope != null, 'ChatInboxScope is missing');
    return scope!.notifier!;
  }
}
