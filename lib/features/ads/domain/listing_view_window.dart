/// Rolling window enforced by `record_listing_view`.
const Duration listingViewWindow = Duration(hours: 24);

/// True when [previous] is still inside the rolling 24-hour window.
///
/// An equal boundary counts as a new view, matching
/// `recorded_at > now() - interval '24 hours'`.
bool isDuplicateListingView({DateTime? previous, required DateTime at}) {
  if (previous == null) return false;
  return at.toUtc().difference(previous.toUtc()) < listingViewWindow;
}

/// In-memory model of the server rule: one counted view per viewer per
/// listing per 24 hours, serialized so overlapping calls cannot both count.
class ListingViewLedger {
  final Map<String, DateTime> _last = {};
  final Map<String, Future<void>> _queue = {};
  final Map<String, int> totals = {};

  Future<bool> record({
    required String listingId,
    required String viewerKey,
    required DateTime at,
    bool isOwner = false,
  }) {
    if (isOwner || listingId.isEmpty || viewerKey.isEmpty) {
      return Future<bool>.value(false);
    }
    final key = '$listingId::$viewerKey';
    final pending = _queue[key] ?? Future<void>.value();
    final result = pending.then((_) {
      if (isDuplicateListingView(previous: _last[key], at: at)) return false;
      _last[key] = at;
      totals[listingId] = (totals[listingId] ?? 0) + 1;
      return true;
    });
    _queue[key] = result.then((_) {});
    return result;
  }
}
