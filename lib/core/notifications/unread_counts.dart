import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/account/data/account_repository.dart';
import '../../features/auth/application/auth_controller.dart';

/// Unread inbox totals for the signed-in user. Chat badges count only
/// `chat_message` rows so a support reply does not mark the Chats tab.
class UnreadCounts extends ChangeNotifier {
  UnreadCounts(this._repository, this._auth) {
    _auth.addListener(_onAuth);
    _onAuth();
  }

  final AccountRepository _repository;
  final AuthController _auth;
  StreamSubscription<void>? _changes;
  var notifications = 0;
  var chats = 0;

  Future<void> refresh() => _refresh();

  void _onAuth() {
    _changes?.cancel();
    _changes = null;
    if (!_auth.isSignedIn) {
      notifications = 0;
      chats = 0;
      notifyListeners();
      return;
    }
    _refresh();
    _changes = _repository.watchNotifications().listen((_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final rows = await _repository.fetchNotifications();
      notifications = rows.where((notice) => !notice.read).length;
      chats = rows
          .where((notice) => !notice.read && notice.type == 'chat_message')
          .length;
    } catch (_) {
      notifications = 0;
      chats = 0;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    _changes?.cancel();
    super.dispose();
  }
}
