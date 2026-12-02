import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../home/application/recommended_rotation.dart';
import '../application/listings_refresh.dart';
import 'listing_quota.dart';

/// Refetches open listing and seller surfaces when another device changes them.
///
/// The channels carry only a timestamp. The screens reload through the
/// existing public queries, so a dropped socket is recovered by the next
/// `subscribed` event and by the caller's own refresh.
class ListingSync {
  ListingSync({
    required SupabaseClient client,
    required ListingsRefresh refresh,
  }) : _client = client,
       _refresh = refresh;

  final SupabaseClient _client;
  final ListingsRefresh _refresh;
  final List<RealtimeChannel> _channels = [];
  Timer? _debounce;
  var _listingsReady = false;
  var _profilesReady = false;

  void start() {
    if (_channels.isNotEmpty) return;
    _channels.add(_watch('listing-changes', 'listing_changes', _onListings));
    _channels.add(_watch('profile-changes', 'profile_changes', _onProfiles));
  }

  RealtimeChannel _watch(
    String topic,
    String table,
    void Function(RealtimeSubscribeStatus status) onStatus,
  ) {
    return _client
        .channel(topic)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) => _schedule(),
        )
        .subscribe((status, error) {
          if (isListingQuotaError(error)) {
            ListingRealtime.pauseIfQuota(error);
            unawaited(stop());
            return;
          }
          onStatus(status);
        });
  }

  void _onListings(RealtimeSubscribeStatus status) {
    if (status == RealtimeSubscribeStatus.subscribed) {
      if (_listingsReady) _schedule();
      _listingsReady = true;
      return;
    }
    if (status == RealtimeSubscribeStatus.channelError ||
        status == RealtimeSubscribeStatus.timedOut ||
        status == RealtimeSubscribeStatus.closed) {
      _listingsReady = false;
    }
  }

  void _onProfiles(RealtimeSubscribeStatus status) {
    if (status == RealtimeSubscribeStatus.subscribed) {
      if (_profilesReady) _schedule();
      _profilesReady = true;
      return;
    }
    if (status == RealtimeSubscribeStatus.channelError ||
        status == RealtimeSubscribeStatus.timedOut ||
        status == RealtimeSubscribeStatus.closed) {
      _profilesReady = false;
    }
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      RecommendedRotation.noteRemoteChange();
      _refresh.changed();
    });
  }

  Future<void> stop() async {
    _debounce?.cancel();
    _debounce = null;
    final channels = List<RealtimeChannel>.of(_channels);
    _channels.clear();
    for (final channel in channels) {
      await _client.removeChannel(channel);
    }
  }
}
