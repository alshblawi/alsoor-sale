import 'package:flutter/foundation.dart';

/// Bumped after a listing is published so public feeds and My Ads reload.
class ListingsRefresh extends ChangeNotifier {
  var generation = 0;
  var announcePublished = false;

  /// Reloads feeds and My Ads without the publish success message.
  void changed() {
    generation += 1;
    notifyListeners();
  }

  void published() {
    announcePublished = true;
    changed();
  }

  bool takeAnnouncement() {
    final pending = announcePublished;
    announcePublished = false;
    return pending;
  }
}
