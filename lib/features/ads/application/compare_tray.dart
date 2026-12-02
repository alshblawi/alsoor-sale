import 'package:flutter/foundation.dart';

import '../domain/ad.dart';

enum CompareBlock { differentCategory, full }

/// Holds two or three listings from one category for the compare screen.
class CompareTray extends ChangeNotifier {
  final List<Ad> ads = [];

  bool contains(String id) => ads.any((ad) => ad.id == id);

  CompareBlock? toggle(Ad ad) {
    if (contains(ad.id)) {
      ads.removeWhere((item) => item.id == ad.id);
      notifyListeners();
      return null;
    }
    if (ads.isNotEmpty && ads.first.category != ad.category) {
      return CompareBlock.differentCategory;
    }
    if (ads.length >= 3) return CompareBlock.full;
    ads.add(ad);
    notifyListeners();
    return null;
  }

  void clear() {
    if (ads.isEmpty) return;
    ads.clear();
    notifyListeners();
  }
}
