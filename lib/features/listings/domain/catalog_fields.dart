import 'dart:convert';

import 'listing_models.dart';

/// Extra notices for the expanded catalogs. None of these is a verification.
enum ExpandedListingNotice { animalClaim, authenticity, jobPreference }

ExpandedListingNotice? expandedListingNoticeFor(String? slug) {
  if (slug == null) return null;
  const animals = {
    'animals-dogs',
    'animals-cats',
    'animals-birds',
    'animals-horses',
    'animals-livestock',
    'animals-camels',
    'animals-other',
  };
  const authenticity = {
    'gifts-rings',
    'gifts-gemstones',
    'gifts-watches',
    'gifts-collectibles',
    'gifts-art',
  };
  if (animals.contains(slug)) return ExpandedListingNotice.animalClaim;
  if (authenticity.contains(slug)) return ExpandedListingNotice.authenticity;
  if (slug == 'jobs-vacancies') return ExpandedListingNotice.jobPreference;
  return null;
}

const jobVacancySlug = 'jobs-vacancies';
const jobSeekerSlug = 'jobs-seekers';

bool isJobListingSlug(String? slug) =>
    slug == jobVacancySlug || slug == jobSeekerSlug;

bool priceOptionalForSlug(String? slug) =>
    slug == 'miscellaneous-lost-found' || isJobListingSlug(slug);

/// Hides fields that do not apply to the current selection.
bool categoryAttributeVisible(
  String key,
  Map<String, String?> selects, {
  String? slug,
}) {
  final salary = selects['salary_type'];
  return switch (key) {
    'salary_min' => salary == 'fixed' || salary == 'range',
    'salary_max' => salary == 'range',
    'license_type' => selects['driving_license'] == 'yes',
    'available_on' => selects['availability'] == 'date',
    'experience_years' when slug == jobSeekerSlug =>
      selects['has_experience'] == 'yes',
    _ => true,
  };
}

/// Salary shape shared by the form and the database trigger.
///
/// A fixed salary stores the same KWD amount as the minimum and maximum.
/// A range stores both ends. Negotiable stores neither amount.
String? jobSalaryIssue({
  required String? salaryType,
  required String minimum,
  required String maximum,
}) {
  if (salaryType == null || salaryType.isEmpty || salaryType == 'negotiable') {
    return null;
  }
  num? parse(String raw) => num.tryParse(raw.trim().replaceAll(',', ''));
  final low = parse(minimum);
  if (low == null) return null;
  if (low < 0) return 'invalid';
  if (salaryType == 'fixed') return null;
  final high = parse(maximum);
  if (high == null) return null;
  if (high < low) return 'invalid';
  return null;
}

Map<String, Object> jobSalaryAttributes({
  required String salaryType,
  required String minimum,
  required String maximum,
}) {
  if (salaryType.isEmpty || salaryType == 'negotiable') return const {};
  final low = num.tryParse(minimum.trim().replaceAll(',', ''));
  if (low == null || low < 0) return const {};
  if (salaryType == 'fixed') {
    return {'salary_min': low, 'salary_max': low};
  }
  final high = num.tryParse(maximum.trim().replaceAll(',', ''));
  if (high == null || high < low) return const {};
  return {'salary_min': low, 'salary_max': high};
}

bool applicationsClosed(Object? raw, DateTime now) {
  if (raw is! String || raw.length < 10) return false;
  final parsed = DateTime.tryParse(raw.substring(0, 10));
  if (parsed == null) return false;
  final today = DateTime(now.year, now.month, now.day);
  final deadline = DateTime(parsed.year, parsed.month, parsed.day);
  return deadline.isBefore(today);
}

List<ListingAttributeOption> optionsWithSaved(
  List<ListingAttributeOption> options,
  Iterable<String> saved,
) {
  final known = {for (final option in options) option.value};
  return [
    ...options,
    for (final value in saved)
      if (!known.contains(value))
        ListingAttributeOption(value: value, labelEn: value, labelAr: value),
  ];
}

///
/// Undisclosed nationality is omitted entirely. Experience is stored only as
/// the number of years, and only when the seeker said they have experience.
Map<String, Object> publicListingAttributes(Map<String, Object> attributes) {
  final next = Map<String, Object>.from(attributes);
  if (next['has_experience'] != 'yes') next.remove('experience_years');
  next.remove('has_experience');
  final privacy = next['nationality_privacy'];
  next.remove('nationality_privacy');
  final nationality = next['nationality_choice'];
  if (privacy == 'undisclosed' || nationality is! String) {
    next.remove('nationality_choice');
  } else {
    final trimmed = nationality.trim();
    if (trimmed.isEmpty || trimmed == 'undisclosed') {
      next.remove('nationality_choice');
    } else {
      next['nationality_choice'] = trimmed;
    }
  }
  if (next['driving_license'] != 'yes') next.remove('license_type');
  return next;
}

/// Filters for property categories. These match the stored attribute keys.
List<ListingAttribute> realEstateBrowseFields(String? slug) {
  if (slug != 'real-estate' && !(slug?.startsWith('real-estate-') ?? false)) {
    return const [];
  }
  ListingAttributeOption option(String value, String en, String ar) {
    return ListingAttributeOption(value: value, labelEn: en, labelAr: ar);
  }

  return [
    ListingAttribute(
      key: 'listing_purpose',
      labelEn: 'Purpose',
      labelAr: 'الغرض',
      type: ListingAttributeType.select,
      options: [
        option('sale', 'For sale', 'للبيع'),
        option('rent', 'For rent', 'للإيجار'),
        option('exchange', 'For exchange', 'للبدل'),
      ],
    ),
    ListingAttribute(
      key: 'property_type',
      labelEn: 'Property type',
      labelAr: 'نوع العقار',
      type: ListingAttributeType.select,
      options: [
        option('apartment', 'Apartment', 'شقة'),
        option('villa', 'Villa', 'فيلا'),
        option('house', 'House', 'بيت'),
        option('land', 'Land', 'أرض'),
        option('commercial', 'Commercial Property', 'عقار تجاري'),
        option('office', 'Office', 'مكتب'),
        option('shop', 'Shop', 'محل'),
        option('warehouse', 'Warehouse', 'مستودع'),
        option('building', 'Building', 'عمارة'),
        option('chalet', 'Chalet', 'شاليه'),
      ],
    ),
    const ListingAttribute(
      key: 'bedrooms',
      labelEn: 'Bedrooms',
      labelAr: 'غرف النوم',
      type: ListingAttributeType.integer,
      min: 0,
      max: 50,
      isRequired: false,
    ),
    const ListingAttribute(
      key: 'bathrooms',
      labelEn: 'Bathrooms',
      labelAr: 'دورات المياه',
      type: ListingAttributeType.integer,
      min: 0,
      max: 50,
      isRequired: false,
    ),
    const ListingAttribute(
      key: 'area_sqm',
      labelEn: 'Area',
      labelAr: 'المساحة',
      type: ListingAttributeType.number,
      min: 1,
      max: 10000000,
      isRequired: false,
    ),
    ListingAttribute(
      key: 'furnishing',
      labelEn: 'Furnishing',
      labelAr: 'التأثيث',
      type: ListingAttributeType.select,
      options: [
        option('furnished', 'Furnished', 'مفروش'),
        option('semi-furnished', 'Semi-furnished', 'نصف مفروش'),
        option('unfurnished', 'Unfurnished', 'غير مفروش'),
      ],
    ),
  ];
}

/// Compact brand, model, and year filters for vehicle sale feeds.
bool showsVehicleQuickFilters(String? slug) =>
    slug != null && _vehicleSaleFilters.contains(slug);

/// Sale, rent, or exchange when the category already chose the transaction.
String? realEstateTransactionSlug(String? slug) {
  if (slug == null) return null;
  if (slug == 'real-estate-sale' || slug.startsWith('real-estate-sale-')) {
    return 'sale';
  }
  if (slug == 'real-estate-rent' || slug.startsWith('real-estate-rent-')) {
    return 'rent';
  }
  if (slug == 'real-estate-exchange' ||
      slug.startsWith('real-estate-exchange-')) {
    return 'exchange';
  }
  return null;
}

/// A leaf that already names one property type. Wanted and Other stay open.
String? impliedRealEstatePropertyType(String? slug) {
  return switch (slug) {
    'real-estate-sale-house' || 'real-estate-rent-house' => 'house',
    'real-estate-sale-apartment' || 'real-estate-rent-apartment' => 'apartment',
    'real-estate-sale-land' => 'land',
    'real-estate-sale-commercial' || 'real-estate-rent-commercial' =>
      'commercial',
    'real-estate-sale-chalet' || 'real-estate-rent-chalet' => 'chalet',
    'real-estate-sale-farm' || 'real-estate-rent-farm' => 'farm',
    'real-estate-sale-building' || 'real-estate-rent-building' => 'building',
    'real-estate-rent-floor' => 'floor',
    'real-estate-exchange-plots' => 'plot',
    'real-estate-apartments' => 'apartment',
    'real-estate-villas' => 'house',
    'real-estate-land' => 'land',
    'real-estate-offices' => 'commercial',
    'real-estate-chalets' => 'chalet',
    _ => null,
  };
}

/// Vacant land and residential plots are filtered by area, not rooms.
bool realEstateAreaOnly(String? slug) {
  return slug == 'real-estate-sale-land' ||
      slug == 'real-estate-land' ||
      slug == 'real-estate-exchange-plots';
}

const int listingQuickFilterLimit = 4;

/// Attribute chips shown on an advertisement screen.
///
/// Vehicle sale screens keep their own brand, model, and year row.
/// A Real Estate transaction or leaf does not ask for that choice again.
List<String> listingQuickFilterKeys(String? slug) {
  if (slug == null || slug.isEmpty || showsVehicleQuickFilters(slug)) {
    return const [];
  }
  final allowed = browseFilterKeys(slug).toSet();
  if (allowed.isEmpty) return const [];
  final purposeFixed = realEstateTransactionSlug(slug) != null;
  final typeFixed = impliedRealEstatePropertyType(slug) != null;
  final areaOnly = realEstateAreaOnly(slug);
  const preferred = [
    'listing_purpose',
    'property_type',
    'bedrooms',
    'bathrooms',
    'area_sqm',
    'furnished',
    'manufacturer',
    'brand',
    'model',
    'storage',
    'size',
    'job_classification',
    'employment_type',
    'work_mode',
    'service_type',
    'specialty',
    'species',
    'breed',
    'membership_type',
    'equipment_type',
    'offer_type',
    'product_type',
    'furniture_type',
    'screen_size',
  ];
  final picked = <String>[];
  for (final key in preferred) {
    if (!allowed.contains(key)) continue;
    if (key == 'listing_purpose' && purposeFixed) continue;
    if (key == 'property_type' && typeFixed) continue;
    if (areaOnly &&
        (key == 'bedrooms' || key == 'bathrooms' || key == 'furnished')) {
      continue;
    }
    if (key == 'furnishing') continue;
    picked.add(key);
    if (picked.length == listingQuickFilterLimit) break;
  }
  return picked;
}

bool listingQuickFiltersShowCondition(String? slug) {
  if (slug == null || showsVehicleQuickFilters(slug)) return false;
  if (isJobListingSlug(slug)) return false;
  if (slug == 'services' ||
      slug.startsWith('services-') ||
      slug.endsWith('-services')) {
    return false;
  }
  if (slug.startsWith('contracting-')) return false;
  if (slug == 'real-estate' || slug.startsWith('real-estate-')) return false;
  return listingQuickFilterKeys(slug).isNotEmpty;
}

bool listingQuickFiltersShowPrice(String? slug) {
  if (slug == null || showsVehicleQuickFilters(slug) || isJobListingSlug(slug)) {
    return false;
  }
  if (slug == 'services' ||
      slug.startsWith('services-') ||
      slug.endsWith('-services')) {
    return false;
  }
  return listingQuickFilterKeys(slug).isNotEmpty ||
      listingQuickFiltersShowCondition(slug);
}

/// Minimum price choices in KWD. Real Estate uses larger steps.
List<num> listingQuickPriceMinimums(String? slug) {
  if (slug == 'real-estate' || (slug?.startsWith('real-estate-') ?? false)) {
    return const [20000, 50000, 100000, 200000, 300000, 500000];
  }
  return const [5, 20, 50, 100, 250, 500];
}

List<num> listingQuickMinimumChoices(String key) {
  return switch (key) {
    'bedrooms' || 'bathrooms' => const [1, 2, 3, 4, 5, 6],
    'area_sqm' => const [100, 200, 300, 400, 500, 750, 1000],
    _ => const [],
  };
}

const int vehicleQuickYearNewest = 2027;
const int vehicleQuickYearOldest = 1900;

/// Every manufacturing year from 2027 down through 1900.
List<int> vehicleQuickYears() => [
  for (var year = vehicleQuickYearNewest; year >= vehicleQuickYearOldest; year--)
    year,
];

/// Drops brand, model, and year. Price and other advanced filters stay.
BrowseCriteria withoutVehicleQuickFilters(BrowseCriteria value) {
  return BrowseCriteria(
    minPrice: value.minPrice,
    maxPrice: value.maxPrice,
    condition: value.condition,
    equals: {
      for (final entry in value.equals.entries)
        if (entry.key != 'make' && entry.key != 'model' && entry.key != 'year')
          entry.key: entry.value,
    },
    minimums: value.minimums,
  );
}

const _vehicleSaleFilters = <String>{
  'vehicles',
  'vehicles-cars',
  'vehicles-new-cars',
  'vehicles-used-cars',
  'vehicles-classic-cars',
  'vehicles-scrap-cars',
  'vehicles-wanted-cars',
  'vehicles-motorcycles',
  'vehicles-trucks',
  'vehicles-boats',
  'vehicles-jet-skis',
  'vehicles-heavy-equipment',
  'vehicles-food-trucks',
};

/// Stored attribute keys that a category feed can actually filter.
///
/// The lists follow the attribute catalog saved with each category. A key
/// that the category does not store is omitted.
List<String> browseFilterKeys(String? slug) {
  if (slug == null || slug.isEmpty) return const [];
  if (slug == 'electronics-computer-components' ||
      slug.startsWith('electronics-pc-')) {
    return const ['manufacturer', 'model'];
  }
  if (_vehicleSaleFilters.contains(slug)) {
    final road = slug != 'vehicles-boats' && slug != 'vehicles-jet-skis';
    return [
      'make',
      'model',
      'year',
      if (road) 'mileage_km',
      if (road) 'transmission',
      if (road) 'fuel_type',
    ];
  }
  if (slug == 'real-estate' || slug.startsWith('real-estate-')) {
    return const [
      'listing_purpose',
      'property_type',
      'bedrooms',
      'bathrooms',
      'area_sqm',
      'furnished',
      'furnishing',
    ];
  }
  const electronics = <String, List<String>>{
    'electronics': ['brand'],
    'electronics-phones': ['manufacturer', 'model', 'storage', 'ram'],
    'electronics-iphone': ['manufacturer', 'model', 'storage', 'ram'],
    'electronics-samsung': ['manufacturer', 'model', 'storage', 'ram'],
    'electronics-huawei': ['manufacturer', 'model', 'storage', 'ram'],
    'electronics-xiaomi': ['manufacturer', 'model', 'storage', 'ram'],
    'electronics-phones-other': ['manufacturer', 'model', 'storage', 'ram'],
    'electronics-phone-accessories': ['manufacturer', 'model'],
    'electronics-tablets': [
      'manufacturer',
      'model',
      'processor',
      'ram',
      'storage',
      'screen_size',
    ],
    'electronics-laptops': [
      'manufacturer',
      'model',
      'processor',
      'ram',
      'storage',
      'screen_size',
    ],
    'electronics-pcs': ['manufacturer', 'model', 'processor', 'ram', 'storage'],
    'electronics-desktops': ['platform', 'edition', 'storage'],
    'electronics-computer-accessories': ['manufacturer', 'model'],
    'electronics-monitors': ['manufacturer', 'model', 'screen_size'],
    'electronics-security-cameras': ['manufacturer', 'model'],
    'electronics-digital-cameras': ['manufacturer', 'model'],
    'electronics-professional-cameras': ['manufacturer', 'model'],
    'electronics-playstation': ['platform', 'edition', 'storage'],
    'electronics-nintendo-switch': ['platform', 'edition', 'storage'],
    'electronics-xbox': ['platform', 'edition', 'storage'],
    'electronics-appliances': ['manufacturer', 'model'],
    'electronics-headphones': ['manufacturer', 'model'],
    'electronics-smartwatches': ['manufacturer', 'model'],
    'electronics-routers': ['manufacturer', 'model'],
    'electronics-networking': ['manufacturer', 'model'],
    'electronics-navigation': ['manufacturer', 'model'],
    'electronics-printers': ['manufacturer', 'model'],
    'electronics-receivers': ['manufacturer', 'model'],
    'electronics-other': ['manufacturer', 'model'],
    'electronics-televisions': ['manufacturer', 'model', 'screen_size'],
    'electronics-gaming': ['brand'],
    'electronics-tvs': ['brand'],
    'electronics-computers': ['brand'],
    'electronics-cameras': ['brand'],
    'electronics-phone-numbers': ['brand'],
    'electronics-wanted': ['brand'],
    'electronics-services': ['service_area', 'pricing_method', 'availability'],
    'electronics-repair': ['service_area', 'pricing_method', 'availability'],
  };
  final electronic = electronics[slug];
  if (electronic != null) return electronic;
  if (slug.startsWith('contracting-')) {
    return const [
      'service_area',
      'specialty',
      'pricing_method',
      'availability',
      'experience_years',
    ];
  }
  if (slug == 'services' || slug.startsWith('services-')) {
    return const [
      'service_type',
      'specialty',
      'service_location',
      'pricing_method',
      'availability',
    ];
  }
  const camping = {
    'camping-bouncy-castles',
    'camping-tents',
    'camping-trips',
    'camping-cabins',
    'camping-rentals',
    'camping-generators',
    'camping-solar',
    'camping-satellite',
    'camping-fishing',
    'camping-supplies',
    'camping-charcoal',
    'camping-firewood',
    'camping-other',
  };
  if (camping.contains(slug)) {
    return const ['manufacturer', 'product_type', 'offer_type', 'availability'];
  }
  const sportsVenues = {'sports-gyms', 'sports-resorts', 'sports-fields'};
  if (sportsVenues.contains(slug)) return const ['membership_type'];
  const sportsGear = {
    'sports-football',
    'sports-padel',
    'sports-bicycles',
    'sports-hunting',
    'sports-fishing',
    'sports-sportswear',
    'sports-equipment',
    'sports-other',
  };
  if (sportsGear.contains(slug)) {
    return const ['manufacturer', 'equipment_type', 'size'];
  }
  if (slug == 'fashion-shoes' ||
      slug == 'fashion-bags' ||
      slug == 'fashion-accessories') {
    return const ['size'];
  }
  if (slug == 'fashion-clothing' ||
      slug == 'fashion-kids' ||
      slug == 'fashion-family') {
    return const ['size'];
  }
  final catalog = expandedCategoryCatalog(slug);
  if (catalog == null) return const [];
  const textKeys = {
    'manufacturer',
    'model',
    'processor',
    'brand',
    'product_type',
    'service_type',
    'specialty',
    'screen_size',
    'edition',
    'subject',
    'size',
    'species',
    'breed',
    'area',
    'service_area',
    'dimensions',
    'material',
    'furniture_type',
    'item_type',
    'color',
  };
  return [
    for (final field in catalog)
      if (field.type == ListingAttributeType.select ||
          field.type == ListingAttributeType.number ||
          field.type == ListingAttributeType.integer ||
          textKeys.contains(field.key))
        if (field.key != 'health_description' &&
            field.key != 'vaccination_details' &&
            field.key != 'pedigree_details' &&
            field.key != 'authenticity_note')
          field.key,
  ];
}

/// Drops stored filters that the newly selected category does not support.
BrowseCriteria browseCriteriaForSlug(String? slug, BrowseCriteria value) {
  final allowed = browseFilterKeys(slug).toSet();
  final jobs = slug == jobVacancySlug || slug == jobSeekerSlug;
  final services =
      slug == 'services' ||
      (slug?.startsWith('services-') ?? false) ||
      (slug?.endsWith('-services') ?? false);
  return BrowseCriteria(
    minPrice: jobs ? null : value.minPrice,
    maxPrice: jobs ? null : value.maxPrice,
    condition: jobs || services ? null : value.condition,
    equals: {
      for (final entry in value.equals.entries)
        if (allowed.contains(entry.key)) entry.key: entry.value,
    },
    minimums: {
      for (final entry in value.minimums.entries)
        if (allowed.contains(entry.key)) entry.key: entry.value,
    },
  );
}

class BrowseCriteria {
  const BrowseCriteria({
    this.minPrice,
    this.maxPrice,
    this.condition,
    this.equals = const {},
    this.minimums = const {},
  });

  final num? minPrice;
  final num? maxPrice;
  final String? condition;
  final Map<String, String> equals;
  final Map<String, num> minimums;

  static const empty = BrowseCriteria();

  bool get isActive =>
      minPrice != null ||
      maxPrice != null ||
      (condition != null && condition!.isNotEmpty) ||
      equals.isNotEmpty ||
      minimums.isNotEmpty;

  bool get hasInvalidRange =>
      minPrice != null && maxPrice != null && minPrice! > maxPrice!;

  Map<String, Object?> encode() => {
    'minPrice': minPrice,
    'maxPrice': maxPrice,
    'condition': condition,
    'equals': equals,
    'minimums': minimums,
  };

  static BrowseCriteria decode(String? raw) {
    if (raw == null || raw.isEmpty) return BrowseCriteria.empty;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return BrowseCriteria.empty;
    Map<String, String> texts(Object? value) => {
      if (value is Map)
        for (final entry in value.entries)
          if (entry.value != null && '${entry.value}'.isNotEmpty)
            '${entry.key}': '${entry.value}',
    };
    Map<String, num> numbers(Object? value) => {
      if (value is Map)
        for (final entry in value.entries)
          if (num.tryParse('${entry.value}') != null)
            '${entry.key}': num.parse('${entry.value}'),
    };
    return BrowseCriteria(
      minPrice: num.tryParse('${decoded['minPrice']}'),
      maxPrice: num.tryParse('${decoded['maxPrice']}'),
      condition: decoded['condition'] is String
          ? decoded['condition'] as String
          : null,
      equals: texts(decoded['equals']),
      minimums: numbers(decoded['minimums']),
    );
  }

  /// Values sent to the database. Year is numeric, matching stored vehicle data.
  Map<String, Object> containment() {
    final values = <String, Object>{};
    for (final entry in equals.entries) {
      if (entry.value.isEmpty) continue;
      if (entry.key == 'year') {
        final year = int.tryParse(entry.value);
        if (year != null) values['year'] = year;
      } else if (entry.key == 'furnished') {
        if (entry.value == 'true' || entry.value == 'false') {
          values['furnished'] = entry.value == 'true';
        }
      } else {
        values[entry.key] = entry.value;
      }
    }
    return values;
  }

  Map<String, Object> ranges() => {
    for (final entry in minimums.entries) entry.key: {'min': entry.value},
  };
}

class JobSearchCriteria {
  const JobSearchCriteria({
    this.classification,
    this.employmentType,
    this.workMode,
    this.qualification,
    this.experience,
    this.experienceMin,
    this.availability,
    this.skill,
    this.applicationStatus,
    this.salaryMin,
    this.salaryMax,
    this.vacancy = true,
  });

  final String? classification;
  final String? employmentType;
  final String? workMode;
  final String? qualification;
  final String? experience;
  final num? experienceMin;
  final String? availability;
  final String? skill;
  final String? applicationStatus;
  final num? salaryMin;
  final num? salaryMax;
  final bool vacancy;

  static const empty = JobSearchCriteria();

  bool get isActive =>
      classification != null ||
      employmentType != null ||
      workMode != null ||
      qualification != null ||
      experience != null ||
      experienceMin != null ||
      availability != null ||
      skill != null ||
      applicationStatus != null ||
      salaryMin != null ||
      salaryMax != null;

  bool get hasInvalidSalary =>
      salaryMin != null && salaryMax != null && salaryMin! > salaryMax!;

  Map<String, Object?> encode() => {
    'classification': classification,
    'employmentType': employmentType,
    'workMode': workMode,
    'qualification': qualification,
    'experience': experience,
    'experienceMin': experienceMin,
    'availability': availability,
    'skill': skill,
    'applicationStatus': applicationStatus,
    'salaryMin': salaryMin,
    'salaryMax': salaryMax,
    'vacancy': vacancy,
  };

  Map<String, Object> containment() {
    final values = <String, Object>{
      'job_classification': ?classification,
      'employment_type': ?employmentType,
      'work_mode': ?workMode,
      'qualification': ?qualification,
      if (experience != null && vacancy) 'experience_band': experience!,
      if (!vacancy && availability != null) 'availability': availability!,
      if (!vacancy && skill != null) 'skills': [skill!],
      if (vacancy && applicationStatus != null)
        'application_status': applicationStatus!,
    };
    return values;
  }

  Map<String, Object> ranges() {
    final values = <String, Object>{};
    if (salaryMin != null) {
      values['salary_max'] = {'min': salaryMin};
    }
    if (salaryMax != null) {
      values['salary_min'] = {'max': salaryMax};
    }
    if (experienceMin != null) {
      values['experience_years'] = {'min': experienceMin};
    }
    return values;
  }
}

List<ListingAttribute>? expandedCategoryCatalog(String? slug) {
  final profile = _profiles[slug];
  if (profile == null) return null;
  return _fields[profile];
}

enum _Profile {
  animal,
  animalGoods,
  animalService,
  menswear,
  mensShoes,
  accessory,
  personalCare,
  womenswear,
  womensShoes,
  bag,
  cosmetics,
  childWear,
  childShoes,
  childGoods,
  gift,
  furniture,
  furnitureWanted,
  furnitureService,
  schoolGoods,
  teaching,
  miscGoods,
  miscService,
  lostFound,
  vacancy,
  seeker,
}

const _profiles = <String, _Profile>{
  'animals-dogs': _Profile.animal,
  'animals-cats': _Profile.animal,
  'animals-birds': _Profile.animal,
  'animals-horses': _Profile.animal,
  'animals-livestock': _Profile.animal,
  'animals-camels': _Profile.animal,
  'animals-other': _Profile.animal,
  'animals-equipment': _Profile.animalGoods,
  'animals-feed': _Profile.animalGoods,
  'animals-dog-services': _Profile.animalService,
  'animals-horse-services': _Profile.animalService,
  'animals-livestock-services': _Profile.animalService,
  'fashion-dishdasha': _Profile.menswear,
  'fashion-ghutra': _Profile.menswear,
  'fashion-agal': _Profile.menswear,
  'fashion-gahfiya': _Profile.menswear,
  'fashion-bisht': _Profile.menswear,
  'fashion-shirts': _Profile.menswear,
  'fashion-tshirts': _Profile.menswear,
  'fashion-pants': _Profile.menswear,
  'fashion-jackets': _Profile.menswear,
  'fashion-socks': _Profile.menswear,
  'fashion-hoodies': _Profile.menswear,
  'fashion-pullovers': _Profile.menswear,
  'fashion-sweatshirts': _Profile.menswear,
  'fashion-mens-shoes': _Profile.mensShoes,
  'fashion-mens-accessories': _Profile.accessory,
  'fashion-personal-care': _Profile.personalCare,
  'fashion-womens-clothing': _Profile.womenswear,
  'fashion-womens-shoes': _Profile.womensShoes,
  'fashion-womens-bags': _Profile.bag,
  'fashion-cosmetics': _Profile.cosmetics,
  'fashion-womens-accessories': _Profile.accessory,
  'fashion-childrens-clothing': _Profile.childWear,
  'fashion-childrens-shoes': _Profile.childShoes,
  'fashion-toys': _Profile.childGoods,
  'fashion-baby-supplies': _Profile.childGoods,
  'fashion-family-supplies': _Profile.childGoods,
  'fashion-family-other': _Profile.childGoods,
  'gifts-flowers': _Profile.gift,
  'gifts-prayer-beads': _Profile.gift,
  'gifts-rings': _Profile.gift,
  'gifts-gemstones': _Profile.gift,
  'gifts-wallets': _Profile.gift,
  'gifts-watches': _Profile.gift,
  'gifts-pens': _Profile.gift,
  'gifts-perfumes': _Profile.gift,
  'gifts-glasses': _Profile.gift,
  'gifts-bags': _Profile.gift,
  'gifts-art': _Profile.gift,
  'gifts-collectibles': _Profile.gift,
  'gifts-incense': _Profile.gift,
  'gifts-other': _Profile.gift,
  'furniture-bedroom': _Profile.furniture,
  'furniture-living': _Profile.furniture,
  'furniture-tables': _Profile.furniture,
  'furniture-diwaniya': _Profile.furniture,
  'furniture-kitchens': _Profile.furniture,
  'furniture-decoration': _Profile.furniture,
  'furniture-housewares': _Profile.furniture,
  'furniture-office': _Profile.furniture,
  'furniture-curtains': _Profile.furniture,
  'furniture-rugs': _Profile.furniture,
  'furniture-carpets': _Profile.furniture,
  'furniture-medical-bedding': _Profile.furniture,
  'furniture-bedcovers': _Profile.furniture,
  'furniture-other': _Profile.furniture,
  'furniture-buying': _Profile.furnitureWanted,
  'furniture-upholstery': _Profile.furnitureService,
  'education-supplies': _Profile.schoolGoods,
  'education-arabic': _Profile.teaching,
  'education-english': _Profile.teaching,
  'education-french': _Profile.teaching,
  'education-biology': _Profile.teaching,
  'education-chemistry': _Profile.teaching,
  'education-physics': _Profile.teaching,
  'education-mathematics': _Profile.teaching,
  'education-other-subjects': _Profile.teaching,
  'education-university': _Profile.teaching,
  'education-services': _Profile.teaching,
  'miscellaneous-coins': _Profile.miscGoods,
  'miscellaneous-stamps': _Profile.miscGoods,
  'miscellaneous-instruments': _Profile.miscGoods,
  'miscellaneous-books': _Profile.miscGoods,
  'miscellaneous-wholesale': _Profile.miscGoods,
  'miscellaneous-other': _Profile.miscGoods,
  'miscellaneous-printing': _Profile.miscService,
  'miscellaneous-lost-found': _Profile.lostFound,
  jobVacancySlug: _Profile.vacancy,
  jobSeekerSlug: _Profile.seeker,
};

ListingAttribute _text(
  String key,
  String en,
  String ar, {
  bool required = false,
}) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.text,
    isRequired: required,
  );
}

ListingAttribute _number(
  String key,
  String en,
  String ar, {
  num? min,
  num? max,
}) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.number,
    min: min,
    max: max,
    isRequired: false,
  );
}

ListingAttribute _integer(
  String key,
  String en,
  String ar, {
  num? min,
  num? max,
}) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.integer,
    min: min,
    max: max,
    isRequired: false,
  );
}

ListingAttribute _date(String key, String en, String ar) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.date,
    isRequired: false,
  );
}

ListingAttribute _select(
  String key,
  String en,
  String ar,
  List<ListingAttributeOption> options, {
  bool required = false,
}) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.select,
    options: options,
    isRequired: required,
  );
}

ListingAttribute _multi(
  String key,
  String en,
  String ar,
  List<ListingAttributeOption> options,
) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.multiSelect,
    options: options,
    isRequired: false,
  );
}

ListingAttributeOption _option(String value, String en, String ar) {
  return ListingAttributeOption(value: value, labelEn: en, labelAr: ar);
}

final _sex = _select('sex', 'Sex', 'الجنس', [
  _option('male', 'Male', 'ذكر'),
  _option('female', 'Female', 'أنثى'),
  _option('unknown', 'Unknown', 'غير محدد'),
]);

final _clothingSizes = _select('size', 'Size', 'المقاس', [
  for (final size in ['xs', 's', 'm', 'l', 'xl', 'xxl', 'xxxl'])
    _option(size, size.toUpperCase(), size.toUpperCase()),
  for (final size in [36, 38, 40, 42, 44, 46, 48, 50, 52, 54, 56, 58])
    _option('$size', '$size', '$size'),
  _option('other', 'Other', 'أخرى'),
]);

final _womenSizes = _select('size', 'Size', 'المقاس', [
  for (final size in ['s', 'm', 'l', 'xl', 'xxl', 'xxxl'])
    _option(size, size.toUpperCase(), size.toUpperCase()),
  for (final size in [34, 36, 38, 40, 42, 44, 46, 48, 50])
    _option('$size', '$size', '$size'),
  _option('one-size', 'One Size', 'مقاس واحد'),
  _option('other', 'Other', 'أخرى'),
]);

final _shoeSizes = _select('shoe_size', 'Shoe size', 'مقاس الحذاء', [
  for (var size = 35; size <= 48; size++) _option('$size', '$size', '$size'),
  _option('other', 'Other', 'أخرى'),
]);

final _childSizes = _select('size', 'Size', 'المقاس', [
  _option('newborn', 'Newborn', 'حديث الولادة'),
  _option('0-3m', '0–3 months', '0–3 أشهر'),
  _option('3-6m', '3–6 months', '3–6 أشهر'),
  _option('6-12m', '6–12 months', '6–12 شهراً'),
  _option('1-2y', '1–2 years', '1–2 سنة'),
  _option('2-3y', '2–3 years', '2–3 سنوات'),
  _option('3-4y', '3–4 years', '3–4 سنوات'),
  _option('4-6y', '4–6 years', '4–6 سنوات'),
  _option('6-8y', '6–8 years', '6–8 سنوات'),
  _option('8-10y', '8–10 years', '8–10 سنوات'),
  _option('10-12y', '10–12 years', '10–12 سنة'),
  _option('other', 'Other', 'أخرى'),
]);

final _ageGroup = _select('age_group', 'Age group', 'الفئة العمرية', [
  _option('infant', 'Infant', 'رضيع'),
  _option('toddler', 'Toddler', 'طفل صغير'),
  _option('child', 'Child', 'طفل'),
  _option('teen', 'Teen', 'يافع'),
]);

final _brand = _text('brand', 'Brand', 'الماركة');
final _gender = _select('gender', 'Gender', 'الفئة', [
  _option('women', 'Women', 'نسائي'),
  _option('men', 'Men', 'رجالي'),
  _option('kids', 'Kids', 'أطفال'),
  _option('unisex', 'Unisex', 'للجنسين'),
]);
final _color = _text('color', 'Color', 'اللون');
final _material = _text('material', 'Material', 'الخامة');
final _classifications =
    _select('job_classification', 'Job classification', 'تصنيف الوظيفة', [
      _option('accounting', 'Accounting', 'محاسبة'),
      _option('administration', 'Administration', 'إدارة'),
      _option('technology', 'Technology', 'تقنية'),
      _option('architecture', 'Architecture', 'عمارة'),
      _option('engineering', 'Engineering', 'هندسة'),
      _option('manufacturing', 'Manufacturing', 'تصنيع'),
      _option('medicine', 'Medicine', 'طب'),
      _option('healthcare', 'Healthcare', 'رعاية صحية'),
      _option('freelance', 'Freelance', 'عمل حر'),
      _option('restaurants', 'Restaurants', 'مطاعم'),
      _option('hospitality', 'Hospitality', 'ضيافة'),
      _option('drivers', 'Drivers', 'سائقون'),
      _option('law', 'Law', 'قانون'),
      _option('marketing', 'Marketing', 'تسويق'),
      _option('human-resources', 'Human Resources', 'موارد بشرية'),
      _option('cashier', 'Cashier', 'كاشير'),
      _option('secretarial', 'Secretarial', 'سكرتارية'),
      _option('sales', 'Sales', 'مبيعات'),
      _option('other', 'Other', 'أخرى'),
    ]);

final _salaryType = _select('salary_type', 'Salary', 'الراتب', [
  _option('fixed', 'Fixed salary', 'راتب ثابت'),
  _option('range', 'Salary range', 'نطاق راتب'),
  _option('negotiable', 'Negotiable', 'قابل للتفاوض'),
]);

final _hours = _text('working_hours', 'Working hours', 'ساعات العمل');
final _employment =
    _select('employment_type', 'Employment type', 'نوع الدوام', [
      _option('full-time', 'Full-time', 'دوام كامل'),
      _option('part-time', 'Part-time', 'دوام جزئي'),
    ]);
final _qualification = _select('qualification', 'Qualification', 'المؤهل', [
  _option('secondary', 'Secondary School', 'ثانوية'),
  _option('diploma', 'Diploma', 'دبلوم'),
  _option('bachelor', 'Bachelor’s', 'بكالوريوس'),
  _option('master', 'Master’s', 'ماجستير'),
  _option('phd', 'PhD', 'دكتوراه'),
  _option('other', 'Other', 'أخرى'),
]);
final _workMode = _select('work_mode', 'Work mode', 'طريقة العمل', [
  _option('on-site', 'On-site', 'حضوري'),
  _option('remote', 'Remote', 'عن بعد'),
  _option('hybrid', 'Hybrid', 'مختلط'),
]);
final _experienceBand = _select('experience_band', 'Experience', 'الخبرة', [
  _option('none', 'No experience', 'بدون خبرة'),
  _option('1-2', '1–2 years', '1–2 سنة'),
  _option('3-5', '3–5 years', '3–5 سنوات'),
  _option('5-plus', 'More than 5 years', 'أكثر من 5 سنوات'),
]);
final _skills = _multi('skills', 'Skills', 'المهارات', [
  _option('communication', 'Communication', 'تواصل'),
  _option('customer-service', 'Customer service', 'خدمة عملاء'),
  _option('office', 'Office software', 'برامج مكتبية'),
  _option('accounting', 'Accounting', 'محاسبة'),
  _option('sales', 'Sales', 'مبيعات'),
  _option('driving', 'Driving', 'قيادة'),
  _option('cooking', 'Cooking', 'طبخ'),
  _option('programming', 'Programming', 'برمجة'),
  _option('design', 'Design', 'تصميم'),
  _option('management', 'Management', 'إدارة'),
  _option('other', 'Other', 'أخرى'),
]);
const jobLanguageCodes = ['arabic', 'english', 'french'];

const jobProficiencyCodes = ['beginner', 'intermediate', 'advanced', 'fluent'];

/// Older saved levels still display. They are kept until the seller changes them.
String? jobLanguageCode(String stored) {
  final separator = stored.indexOf('-');
  if (separator <= 0) return null;
  final language = stored.substring(0, separator);
  return jobLanguageCodes.contains(language) ? language : null;
}

String? jobProficiencyCode(String stored) {
  final separator = stored.indexOf('-');
  if (separator < 0 || separator == stored.length - 1) return null;
  final level = stored.substring(separator + 1);
  return switch (level) {
    'basic' => 'beginner',
    'native' => 'fluent',
    'beginner' || 'intermediate' || 'advanced' || 'fluent' => level,
    _ => null,
  };
}

Map<String, String> jobLanguagesFromStored(Iterable<String> stored) {
  final selected = <String, String>{};
  for (final value in stored) {
    final language = jobLanguageCode(value);
    final level = jobProficiencyCode(value);
    if (language == null || level == null) continue;
    selected[language] = level;
  }
  return selected;
}

List<String> jobLanguagesToStored(
  Map<String, String> selected,
  Iterable<String> original,
) {
  final previous = <String, String>{};
  for (final value in original) {
    final language = jobLanguageCode(value);
    if (language != null) previous[language] = value;
  }
  return [
    for (final language in jobLanguageCodes)
      if (selected[language] != null)
        if (jobProficiencyCode(previous[language] ?? '') == selected[language])
          previous[language]!
        else
          '$language-${selected[language]}',
  ];
}

/// Readable text for a nationality that may already be free text or a saved list.
String nationalityFieldText(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed == 'undisclosed' ? '' : trimmed;
  }
  if (value is List) {
    return [
      for (final item in value)
        if ('$item'.trim().isNotEmpty) '$item'.trim(),
    ].join(', ');
  }
  return '';
}

final _languages = _multi(
  'languages',
  'Languages and proficiency',
  'اللغات ومستواها',
  [
    for (final language in [
      ('arabic', 'Arabic', 'العربية'),
      ('english', 'English', 'الإنجليزية'),
      ('french', 'French', 'الفرنسية'),
    ])
      for (final level in [
        ('beginner', 'Beginner', 'مبتدئ'),
        ('intermediate', 'Intermediate', 'متوسط'),
        ('advanced', 'Advanced', 'متقدم'),
        ('fluent', 'Fluent', 'طليق'),
        ('basic', 'Beginner', 'مبتدئ'),
        ('native', 'Fluent', 'طليق'),
      ])
        _option(
          '${language.$1}-${level.$1}',
          '${language.$2} — ${level.$2}',
          '${language.$3} — ${level.$3}',
        ),
  ],
);
final _benefits = _multi('benefits', 'Benefits', 'المزايا', [
  _option('health-insurance', 'Health Insurance', 'تأمين صحي'),
  _option('housing', 'Housing', 'سكن'),
  _option('transportation', 'Transportation', 'مواصلات'),
  _option('commissions', 'Commissions', 'عمولات'),
  _option('custom', 'Custom Benefits', 'مزايا أخرى'),
]);
final _contract = _select('contract_type', 'Contract type', 'نوع العقد', [
  _option('permanent', 'Permanent', 'دائم'),
  _option('temporary', 'Temporary', 'مؤقت'),
  _option('seasonal', 'Seasonal', 'موسمي'),
  _option('internship', 'Internship', 'تدريب'),
]);
final _nationality = _text('nationality', 'Nationality', 'الجنسية');

final _fields = <_Profile, List<ListingAttribute>>{
  _Profile.animal: [
    _text('species', 'Species', 'النوع'),
    _text('breed', 'Breed', 'السلالة'),
    _text('age', 'Age', 'العمر'),
    _sex,
    _integer('quantity', 'Quantity', 'العدد', min: 1, max: 10000),
    _color,
    _text('health_description', 'Health description', 'وصف الحالة الصحية'),
    _text('vaccination_details', 'Vaccination details', 'تفاصيل التطعيم'),
    _text('pedigree_details', 'Pedigree details', 'تفاصيل النسب'),
  ],
  _Profile.animalGoods: [
    _text('item_type', 'Item type', 'نوع المنتج'),
    _brand,
    _integer('quantity', 'Quantity', 'الكمية', min: 1, max: 100000),
    _material,
  ],
  _Profile.animalService: [
    _text('service_area', 'Service area', 'نطاق الخدمة'),
    _select('pricing_method', 'Pricing method', 'طريقة التسعير', [
      _option('fixed', 'Fixed price', 'سعر ثابت'),
      _option('quotation', 'Quotation', 'حسب المعاينة'),
    ]),
    _text('availability', 'Availability', 'التوفر'),
  ],
  _Profile.menswear: [_brand, _gender, _clothingSizes, _color, _material],
  _Profile.mensShoes: [_brand, _gender, _shoeSizes, _color, _material],
  _Profile.womenswear: [_brand, _gender, _womenSizes, _color, _material],
  _Profile.womensShoes: [_brand, _gender, _shoeSizes, _color, _material],
  _Profile.bag: [
    _brand,
    _gender,
    _text('size', 'Size', 'المقاس'),
    _color,
    _material,
  ],
  _Profile.accessory: [
    _brand,
    _text('size', 'Size', 'المقاس'),
    _color,
    _material,
  ],
  _Profile.personalCare: [_brand, _color],
  _Profile.cosmetics: [_brand, _color],
  _Profile.childWear: [
    _ageGroup,
    _brand,
    _gender,
    _childSizes,
    _color,
    _material,
  ],
  _Profile.childShoes: [_ageGroup, _shoeSizes, _brand, _color],
  _Profile.childGoods: [_ageGroup, _brand, _color],
  _Profile.gift: [
    _brand,
    _material,
    _color,
    _text('size', 'Size', 'المقاس'),
    _text('authenticity_note', 'Authenticity information', 'معلومات الأصالة'),
  ],
  _Profile.furniture: [
    _brand,
    _text('furniture_type', 'Furniture type', 'نوع الأثاث'),
    _text('dimensions', 'Dimensions', 'الأبعاد'),
    _material,
    _color,
    _integer('quantity', 'Quantity', 'الكمية', min: 1, max: 10000),
    _select('delivery_available', 'Delivery', 'التوصيل', [
      _option('yes', 'Available', 'متاح'),
      _option('no', 'Not available', 'غير متاح'),
    ]),
    _select('assembly_available', 'Assembly', 'التركيب', [
      _option('yes', 'Available', 'متاح'),
      _option('no', 'Not available', 'غير متاح'),
    ]),
  ],
  _Profile.furnitureWanted: [
    _text('furniture_type', 'Furniture type', 'نوع الأثاث'),
    _integer('quantity', 'Quantity', 'الكمية', min: 1, max: 10000),
    _color,
  ],
  _Profile.furnitureService: [
    _text('service_area', 'Service area', 'نطاق الخدمة'),
    _select('pricing_method', 'Pricing method', 'طريقة التسعير', [
      _option('fixed', 'Fixed price', 'سعر ثابت'),
      _option('quotation', 'Quotation', 'حسب المعاينة'),
    ]),
    _text('availability', 'Availability', 'التوفر'),
  ],
  _Profile.schoolGoods: [
    _text('item_type', 'Item type', 'نوع المنتج'),
    _text('subject', 'Subject', 'المادة'),
    _brand,
  ],
  _Profile.teaching: [
    _select('education_level', 'Education level', 'المرحلة', [
      _option('primary', 'Primary', 'ابتدائي'),
      _option('intermediate', 'Intermediate', 'متوسط'),
      _option('secondary', 'Secondary', 'ثانوي'),
      _option('university', 'University', 'جامعي'),
      _option('other', 'Other', 'أخرى'),
    ]),
    _select('teaching_mode', 'Teaching mode', 'طريقة التدريس', [
      _option('online', 'Online', 'عن بعد'),
      _option('in-person', 'In-person', 'حضوري'),
    ]),
    _text('area', 'Area', 'المنطقة'),
    _text('session_duration', 'Session duration', 'مدة الحصة'),
    _text('schedule', 'Schedule', 'الجدول'),
    _select('pricing_method', 'Pricing method', 'طريقة التسعير', [
      _option('fixed', 'Fixed price', 'سعر ثابت'),
      _option('quotation', 'Quotation', 'حسب الاتفاق'),
    ]),
  ],
  _Profile.miscGoods: [
    _text('item_type', 'Item type', 'نوع الغرض'),
    _brand,
    _integer('quantity', 'Quantity', 'الكمية', min: 1, max: 100000),
    _material,
  ],
  _Profile.miscService: [
    _text('service_area', 'Service area', 'نطاق الخدمة'),
    _select('pricing_method', 'Pricing method', 'طريقة التسعير', [
      _option('fixed', 'Fixed price', 'سعر ثابت'),
      _option('quotation', 'Quotation', 'حسب المعاينة'),
    ]),
    _text('availability', 'Availability', 'التوفر'),
  ],
  _Profile.lostFound: [
    _text('item_type', 'Item type', 'نوع الغرض'),
    _color,
    _text('found_details', 'Details', 'التفاصيل'),
  ],
  _Profile.vacancy: [
    _classifications,
    _salaryType,
    _number('salary_min', 'Salary (KWD)', 'الراتب (د.ك)', min: 0, max: 1000000),
    _number(
      'salary_max',
      'Maximum salary (KWD)',
      'أعلى راتب (د.ك)',
      min: 0,
      max: 1000000,
    ),
    _hours,
    _employment,
    _text('working_days', 'Working days', 'أيام العمل'),
    _qualification,
    _workMode,
    _text('area', 'Area', 'المنطقة'),
    _skills,
    _text('custom_skills', 'Custom skills', 'مهارات إضافية'),
    _experienceBand,
    _date('application_deadline', 'Application deadline', 'آخر موعد للتقديم'),
    _benefits,
    _text('custom_benefits', 'Custom benefits', 'مزايا إضافية'),
    _contract,
    _select('seniority', 'Seniority', 'المستوى', [
      _option('junior', 'Junior', 'مبتدئ'),
      _option('mid', 'Mid-level', 'متوسط'),
      _option('senior', 'Senior', 'خبير'),
      _option('lead', 'Lead', 'قيادي'),
      _option('other', 'Other', 'أخرى'),
    ]),
    _languages,
    _text('company_name', 'Company name', 'اسم الشركة'),
    _nationality,
    _select('gender_preference', 'Gender preference', 'تفضيل الجنس', [
      _option('all', 'All', 'الجميع'),
      _option('male', 'Male', 'ذكر'),
      _option('female', 'Female', 'أنثى'),
    ]),
    _select('direct_contact', 'Direct contact', 'تواصل مباشر', [
      _option('yes', 'Yes', 'نعم'),
      _option('no', 'No', 'لا'),
    ]),
  ],
  _Profile.seeker: [
    _classifications,
    _salaryType,
    _number(
      'salary_min',
      'Expected salary (KWD)',
      'الراتب المتوقع (د.ك)',
      min: 0,
      max: 1000000,
    ),
    _number(
      'salary_max',
      'Maximum expected salary (KWD)',
      'أعلى راتب متوقع (د.ك)',
      min: 0,
      max: 1000000,
    ),
    _hours,
    _employment,
    _select('has_experience', 'Experience', 'الخبرة', [
      _option('no', 'No', 'لا'),
      _option('yes', 'Yes', 'نعم'),
    ]),
    _integer(
      'experience_years',
      'Years of experience',
      'سنوات الخبرة',
      min: 1,
      max: 60,
    ),
    _qualification,
    _workMode,
    _text('area', 'Preferred area', 'المنطقة المفضلة'),
    _skills,
    _text('custom_skills', 'Custom skills', 'مهارات إضافية'),
    _languages,
    _select('driving_license', 'Driving license', 'رخصة قيادة', [
      _option('yes', 'Yes', 'نعم'),
      _option('no', 'No', 'لا'),
    ]),
    _select('license_type', 'Driving license type', 'نوع الرخصة', [
      _option('private', 'Private', 'خاصة'),
      _option('light', 'Light', 'خفيفة'),
      _option('heavy', 'Heavy', 'ثقيلة'),
      _option('motorcycle', 'Motorcycle', 'دراجة'),
      _option('other', 'Other', 'أخرى'),
    ]),
    _select('availability', 'Availability', 'التوفر', [
      _option('immediately', 'Immediately', 'فوراً'),
      _option('week', 'Within One Week', 'خلال أسبوع واحد'),
      _option('month', 'Within One Month', 'خلال شهر واحد'),
      _option('date', 'Specific Date', 'تاريخ محدد'),
    ]),
    _date('available_on', 'Available on', 'متاح بتاريخ'),
    _integer('age', 'Age', 'العمر', min: 16, max: 80),
    _text('nationality_choice', 'Nationality', 'الجنسية'),
    _text('working_days', 'Preferred working days', 'أيام العمل المفضلة'),
    _contract,
    _text('summary', 'Professional summary', 'نبذة مهنية'),
  ],
};
