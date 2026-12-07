import '../../../core/format/english_digits.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/vehicle_brand_origin.dart';
import '../../listings/domain/vehicle_listing.dart';

/// One filled specification row for a public listing.
class ListingSpec {
  const ListingSpec({
    this.key = '',
    required this.labelEn,
    required this.labelAr,
    required this.valueEn,
    required this.valueAr,
    required this.sortOrder,
    required this.group,
  });

  final String key;
  final String labelEn;
  final String labelAr;
  final String valueEn;
  final String valueAr;
  final int sortOrder;

  /// `overview` for identity fields, `details` for the rest.
  final String group;

  String labelFor(String languageCode) {
    if (languageCode == 'ar' && labelAr.trim().isNotEmpty) return labelAr;
    return labelEn;
  }

  String valueFor(String languageCode) {
    if (languageCode == 'ar' && valueAr.trim().isNotEmpty) return valueAr;
    return valueEn;
  }
}

const String specGroupOverview = 'overview';
const String specGroupDetails = 'details';

const _vehicleOverviewOrder = {
  'make': 0,
  'model': 1,
  'year': 2,
  'mileage_km': 3,
  'mileage_value': 3,
  'origin': 4,
};

const Set<String> _overviewKeys = {
  'make',
  'model',
  'year',
  'brand',
  'animal_type',
  'property_type',
  'listing_purpose',
  'audience',
  'size',
  'material',
};

/// Model year for a vehicle card, or null when the listing has none.
String? vehicleCardYear(Object? attributes) {
  final raw = _stringKeyMap(attributes)['year'];
  if (raw is! num && raw is! String) return null;
  final text = toEnglishDigits('$raw').trim();
  if (!RegExp(r'^\d{4}$').hasMatch(text)) return null;
  return text;
}

/// Mileage for a vehicle card, including its unit, or null when missing.
String? vehicleCardMileage(Object? attributes) {
  final values = _stringKeyMap(attributes);
  final raw = values['mileage_value'] ?? values['mileage_km'];
  if (raw == null || '$raw'.trim().isEmpty) return null;
  final grouped = formatGroupedInteger('$raw');
  if (grouped.isEmpty) return null;
  final unit = values['mileage_unit'] == 'mi' ? 'mi' : 'km';
  return '${toEnglishDigits(grouped)} $unit';
}

/// Builds display rows from `listings.attributes` and category definitions.
///
/// Empty values are omitted. Unknown keys stay visible with a readable label.
List<ListingSpec> buildListingSpecs({
  required Object? attributes,
  required Object? definitions,
  required String categorySlug,
  String? condition,
}) {
  final values = _stringKeyMap(attributes);
  if (values.isEmpty && (condition == null || condition.isEmpty)) {
    return const [];
  }
  final defs = <String, Map<String, dynamic>>{};
  for (final row in _mapList(definitions)) {
    final key = row['key'];
    if (key is String && key.isNotEmpty) defs[key] = row;
  }
  final make = values['make']?.toString();
  final vehicle = isVehicleListingSlug(categorySlug);
  final specs = <ListingSpec>[];
  final conditionLabels = condition == null
      ? null
      : vehicleConditionLabels(condition);
  if (conditionLabels != null) {
    specs.add(
      ListingSpec(
        key: 'condition',
        labelEn: 'Condition',
        labelAr: 'الحالة',
        valueEn: conditionLabels.$1,
        valueAr: conditionLabels.$2,
        sortOrder: -1,
        group: specGroupOverview,
      ),
    );
  }
  for (final entry in values.entries) {
    if (vehicle &&
        entry.key == 'origin' &&
        !_isEmpty(values[manufacturerOriginKey]))
      continue;
    final key = vehicle && entry.key == manufacturerOriginKey
        ? 'origin'
        : entry.key;
    if (_isEmpty(entry.value)) continue;
    if (key == 'mileage_unit') continue;
    if (key == 'has_experience') continue;
    if (key == 'nationality_choice' && entry.value == 'undisclosed') continue;
    if (key == 'mileage_km' && !_isEmpty(values['mileage_value'])) continue;
    final definition = defs[key];
    var labels = _labels(key, definition);
    final serverLabel = _text(definition?['label_en']);
    if (serverLabel.isEmpty) {
      for (final attribute in vehicleAttributeCatalog()) {
        if (attribute.key != key) continue;
        labels = (attribute.labelEn, attribute.labelAr);
        break;
      }
    }
    if (vehicle && (key == 'mileage_value' || key == 'mileage_km')) {
      labels = ('Mileage', 'عداد المسافات');
    } else if (key == 'mileage_value' && serverLabel.isEmpty) {
      labels = ('Mileage', 'المسافة');
    }
    if (vehicle && key == 'origin') {
      labels = ('Country of origin', 'بلد المنشأ');
    }
    final display = _display(
      categorySlug: categorySlug,
      key: key,
      raw: entry.value,
      definition: definition,
      make: make,
      mileageUnit: values['mileage_unit']?.toString(),
    );
    if (display == null) continue;
    final sort = definition?['sort_order'];
    specs.add(
      ListingSpec(
        key: key,
        labelEn: labels.$1,
        labelAr: labels.$2,
        valueEn: display.$1,
        valueAr: display.$2,
        sortOrder:
            (vehicle ? _vehicleOverviewOrder[key] : null) ??
            (sort is num ? sort.toInt() : 1000),
        group: vehicle
            ? (_vehicleOverviewOrder.containsKey(key)
                  ? specGroupOverview
                  : vehicleSpecGroup(key))
            : _overviewKeys.contains(key)
            ? specGroupOverview
            : specGroupDetails,
      ),
    );
  }
  specs.sort((a, b) {
    final order = a.sortOrder.compareTo(b.sortOrder);
    if (order != 0) return order;
    return a.labelEn.compareTo(b.labelEn);
  });
  return specs;
}

Map<String, dynamic> _stringKeyMap(Object? value) {
  if (value is! Map) return const {};
  return value.map((key, item) => MapEntry(key.toString(), item));
}

List<Map<String, dynamic>> _mapList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is Map)
        item.map((key, nested) => MapEntry(key.toString(), nested)),
  ];
}

bool _isEmpty(Object? value) {
  if (value == null) return true;
  if (value is String) return value.trim().isEmpty;
  if (value is List) return value.isEmpty;
  if (value is Map) return value.isEmpty;
  return false;
}

(String, String) _labels(String key, Map<String, dynamic>? definition) {
  final en = _text(definition?['label_en']);
  final ar = _text(definition?['label_ar']);
  final fallback = _readableKey(key);
  return (
    en.isEmpty ? fallback : en,
    ar.isEmpty ? (en.isEmpty ? fallback : en) : ar,
  );
}

(String, String)? _display({
  required String categorySlug,
  required String key,
  required Object? raw,
  required Map<String, dynamic>? definition,
  required String? make,
  String? mileageUnit,
}) {
  if (raw is List) {
    final parts = <(String, String)>[];
    for (final item in raw) {
      final text = item.toString().trim();
      if (text.isEmpty) continue;
      final option =
          _option(definition?['options'], text) ?? _catalogOption(key, text);
      parts.add(option ?? (text, text));
    }
    if (parts.isEmpty) return null;
    return (
      parts.map((part) => part.$1).join(', '),
      parts.map((part) => part.$2).join('، '),
    );
  }
  if (raw is bool) {
    return raw ? ('Yes', 'نعم') : ('No', 'لا');
  }
  final text = raw is num ? _number(raw) : raw.toString().trim();
  if (text.isEmpty) return null;
  if (key == 'mileage_km' || key == 'mileage_value') {
    final grouped = formatGroupedInteger(text);
    if (grouped.isEmpty) return null;
    final unit = key == 'mileage_value'
        ? (mileageUnit == 'mi' ? 'mi' : 'km')
        : _text(definition?['unit']).isEmpty
        ? 'km'
        : _text(definition?['unit']);
    final unitAr = unit == 'mi' ? 'ميل' : unit;
    return ('$grouped $unit', '$grouped $unitAr');
  }
  if (text == 'true' || text == 'false') {
    final yes = text == 'true';
    return yes ? ('Yes', 'نعم') : ('No', 'لا');
  }
  final choice = _choice(
    categorySlug: categorySlug,
    key: key,
    value: text,
    make: make,
  );
  if (choice != null) return choice;
  final option =
      _option(definition?['options'], text) ??
      (key == 'origin' ? _catalogOption(key, text) : null);
  final unit = _text(definition?['unit']);
  final suffix = unit.isEmpty ? '' : ' $unit';
  if (option != null) return (option.$1, option.$2);
  return ('$text$suffix', '$text$suffix');
}

(String, String)? _choice({
  required String categorySlug,
  required String key,
  required String value,
  required String? make,
}) {
  for (final choice in attributeChoices(
    categorySlug: categorySlug,
    key: key,
    make: make,
  )) {
    if (choice.value == value) {
      return (choice.labelEn, choice.labelAr);
    }
  }
  return null;
}

(String, String)? _catalogOption(String key, String value) {
  for (final attribute in vehicleAttributeCatalog()) {
    if (attribute.key != key) continue;
    for (final option in attribute.options) {
      if (option.value == value) return (option.labelEn, option.labelAr);
    }
  }
  return null;
}

(String, String)? _option(Object? options, String value) {
  for (final option in _mapList(options)) {
    if (option['value']?.toString() != value) continue;
    final en = _text(option['label_en']);
    final ar = _text(option['label_ar']);
    if (en.isEmpty && ar.isEmpty) return null;
    return (en.isEmpty ? ar : en, ar.isEmpty ? en : ar);
  }
  return null;
}

String _number(num value) {
  if (value is int || value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toString();
}

String _readableKey(String key) {
  final words = key.replaceAll('_', ' ').trim();
  if (words.isEmpty) return key;
  return words[0].toUpperCase() + words.substring(1);
}

String _text(Object? value) => value is String ? value.trim() : '';
