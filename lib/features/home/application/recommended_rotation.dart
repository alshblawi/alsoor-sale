import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../ads/data/ads_repository.dart';
import '../../ads/data/supabase_ads_repository.dart';
import '../../ads/domain/ad.dart';
import '../../categories/domain/ad_category.dart';
import '../data/home_snapshot.dart';

/// The five home recommendations.
///
/// A batch stays put while this process is open, including when the app
/// returns from the background. It is replaced every six hours, and again
/// on the next cold start, preferring listings that were not shown recently.
class RecommendedRotation {
  RecommendedRotation._();

  static const count = 5;
  static const interval = Duration(hours: 6);
  static const seenLimit = 30;
  static const refreshedAtKey = 'home.recommended.refreshedAt';
  static const idsKey = 'home.recommended.ids';
  static const seenKey = 'home.recommended.seen';
  static const countryKey = 'home.recommended.country';

  static final Set<String> _removedIds = <String>{};
  static final ValueNotifier<int> shownRevision = ValueNotifier(0);
  static var _remote = false;
  static var _sessionEstablished = false;

  /// Drops one advertisement from the current home batch immediately.
  static void forget(String id) {
    if (id.isEmpty) return;
    _removedIds.add(id);
    final before = HomeSnapshot.ads.length;
    HomeSnapshot.ads.removeWhere((ad) => ad.id == id);
    if (HomeSnapshot.ads.length != before) {
      unawaited(HomeSnapshot.rememberAds(List<Ad>.of(HomeSnapshot.ads)));
    }
    unawaited(_dropKnownRemoved(null));
  }

  /// True when this session already knows [id] must not be recommended.
  static bool isExcluded(String id) => _removedIds.contains(id);

  /// Ids currently on the recommended row. Pinned rows use this so one
  /// listing cannot sit in both sections.
  static bool isShowing(String id) => HomeSnapshot.ads.any((ad) => ad.id == id);

  /// The next load refreshes pins, fields, and eligibility without waiting
  /// out the six-hour membership interval.
  static void noteRemoteChange() => _remote = true;

  @visibleForTesting
  static void debugClearRemoved() {
    _removedIds.clear();
    _remote = false;
    _sessionEstablished = false;
  }

  /// The next [load] is a new launch. Background resume does not call this.
  @visibleForTesting
  static void debugNewLaunch() {
    _sessionEstablished = false;
  }

  /// Returns the current batch. The same process keeps it until [interval]
  /// elapses. A new process chooses again and skips recently shown ids.
  static Future<List<Ad>>? _flight;

  static Future<List<Ad>> load({
    required AdsRepository repository,
    required DateTime now,
    String? countryId,
    SharedPreferences? preferences,
  }) {
    final running = _flight;
    if (running != null) return running;
    final run = _load(
      repository: repository,
      now: now,
      countryId: countryId,
      preferences: preferences,
    );
    _flight = run;
    return run.whenComplete(() {
      if (identical(_flight, run)) _flight = null;
    });
  }

  static Future<List<Ad>> _load({
    required AdsRepository repository,
    required DateTime now,
    String? countryId,
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final freshLaunch = !_sessionEstablished;
    final remote = _remote;
    _remote = false;
    final cached = HomeSnapshot.ads
        .where(
          (ad) =>
              !ad.sold &&
              !ad.pinned &&
              ad.category == AdCategory.electronics &&
              !_removedIds.contains(ad.id),
        )
        .take(count)
        .toList();
    if (!freshLaunch &&
        remote &&
        cached.isNotEmpty &&
        !_due(prefs, now, countryId)) {
      final refreshed = await _refreshVisible(
        repository: repository,
        cached: cached,
        prefs: prefs,
      );
      if (refreshed == null) {
        throw StateError('recommendations could not be refreshed');
      }
      return refreshed;
    }
    if (!freshLaunch && !_due(prefs, now, countryId) && cached.isNotEmpty) {
      final confirmed = await _stillListed(repository, cached);
      if (confirmed != null) {
        if (repository is SupabaseAdsRepository &&
            confirmed.length != cached.length) {
          repository.invalidatePublicListings();
        }
        await _rememberIfChanged(prefs, confirmed);
        if (confirmed.isNotEmpty) return confirmed;
      } else {
        // The saved batch was not confirmed. Keep only ids this session
        // already knows are gone, then read the live feed.
        await _dropKnownRemoved(prefs);
      }
    }

    if (repository is SupabaseAdsRepository) {
      repository.invalidatePublicListings();
    }
    final List<Ad> pool;
    try {
      pool = repository is SupabaseAdsRepository
          ? (await repository.recommendedPage(fresh: true)).ads
          : await repository.fetchRecommended(limit: 20);
    } catch (error) {
      await _dropKnownRemoved(prefs);
      rethrow;
    }
    final previous = <String>{
      ...?prefs.getStringList(seenKey),
      ...?prefs.getStringList(idsKey),
      ..._removedIds,
    };
    final electronics = [
      for (final ad in pool)
        if (ad.category == AdCategory.electronics) ad,
    ];
    var next =
        nextRecommendedBatch(
              eligible: electronics,
              previousIds: previous.toList(),
            )
            .where(
              (ad) =>
                  !ad.sold &&
                  !ad.pinned &&
                  ad.category == AdCategory.electronics &&
                  !_removedIds.contains(ad.id),
            )
            .toList();
    next = await _retainListed(repository, next);
    _sessionEstablished = true;
    if (next.isEmpty) {
      await _remember(prefs, const []);
      return const [];
    }
    await prefs.setInt(refreshedAtKey, now.millisecondsSinceEpoch);
    await prefs.setStringList(idsKey, [for (final ad in next) ad.id]);
    await _noteSeen(prefs, [for (final ad in next) ad.id]);
    if (countryId == null) {
      await prefs.remove(countryKey);
    } else {
      await prefs.setString(countryKey, countryId);
    }
    HomeSnapshot.ads
      ..clear()
      ..addAll(next);
    unawaited(HomeSnapshot.rememberAds(next));
    shownRevision.value++;
    return next;
  }

  /// Updates the current five from the live first page.
  ///
  /// A listing that was just pinned leaves the row. A listing that is no
  /// longer public is dropped. The six-hour clock is left alone, so a field
  /// or pin change does not rotate the rest of the membership.
  /// Null means the live read failed and the saved batch must not be shown.
  static Future<List<Ad>?> _refreshVisible({
    required AdsRepository repository,
    required List<Ad> cached,
    required SharedPreferences prefs,
  }) async {
    final List<Ad> page;
    try {
      page = repository is SupabaseAdsRepository
          ? (await repository.recommendedPage(fresh: true)).ads
          : await repository.fetchRecommended(limit: 20);
    } catch (_) {
      await _dropKnownRemoved(prefs);
      return null;
    }
    final electronicsPage = [
      for (final ad in page)
        if (ad.category == AdCategory.electronics) ad,
    ];
    final pageIds = {for (final ad in electronicsPage) ad.id};
    final missing = [
      for (final ad in cached)
        if (!pageIds.contains(ad.id)) ad.id,
    ];
    Set<String> liveMissing = {};
    if (missing.isNotEmpty) {
      if (repository is! RecommendationPresence) return null;
      try {
        liveMissing = await (repository as RecommendationPresence)
            .liveRecommendationIds(missing);
      } catch (_) {
        await _dropKnownRemoved(prefs);
        return null;
      }
    }
    final next = applyRemoteRecommendation(
      current: cached,
      freshPage: electronicsPage,
      liveIds: {...pageIds, ...liveMissing},
    ).where(
      (ad) =>
          !_removedIds.contains(ad.id) &&
          ad.category == AdCategory.electronics,
    ).toList();
    await _remember(prefs, next);
    return next;
  }

  /// Null means the check could not reach the database. The caller must not
  /// show [cached] as if it had been confirmed.
  static Future<List<Ad>?> _stillListed(
    AdsRepository repository,
    List<Ad> cached,
  ) async {
    if (repository is! RecommendationPresence) return null;
    final presence = repository as RecommendationPresence;
    try {
      final live = await presence.liveRecommendationIds([
        for (final ad in cached) ad.id,
      ]);
      return [
        for (final ad in cached)
          if (live.contains(ad.id) && !ad.sold) ad,
      ];
    } catch (_) {
      return null;
    }
  }

  /// Drops ids the live check rejected. A failed check leaves [candidates]
  /// unchanged only when they just came from a successful feed read.
  static Future<List<Ad>> _retainListed(
    AdsRepository repository,
    List<Ad> candidates,
  ) async {
    if (candidates.isEmpty || repository is! RecommendationPresence) {
      return candidates;
    }
    final presence = repository as RecommendationPresence;
    try {
      final live = await presence.liveRecommendationIds([
        for (final ad in candidates) ad.id,
      ]);
      return [
        for (final ad in candidates)
          if (live.contains(ad.id)) ad,
      ];
    } catch (_) {
      return candidates;
    }
  }

  static Future<void> _rememberIfChanged(
    SharedPreferences prefs,
    List<Ad> confirmed,
  ) async {
    final stored = prefs.getStringList(idsKey) ?? const <String>[];
    final ids = [for (final ad in confirmed) ad.id];
    final snapshotIds = [for (final ad in HomeSnapshot.ads) ad.id];
    if (_sameIds(stored, ids) && _sameIds(snapshotIds, ids)) return;
    await _remember(prefs, confirmed);
  }

  static bool _sameIds(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  static Future<void> _dropKnownRemoved(SharedPreferences? preferences) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    HomeSnapshot.ads.removeWhere(
      (ad) => ad.sold || _removedIds.contains(ad.id),
    );
    final stored = prefs.getStringList(idsKey);
    if (stored != null) {
      final kept = [
        for (final id in stored)
          if (!_removedIds.contains(id)) id,
      ];
      if (kept.length != stored.length) {
        await prefs.setStringList(idsKey, kept);
      }
    }
    unawaited(HomeSnapshot.rememberAds(List<Ad>.of(HomeSnapshot.ads)));
    shownRevision.value++;
  }

  static Future<void> _remember(SharedPreferences prefs, List<Ad> next) async {
    final ids = [for (final ad in next) ad.id];
    await prefs.setStringList(idsKey, ids);
    await _noteSeen(prefs, ids);
    HomeSnapshot.ads
      ..clear()
      ..addAll(next);
    unawaited(HomeSnapshot.rememberAds(List<Ad>.of(next)));
    shownRevision.value++;
  }

  static Future<void> _noteSeen(
    SharedPreferences prefs,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return;
    final merged = <String>[...?prefs.getStringList(seenKey)];
    for (final id in ids) {
      if (id.isEmpty) continue;
      merged.remove(id);
      merged.add(id);
    }
    final capped = merged.length > seenLimit
        ? merged.sublist(merged.length - seenLimit)
        : merged;
    await prefs.setStringList(seenKey, capped);
  }

  static bool _due(SharedPreferences prefs, DateTime now, String? countryId) {
    if (prefs.getString(countryKey) != countryId) return true;
    final stored = prefs.getInt(refreshedAtKey);
    if (stored == null) return true;
    final refreshed = DateTime.fromMillisecondsSinceEpoch(stored);
    return !now.isBefore(refreshed.add(interval));
  }
}

/// Pins on the fresh page lead. The current ads follow, in their previous
/// order, and the page fills any gap left by a listing that is no longer live.
List<Ad> applyRemoteRecommendation({
  required List<Ad> current,
  required List<Ad> freshPage,
  required Set<String> liveIds,
  int count = RecommendedRotation.count,
}) {
  final byId = {for (final ad in freshPage) ad.id: ad};
  final chosen = <Ad>[];
  final seen = <String>{};
  void take(Ad ad) {
    final resolved = byId[ad.id] ?? ad;
    if (resolved.sold ||
        resolved.pinned ||
        resolved.id.isEmpty ||
        !liveIds.contains(resolved.id)) {
      return;
    }
    if (!seen.add(resolved.id) || chosen.length >= count) return;
    chosen.add(resolved);
  }

  for (final ad in current) {
    take(ad);
  }
  for (final ad in freshPage) {
    take(ad);
  }
  return chosen;
}

/// Active, unsold listings only. The next batch prefers ads that were not
/// in [previousIds], then fills toward [count] without repeating an id.
List<Ad> nextRecommendedBatch({
  required List<Ad> eligible,
  required List<String> previousIds,
  int count = RecommendedRotation.count,
}) {
  final unique = <Ad>[];
  final seen = <String>{};
  for (final ad in eligible) {
    if (ad.sold || ad.pinned || ad.id.isEmpty || !seen.add(ad.id)) continue;
    unique.add(ad);
  }
  if (unique.length <= count) return unique;
  final previous = previousIds.toSet();
  final fresh = _spreadSellersAndCategories([
    for (final ad in unique)
      if (!previous.contains(ad.id)) ad,
  ]);
  if (fresh.length >= count) return fresh.take(count).toList();
  final chosen = [...fresh];
  final chosenIds = fresh.map((ad) => ad.id).toSet();
  for (final ad in unique) {
    if (chosen.length >= count) break;
    if (!chosenIds.add(ad.id)) continue;
    chosen.add(ad);
  }
  return chosen;
}

List<Ad> _spreadSellersAndCategories(List<Ad> ads) {
  final bySeller = _spread(ads, (ad) {
    final seller = ad.ownerId;
    if (seller == null || seller.isEmpty) return null;
    return seller;
  });
  return _spread(bySeller, (ad) => ad.category.name);
}

List<Ad> _spread(List<Ad> ads, String? Function(Ad ad) key) {
  final primary = <Ad>[];
  final deferred = <Ad>[];
  final used = <String>{};
  for (final ad in ads) {
    final value = key(ad);
    if (value == null || value.isEmpty || used.add(value)) {
      primary.add(ad);
    } else {
      deferred.add(ad);
    }
  }
  return [...primary, ...deferred];
}
