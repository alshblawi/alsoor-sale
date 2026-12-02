import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One listing the current person opened.
class ViewedListing {
  const ViewedListing({required this.id, required this.viewedAt});

  final String id;
  final DateTime viewedAt;

  Map<String, String> toJson() => {
    'id': id,
    'at': viewedAt.toUtc().toIso8601String(),
  };

  static ViewedListing? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    final at = DateTime.tryParse(raw['at']?.toString() ?? '');
    if (id.isEmpty || at == null) return null;
    return ViewedListing(id: id, viewedAt: at);
  }
}

/// Account-scoped storage. Implementations must only touch the signed-in user.
abstract class ViewHistoryRemote {
  Future<List<ViewedListing>> load();

  Future<void> upsert(ViewedListing entry);

  Future<void> remove(String id);

  Future<void> clear();
}

/// Recently viewed listings for this device, and for the signed-in account
/// when a remote store is available.
class ViewHistoryController extends ChangeNotifier {
  ViewHistoryController(
    this._preferences, {
    ViewHistoryRemote? remote,
    Listenable? auth,
    this.isSignedIn,
  }) : _remote = remote {
    _entries = _read();
    if (auth != null) {
      _auth = auth;
      auth.addListener(_onAuth);
      _signedIn = isSignedIn?.call() ?? false;
    }
  }

  static const storageKey = 'browse.recent_views';
  static const maxEntries = 40;

  final SharedPreferences _preferences;
  final ViewHistoryRemote? _remote;
  final bool Function()? isSignedIn;
  Listenable? _auth;
  List<ViewedListing> _entries = const [];
  var _signedIn = false;

  List<ViewedListing> get entries => List.unmodifiable(_entries);

  Future<void> record(String id) async {
    final clean = id.trim();
    if (clean.isEmpty) return;
    final entry = ViewedListing(id: clean, viewedAt: DateTime.now());
    _entries = _dedupe([entry, ..._entries]);
    await _write();
    notifyListeners();
    if (_remote != null && (isSignedIn?.call() ?? false)) {
      try {
        await _remote.upsert(entry);
      } catch (error, stack) {
        debugPrint('Recently viewed save failed: $error\n$stack');
      }
    }
  }

  Future<void> remove(String id) async {
    _entries = [
      for (final entry in _entries)
        if (entry.id != id) entry,
    ];
    await _write();
    notifyListeners();
    if (_remote != null && (isSignedIn?.call() ?? false)) {
      try {
        await _remote.remove(id);
      } catch (error, stack) {
        debugPrint('Recently viewed remove failed: $error\n$stack');
      }
    }
  }

  Future<void> clear() async {
    _entries = const [];
    await _write();
    notifyListeners();
    if (_remote != null && (isSignedIn?.call() ?? false)) {
      try {
        await _remote.clear();
      } catch (error, stack) {
        debugPrint('Recently viewed clear failed: $error\n$stack');
      }
    }
  }

  /// Uploads this device's history, then keeps the account's merged order.
  Future<void> syncAccount() async {
    final remote = _remote;
    if (remote == null) return;
    try {
      final merged = _dedupe([..._entries, ...await remote.load()]);
      for (final entry in merged) {
        await remote.upsert(entry);
      }
      _entries = _dedupe(await remote.load());
      await _write();
      notifyListeners();
    } catch (error, stack) {
      debugPrint('Recently viewed sync failed: $error\n$stack');
    }
  }

  void _onAuth() {
    final signedIn = isSignedIn?.call() ?? false;
    if (signedIn && !_signedIn) {
      _signedIn = true;
      unawaited(syncAccount());
    } else if (!signedIn) {
      _signedIn = false;
    }
  }

  List<ViewedListing> _read() {
    final raw = _preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return _dedupe([
        for (final item in decoded) ?ViewedListing.fromJson(item),
      ]);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _write() {
    return _preferences.setString(
      storageKey,
      jsonEncode([for (final entry in _entries) entry.toJson()]),
    );
  }

  List<ViewedListing> _dedupe(Iterable<ViewedListing> incoming) {
    final byId = <String, ViewedListing>{};
    for (final entry in incoming) {
      final current = byId[entry.id];
      if (current == null || entry.viewedAt.isAfter(current.viewedAt)) {
        byId[entry.id] = entry;
      }
    }
    final items = byId.values.toList()
      ..sort((a, b) => b.viewedAt.compareTo(a.viewedAt));
    if (items.length > maxEntries) return items.sublist(0, maxEntries);
    return items;
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuth);
    super.dispose();
  }
}
