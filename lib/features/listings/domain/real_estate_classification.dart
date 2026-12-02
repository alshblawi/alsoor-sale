import '../../categories/domain/category_groups.dart';

/// Where an existing Real Estate advertisement can move.
///
/// A listing moves only when its stored purpose is sale, rent, or exchange
/// and the property type does not conflict with that purpose. Anything else
/// keeps its current category for a person to review.
class RealEstateClassification {
  const RealEstateClassification({
    required this.transaction,
    required this.propertyType,
    required this.destinationSlug,
    required this.evidence,
    required this.safeToMove,
  });

  /// sale, rent, or exchange when the stored purpose is one of those values.
  final String? transaction;

  /// The property type used for the decision, when one could be read.
  final String? propertyType;

  /// Leaf slug to assign. Null means the listing stays where it is.
  final String? destinationSlug;

  final List<String> evidence;

  bool get manualReview => !safeToMove;

  /// High only when the destination is a leaf the evidence supports.
  String get confidence => safeToMove ? 'high' : 'review';

  final bool safeToMove;
}

const realEstateCategorySlugs = <String>{
  'real-estate',
  'real-estate-apartments',
  'real-estate-villas',
  'real-estate-land',
  'real-estate-offices',
  'real-estate-chalets',
  'real-estate-sale',
  'real-estate-rent',
  'real-estate-exchange',
  ...realEstateSaleChildren,
  ...realEstateRentChildren,
  ...realEstateExchangeChildren,
};

/// Classifies one listing from its stored fields.
///
/// [attributes] is read first. The current category supplies a type only
/// when the stored property type is empty. Title and description are used
/// for a wanted prefix, the word مزرعة, and the words قسائم or قسيمة.
/// A قسيمة moves to land only when the text describes a plot. A built
/// قسيمة stays a house when the text describes the building. A قسيمة whose
/// text disagrees with the stored type stays for review.
RealEstateClassification classifyRealEstateListing({
  required String categorySlug,
  required String title,
  String description = '',
  Map<String, Object?> attributes = const {},
}) {
  final evidence = <String>['category=$categorySlug'];
  final purpose = _purpose(attributes['listing_purpose']);
  if (purpose == null) {
    evidence.add('purpose_missing');
    return RealEstateClassification(
      transaction: null,
      propertyType: null,
      destinationSlug: null,
      evidence: evidence,
      safeToMove: false,
    );
  }
  evidence.add('listing_purpose=$purpose');

  final rawType = attributes['property_type'];
  final structured = rawType == null ? null : _propertyType('$rawType');
  if (rawType != null && '$rawType'.trim().isNotEmpty && structured == null) {
    evidence.add('property_type_unrecognized');
    return RealEstateClassification(
      transaction: purpose,
      propertyType: null,
      destinationSlug: null,
      evidence: evidence,
      safeToMove: false,
    );
  }
  if (structured != null) evidence.add('property_type=$structured');

  final fromCategory = _typeFromCategory(categorySlug);
  if (fromCategory != null) evidence.add('category_type=$fromCategory');
  if (structured != null &&
      fromCategory != null &&
      structured != fromCategory &&
      !(structured == 'plot' && fromCategory == 'land')) {
    evidence.add('type_conflict');
    return RealEstateClassification(
      transaction: purpose,
      propertyType: structured,
      destinationSlug: null,
      evidence: evidence,
      safeToMove: false,
    );
  }

  var kind = structured ?? fromCategory;
  final text = '${title.trim()} ${description.trim()}';
  if (_wantedTitle(title)) {
    evidence.add('title_wanted');
    final destination = switch (purpose) {
      'sale' => 'real-estate-sale-wanted',
      'rent' => 'real-estate-rent-wanted',
      'exchange' => 'real-estate-exchange-wanted',
      _ => null,
    };
    return RealEstateClassification(
      transaction: purpose,
      propertyType: kind,
      destinationSlug: destination,
      evidence: evidence,
      safeToMove: destination != null,
    );
  }

  if (kind == null && text.contains('مزرعة')) {
    kind = 'farm';
    evidence.add('title_farm');
  }
  if (purpose == 'exchange' &&
      kind == 'land' &&
      (text.contains('قسائم') || text.contains('قسيمة'))) {
    kind = 'plot';
    evidence.add('title_plots');
  }
  if (kind == null) evidence.add('property_type_missing');
  final mentionsPlot = text.contains('قسائم') || text.contains('قسيمة');
  final built = _describesBuilding(text);
  if ((kind == 'land' || kind == 'plot') && built) {
    evidence.add('built_plot');
    return RealEstateClassification(
      transaction: purpose,
      propertyType: kind,
      destinationSlug: null,
      evidence: evidence,
      safeToMove: false,
    );
  }
  if (kind == 'house' && mentionsPlot && !built) {
    evidence.add('plot_title_without_building');
    return RealEstateClassification(
      transaction: purpose,
      propertyType: kind,
      destinationSlug: null,
      evidence: evidence,
      safeToMove: false,
    );
  }

  final destination = _destination(purpose, kind);
  if (destination == null) evidence.add('type_unmapped');
  return RealEstateClassification(
    transaction: purpose,
    propertyType: kind,
    destinationSlug: destination,
    evidence: evidence,
    safeToMove: destination != null,
  );
}

String? _purpose(Object? value) {
  final purpose = value is String ? value.trim() : '';
  if (purpose == 'sale' || purpose == 'rent' || purpose == 'exchange') {
    return purpose;
  }
  return null;
}

String? _propertyType(String raw) {
  return switch (raw.trim()) {
    'apartment' => 'apartment',
    'villa' || 'house' => 'house',
    'land' => 'land',
    'commercial' || 'office' || 'shop' || 'warehouse' => 'commercial',
    'chalet' => 'chalet',
    'building' => 'building',
    'floor' => 'floor',
    'farm' => 'farm',
    'plot' || 'residential_plot' => 'plot',
    _ => null,
  };
}

String? _typeFromCategory(String slug) {
  return switch (slug) {
    'real-estate-apartments' => 'apartment',
    'real-estate-villas' => 'house',
    'real-estate-land' => 'land',
    'real-estate-offices' => 'commercial',
    'real-estate-chalets' => 'chalet',
    _ => null,
  };
}

bool _wantedTitle(String title) {
  final value = title.trim().toLowerCase();
  return value.startsWith('مطلوب') || value.startsWith('wanted');
}

bool _saysVacant(String text) {
  return text.contains('فضاء') ||
      text.contains('بدون بناء') ||
      text.contains('غير مبني');
}

/// Rooms, floors, or a named building. A block number such as قطعة is not a building.
bool _describesBuilding(String text) {
  if (_saysVacant(text)) return false;
  const markers = [
    'بيت',
    'فيلا',
    'ڤيلا',
    'فلة',
    'دورين',
    'أدوار',
    'غرف',
    'ديوان',
    'بنيان',
    'شقة',
    'عمارة',
    'ملحق',
  ];
  return markers.any(text.contains);
}

String? _destination(String purpose, String? kind) {
  return switch ((purpose, kind)) {
    ('sale', 'house') => 'real-estate-sale-house',
    ('sale', 'apartment') => 'real-estate-sale-apartment',
    ('sale', 'land') => 'real-estate-sale-land',
    ('sale', 'commercial') => 'real-estate-sale-commercial',
    ('sale', 'chalet') => 'real-estate-sale-chalet',
    ('sale', 'farm') => 'real-estate-sale-farm',
    ('sale', 'building') => 'real-estate-sale-building',
    ('sale', null) => 'real-estate-sale-other',
    ('rent', 'house') => 'real-estate-rent-house',
    ('rent', 'apartment') => 'real-estate-rent-apartment',
    ('rent', 'chalet') => 'real-estate-rent-chalet',
    ('rent', 'farm') => 'real-estate-rent-farm',
    ('rent', 'floor') => 'real-estate-rent-floor',
    ('rent', 'building') => 'real-estate-rent-building',
    ('rent', 'commercial') => 'real-estate-rent-commercial',
    ('rent', null) => 'real-estate-rent-other',
    ('exchange', 'plot') => 'real-estate-exchange-plots',
    ('exchange', null) => 'real-estate-exchange-other',
    _ => null,
  };
}
