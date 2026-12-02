import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/di/app_scope.dart';
import '../domain/category_icon_rule.dart';

typedef CategoryImageLoader = Future<Map<String, String>> Function();
typedef CategoryNameLoader = Future<Map<String, CategoryIconNames>> Function();

/// Remote category images keyed by slug. Bundled assets remain the fallback.
class CategoryImageCatalog extends ChangeNotifier {
  CategoryImageCatalog({
    CategoryImageLoader? load,
    CategoryNameLoader? loadNames,
    DateTime Function()? clock,
  }) : _load = load,
       _loadNames = loadNames,
       _clock = clock ?? DateTime.now;

  static const refreshAfter = Duration(minutes: 2);

  final CategoryImageLoader? _load;
  final CategoryNameLoader? _loadNames;
  final DateTime Function() _clock;
  Map<String, String> _urls = const {};
  DateTime? _fetchedAt;
  Future<void>? _refreshing;
  Timer? _timer;

  static CategoryImageCatalog? maybeOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<AppScope>()
        ?.dependencies
        .categoryImages;
  }

  String? urlFor(String slug) {
    if (categoryUsesSharedOtherIcon(slug: slug)) return null;
    final url = _urls[slug];
    if (url == null || url.isEmpty) return null;
    return url;
  }

  /// Refreshes while category screens stay open, so a replacement appears
  /// without an app update. Tests leave this off.
  void startPeriodicRefresh() {
    _timer ??= Timer.periodic(refreshAfter, (_) {
      refresh(force: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Loads the current paths. A failed load keeps the last map so browsing
  /// still has its bundled images. A changed URL is evicted from the cache.
  Future<void> refresh({bool force = false}) {
    final running = _refreshing;
    if (running != null) return running;
    final fetched = _fetchedAt;
    if (!force &&
        fetched != null &&
        _clock().difference(fetched) < refreshAfter) {
      return Future<void>.value();
    }
    final future = _refresh();
    _refreshing = future;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
  }

  Future<void> _refresh() async {
    final load = _load;
    final loadNames = _loadNames;
    if (load == null && loadNames == null) return;
    Map<String, String>? images;
    Map<String, CategoryIconNames>? names;
    Object? failure;
    if (load != null) {
      try {
        images = await load();
      } catch (error) {
        failure = error;
      }
    }
    if (loadNames != null) {
      try {
        names = await loadNames();
      } catch (error) {
        failure = error;
      }
    }
    if (names != null) replaceRemoteCategoryIconNames(names);
    if (images != null) {
      _replace(images);
    } else if (names != null) {
      notifyListeners();
    }
    if (failure == null) _fetchedAt = _clock();
  }

  void replaceForTest(Map<String, String> next) => _replace(next);

  void _replace(Map<String, String> next) {
    final cleaned = <String, String>{};
    for (final entry in next.entries) {
      final url = entry.value.trim();
      if (entry.key.isEmpty || url.isEmpty) continue;
      cleaned[entry.key] = url;
    }
    for (final entry in _urls.entries) {
      if (cleaned[entry.key] != entry.value) _evict(entry.value);
    }
    _urls = Map.unmodifiable(cleaned);
    notifyListeners();
  }

  void _evict(String url) {
    PaintingBinding.instance.imageCache.evict(NetworkImage(url));
  }
}
