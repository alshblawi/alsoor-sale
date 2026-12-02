/// In-memory response cache with a fresh window, a longer peek window,
/// and one shared request per key.
class QueryCache<T> {
  QueryCache({
    this.freshFor = const Duration(seconds: 45),
    this.keepFor = const Duration(minutes: 10),
    this.maxEntries = 40,
  });

  final Duration freshFor;
  final Duration keepFor;
  final int maxEntries;

  final Map<String, _Cached<T>> _entries = {};
  final Map<String, Future<T>> _inflight = {};

  /// Last value that is still inside [keepFor], including a stale one.
  T? peek(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.storedAt) > keepFor) {
      _entries.remove(key);
      return null;
    }
    return entry.value;
  }

  bool isFresh(String key) {
    final entry = _entries[key];
    if (entry == null) return false;
    return DateTime.now().difference(entry.storedAt) <= freshFor;
  }

  /// Returns a fresh value immediately. Otherwise runs [load] once per key
  /// until that call finishes, even if several callers ask together.
  Future<T> fetch(String key, Future<T> Function() load, {bool fresh = false}) {
    if (!fresh && isFresh(key)) {
      return Future<T>.value(_entries[key]!.value);
    }
    final pending = _inflight[key];
    if (pending != null) return pending;
    final future = load().then((value) {
      _entries[key] = _Cached(value, DateTime.now());
      _trim();
      return value;
    });
    _inflight[key] = future;
    return future.whenComplete(() {
      if (identical(_inflight[key], future)) _inflight.remove(key);
    });
  }

  /// Keeps peeked values, but the next fetch goes to [load].
  void markStale({String? prefix}) {
    final staleAt = DateTime.now().subtract(
      freshFor + const Duration(seconds: 1),
    );
    for (final entry in _entries.entries) {
      if (prefix != null && !entry.key.startsWith(prefix)) continue;
      _entries[entry.key] = _Cached(entry.value.value, staleAt);
    }
  }

  void clear() {
    _entries.clear();
  }

  void _trim() {
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
}

class _Cached<T> {
  const _Cached(this.value, this.storedAt);

  final T value;
  final DateTime storedAt;
}
