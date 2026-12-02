import 'package:flutter/foundation.dart';

/// Real startup progress. Each stage contributes its weight only as that
/// stage actually finishes. A stage may report a fraction while it is running.
class StartupProgress extends ChangeNotifier
    implements ValueListenable<double> {
  static const services = 'services';
  static const session = 'session';
  static const home = 'home';
  static const categories = 'categories';
  static const stories = 'stories';
  static const images = 'images';
  static const navigation = 'navigation';

  static const weights = <String, double>{
    services: 0.12,
    session: 0.08,
    home: 0.22,
    categories: 0.14,
    stories: 0.14,
    images: 0.18,
    navigation: 0.12,
  };

  final Map<String, double> _fraction = {};

  @override
  double get value {
    var total = 0.0;
    for (final entry in weights.entries) {
      total += entry.value * (_fraction[entry.key] ?? 0);
    }
    return total.clamp(0.0, 1.0);
  }

  bool get isComplete => value >= 1;

  void mark(String stage, [double fraction = 1]) {
    final next = fraction.clamp(0.0, 1.0);
    final current = _fraction[stage] ?? 0;
    if (next <= current) return;
    _fraction[stage] = next;
    notifyListeners();
  }
}
