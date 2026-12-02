import 'package:flutter/foundation.dart';

/// Bumped after a permanent listing like is stored.
///
/// Profile statistics listen so the received-like total reloads. This does
/// not republish feeds.
class ReceivedLikesSignal {
  static final tick = ValueNotifier<int>(0);

  static void changed() => tick.value += 1;
}

/// Adds the stored thumbs-up total on each listing the caller already selected.
///
/// Each listing contributes its `reaction_up_count` once. Thumbs-down counts
/// are not likes. A missing stats row contributes zero.
int sumReceivedListingLikes(Iterable<Object?> rows) {
  var total = 0;
  for (final row in rows) {
    total += _likesOn(row);
  }
  return total;
}

int _likesOn(Object? row) {
  if (row == null) return 0;
  if (row is List) {
    var total = 0;
    for (final item in row) {
      total += _likesOn(item);
    }
    return total;
  }
  if (row is Map) {
    if (row.containsKey('listing_stats')) return _likesOn(row['listing_stats']);
    return _count(row['reaction_up_count']);
  }
  return 0;
}

int _count(Object? value) {
  final parsed = switch (value) {
    int number => number,
    num number => number.round(),
    String text => int.tryParse(text) ?? 0,
    _ => 0,
  };
  if (parsed < 0) return 0;
  return parsed;
}
