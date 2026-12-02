import '../../ads/domain/ad_page.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/vehicle_listing.dart';

/// Explicit search filters. They are applied by the listing query, not by
/// hiding cards that are already on screen.
class SearchFilters {
  const SearchFilters({
    this.minPrice,
    this.maxPrice,
    this.categoryId,
    this.categoryLabel,
    this.subcategoryId,
    this.subcategoryLabel,
    this.cityId,
    this.cityLabel,
    this.districtId,
    this.districtLabel,
    this.vehicle = VehicleSearchCriteria.empty,
    this.job = JobSearchCriteria.empty,
  });

  final num? minPrice;
  final num? maxPrice;
  final String? categoryId;
  final String? categoryLabel;
  final String? subcategoryId;
  final String? subcategoryLabel;
  final String? cityId;
  final String? cityLabel;
  final String? districtId;
  final String? districtLabel;
  final VehicleSearchCriteria vehicle;
  final JobSearchCriteria job;

  bool get isActive =>
      minPrice != null ||
      maxPrice != null ||
      categoryId != null ||
      subcategoryId != null ||
      cityId != null ||
      districtId != null ||
      vehicle.isActive ||
      job.isActive;

  /// A subcategory is the category sent to the query. A main category includes
  /// its children through the existing database function.
  String? get categoryForQuery => subcategoryId ?? categoryId;

  static const empty = SearchFilters();

  SearchFilters copyWith({
    num? minPrice,
    num? maxPrice,
    String? categoryId,
    String? categoryLabel,
    String? subcategoryId,
    String? subcategoryLabel,
    String? cityId,
    String? cityLabel,
    String? districtId,
    String? districtLabel,
    bool clearPrice = false,
    bool clearCategory = false,
    bool clearSubcategory = false,
    bool clearCity = false,
    bool clearDistrict = false,
  }) {
    return SearchFilters(
      minPrice: clearPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      categoryLabel: clearCategory
          ? null
          : (categoryLabel ?? this.categoryLabel),
      subcategoryId: clearCategory || clearSubcategory
          ? null
          : (subcategoryId ?? this.subcategoryId),
      subcategoryLabel: clearCategory || clearSubcategory
          ? null
          : (subcategoryLabel ?? this.subcategoryLabel),
      cityId: clearCity ? null : (cityId ?? this.cityId),
      cityLabel: clearCity ? null : (cityLabel ?? this.cityLabel),
      districtId: clearCity || clearDistrict
          ? null
          : (districtId ?? this.districtId),
      districtLabel: clearCity || clearDistrict
          ? null
          : (districtLabel ?? this.districtLabel),
      vehicle: vehicle,
      job: job,
    );
  }
}

enum PriceFilterError { invalid, negative, reversed }

class PriceFilterResult {
  const PriceFilterResult({this.min, this.max, this.error});

  final num? min;
  final num? max;
  final PriceFilterError? error;

  bool get isValid => error == null;
}

/// Accepts a minimum, a maximum, or both. Prices are KWD and cannot be negative.
PriceFilterResult parsePriceFilter(String minText, String maxText) {
  final min = _price(minText);
  final max = _price(maxText);
  if ((minText.trim().isNotEmpty && min == null) ||
      (maxText.trim().isNotEmpty && max == null)) {
    return const PriceFilterResult(error: PriceFilterError.invalid);
  }
  if ((min != null && min < 0) || (max != null && max < 0)) {
    return PriceFilterResult(
      min: min,
      max: max,
      error: PriceFilterError.negative,
    );
  }
  if (min != null && max != null && min > max) {
    return PriceFilterResult(
      min: min,
      max: max,
      error: PriceFilterError.reversed,
    );
  }
  return PriceFilterResult(min: min, max: max);
}

num? _price(String raw) {
  final text = raw.trim().replaceAll(',', '');
  if (text.isEmpty) return null;
  return num.tryParse(text);
}

/// Arguments for one `search_listings` call. Filters and the page offset travel
/// together, so the database applies the filters before that page.
///
/// The function itself keeps expired, deleted, and suspended listings out.
/// This map has no parameter that asks for them.
Map<String, Object?> searchListingsArguments({
  required String query,
  required int offset,
  String? countryId,
  String? categoryId,
  String? cityId,
  String? districtId,
  num? minPrice,
  num? maxPrice,
  Map<String, Object>? attributes,
  Object? attributeRanges,
  String? condition,
  String sort = 'relevance',
}) {
  final text = query.trim();
  final start = offset < 0 ? 0 : offset;
  return {
    'p_query': text.isEmpty ? null : text,
    'p_sort': sort,
    'p_limit': listingPageSize,
    'p_cursor_value': '$start',
    if (countryId != null && countryId.isNotEmpty) 'p_country_id': countryId,
    if (categoryId != null && categoryId.isNotEmpty)
      'p_category_id': categoryId,
    if (cityId != null && cityId.isNotEmpty) 'p_city_id': cityId,
    if (districtId != null && districtId.isNotEmpty)
      'p_district_id': districtId,
    'p_min_price': ?minPrice,
    'p_max_price': ?maxPrice,
    if (attributes != null && attributes.isNotEmpty) 'p_attributes': attributes,
    'p_attribute_ranges': ?attributeRanges,
    if (condition != null && condition.isNotEmpty) 'p_condition': condition,
  };
}
