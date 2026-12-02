import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../listings/domain/listing_models.dart';

/// GCC countries the marketplace can filter by. Codes match `countries.code`.
const Set<String> gccCountryCodes = {'KW', 'SA', 'AE', 'QA', 'BH', 'OM'};

/// Saved browsing country. Listings queries read [countryId].
class BrowseCountryController extends ChangeNotifier {
  BrowseCountryController(this._preferences) {
    _code = _preferences.getString(codeKey);
    _id = _preferences.getString(idKey);
  }

  static const codeKey = 'browse.country.code';
  static const idKey = 'browse.country.id';
  static const askedKey = 'browse.location.asked';

  final SharedPreferences _preferences;
  String? _code;
  String? _id;

  String? get countryCode => _code;
  String? get countryId => _id;

  Future<void> select(ListingCountry country) async {
    _code = country.code;
    _id = country.id;
    await _preferences.setString(codeKey, country.code);
    await _preferences.setString(idKey, country.id);
    notifyListeners();
  }
}

/// ISO country from a coarse GCC bounding box. Smaller states are tested
/// before Saudi Arabia so a coastal point is not absorbed by the larger box.
String? gccCountryCodeForPoint(double latitude, double longitude) {
  const boxes = <(String, double, double, double, double)>[
    ('BH', 25.5, 26.4, 50.3, 50.9),
    ('QA', 24.4, 26.2, 50.7, 51.7),
    ('KW', 28.5, 30.1, 46.5, 48.6),
    ('AE', 22.6, 26.4, 51.5, 56.4),
    ('OM', 16.6, 26.4, 52.0, 59.9),
    ('SA', 16.0, 32.2, 34.5, 55.7),
  ];
  for (final box in boxes) {
    final code = box.$1;
    if (latitude >= box.$2 &&
        latitude <= box.$3 &&
        longitude >= box.$4 &&
        longitude <= box.$5) {
      return code;
    }
  }
  return null;
}

/// Manufacturing years, newest first. Future years beyond [today] are omitted
/// even when the stored maximum is higher. [selected] stays available.
List<int> manufacturingYears({
  num? min,
  num? max,
  int? selected,
  DateTime? today,
}) {
  final current = (today ?? DateTime.now()).year;
  final oldest = (min ?? 1950).floor();
  var newest = (max ?? current).floor();
  if (newest > current) newest = current;
  if (newest < oldest) return const [];
  final years = <int>[for (var year = newest; year >= oldest; year--) year];
  if (selected != null && !years.contains(selected)) {
    years.add(selected);
    years.sort((a, b) => b.compareTo(a));
  }
  return years;
}
