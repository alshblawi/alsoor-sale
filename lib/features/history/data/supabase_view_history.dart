import 'package:supabase_flutter/supabase_flutter.dart';

import '../application/view_history_controller.dart';

/// Reads and writes only the signed-in user's viewing history.
class SupabaseViewHistory implements ViewHistoryRemote {
  SupabaseViewHistory(this._client);

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  @override
  Future<List<ViewedListing>> load() async {
    final userId = _userId;
    if (userId == null) return const [];
    final raw = await _client
        .from('listing_views')
        .select('listing_id, viewed_at')
        .eq('user_id', userId)
        .order('viewed_at', ascending: false)
        .limit(ViewHistoryController.maxEntries);
    return [
      for (final row in raw)
        ViewedListing(
          id: row['listing_id']?.toString() ?? '',
          viewedAt:
              DateTime.tryParse(row['viewed_at']?.toString() ?? '') ??
              DateTime.now().toUtc(),
        ),
    ].where((entry) => entry.id.isNotEmpty).toList();
  }

  @override
  Future<void> upsert(ViewedListing entry) async {
    final userId = _userId;
    if (userId == null) return;
    await _client.from('listing_views').upsert({
      'user_id': userId,
      'listing_id': entry.id,
      'viewed_at': entry.viewedAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> remove(String id) async {
    final userId = _userId;
    if (userId == null) return;
    await _client
        .from('listing_views')
        .delete()
        .eq('user_id', userId)
        .eq('listing_id', id);
  }

  @override
  Future<void> clear() async {
    final userId = _userId;
    if (userId == null) return;
    await _client.from('listing_views').delete().eq('user_id', userId);
  }
}
