import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../ads/data/listing_quota.dart';
import 'official_story_repository.dart';

/// Refetches the home story row when another device publishes or deletes.
///
/// `story_changes` is one public version row, same as banners and listings,
/// because a soft-deleted story no longer passes the active read policy.
/// Story notifications cover the same publish on installs that have not
/// applied that table yet. A dropped socket is recovered on the next
/// `subscribed` event. The row itself refetches through [StoryRefresh].
class StorySync {
  StorySync({required SupabaseClient client}) : _client = client;

  final SupabaseClient _client;
  final List<RealtimeChannel> _channels = [];
  var _changesReady = false;
  var _notesReady = false;
  var _closed = false;

  void start() {
    if (_channels.isNotEmpty) return;
    _closed = false;
    unawaited(_watchChanges());
    _channels.add(
      _watch(
        'story-notifications',
        'notifications',
        () => _notesReady,
        (ready) => _notesReady = ready,
        insertOnly: true,
        relevant: (payload) =>
            payload.newRecord['entity_type'] == 'official_story',
      ),
    );
  }

  Future<void> _watchChanges() async {
    try {
      await _client.from('story_changes').select('id').limit(1);
    } catch (error) {
      ListingRealtime.pauseIfQuota(error);
      return;
    }
    if (_closed) return;
    _channels.add(
      _watch(
        'story-changes',
        'story_changes',
        () => _changesReady,
        (ready) => _changesReady = ready,
      ),
    );
  }

  RealtimeChannel _watch(
    String topic,
    String table,
    bool Function() ready,
    void Function(bool ready) setReady, {
    bool insertOnly = false,
    bool Function(PostgresChangePayload payload)? relevant,
  }) {
    return _client
        .channel(topic)
        .onPostgresChanges(
          event: insertOnly
              ? PostgresChangeEvent.insert
              : PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (payload) {
            if (relevant != null && !relevant(payload)) return;
            StoryRefresh.instance.noteRemote();
          },
        )
        .subscribe((status, error) {
          if (isListingQuotaError(error)) {
            ListingRealtime.pauseIfQuota(error);
            unawaited(stop());
            return;
          }
          if (status == RealtimeSubscribeStatus.subscribed) {
            if (ready()) StoryRefresh.instance.noteRemote();
            setReady(true);
            return;
          }
          if (status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut ||
              status == RealtimeSubscribeStatus.closed) {
            setReady(false);
          }
        });
  }

  Future<void> stop() async {
    _closed = true;
    final channels = List<RealtimeChannel>.of(_channels);
    _channels.clear();
    for (final channel in channels) {
      await _client.removeChannel(channel);
    }
  }
}
