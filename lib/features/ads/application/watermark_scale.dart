import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Display size of the listing watermark. It is not a second copy of the file.
class WatermarkScale extends ChangeNotifier {
  WatermarkScale._();

  static final instance = WatermarkScale._();
  static const preferenceKey = 'listing.watermark.scale';
  static const small = 0.75;
  static const medium = 1.0;
  static const large = 1.35;

  double _scale = medium;

  double get scale => _scale;

  Future<void> restore(SharedPreferences preferences) async {
    final stored = preferences.getDouble(preferenceKey);
    _scale = _accepted(stored);
    notifyListeners();
  }

  Future<void> choose(double scale, {SharedPreferences? preferences}) async {
    final next = _accepted(scale);
    if (next == _scale) return;
    _scale = next;
    notifyListeners();
    final store = preferences ?? await SharedPreferences.getInstance();
    await store.setDouble(preferenceKey, next);
  }

  static double _accepted(double? scale) {
    if (scale == null) return medium;
    if ((scale - small).abs() < 0.01) return small;
    if ((scale - large).abs() < 0.01) return large;
    return medium;
  }

  @visibleForTesting
  void debugReset() {
    _scale = medium;
  }
}
