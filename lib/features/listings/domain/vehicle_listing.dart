import '../../categories/domain/ad_category.dart';
import '../../categories/domain/ad_subcategory.dart';
import 'listing_input.dart';
import 'listing_models.dart';
import 'vehicle_brand_origin.dart';

/// Step shown in the vehicle composer. Advanced specifications are step 2.
const int vehicleStepBasic = 1;
const int vehicleStepAdvanced = 2;

const String vehicleSpecOverview = 'overview';
const String vehicleSpecAppearance = 'appearance';
const String vehicleSpecMechanical = 'mechanical';
const String vehicleSpecEquipment = 'equipment';
const String vehicleSpecSale = 'sale';

const String inspectionBucket = 'listing-inspections';
const int inspectionMaxBytes = 10485760;

const Set<String> inspectionMimeTypes = {
  'application/pdf',
  'image/jpeg',
  'image/png',
  'image/webp',
};

/// Fields the seller fills before the optional specification step.
const Set<String> vehicleBasicKeys = {
  'make',
  'model',
  'year',
  'payment_method',
};

/// Stored with mileage but not shown as their own rows.
const Set<String> vehicleHiddenSpecKeys = {'mileage_value', 'mileage_unit'};

bool isVehicleListingSlug(String slug) {
  if (slug == AdCategory.vehicles.slug) return true;
  return AdSubcategory.parentOf(slug) == AdCategory.vehicles;
}

/// Car-sale leaves that keep the two-step specification form.
const Set<String> carSaleSlugs = {
  'vehicles-cars',
  'vehicles-new-cars',
  'vehicles-used-cars',
  'vehicles-classic-cars',
  'vehicles-scrap-cars',
};

bool isCarSaleSlug(String? slug) => slug != null && carSaleSlugs.contains(slug);

/// Inventory a dealership or agency can attach to its own page.
const Set<String> carBusinessListingSlugs = {
  'vehicles-new-cars',
  'vehicles-used-cars',
  'vehicles-classic-cars',
  'vehicles-scrap-cars',
};

bool linksToCarBusiness(String? slug) =>
    slug != null && carBusinessListingSlugs.contains(slug);

/// A rental car belongs only to a rental office. Sale inventory belongs
/// only to a dealership or agency.
bool listingMatchesBusiness(String? slug, String kind) {
  if (slug == null) return false;
  if (kind == 'rental') return slug == 'vehicles-rentals';
  if (kind == 'dealership' || kind == 'agency') {
    return carBusinessListingSlugs.contains(slug);
  }
  return false;
}

/// Whole vehicles whose photos can show a registration plate.
///
/// Parts, accessories, and service listings are excluded.
bool asksForPlatePrivacy(String? slug) {
  const slugs = {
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
    'vehicles-rentals',
  };
  return slug != null && slugs.contains(slug);
}

/// Fields that belong only on a vehicle sale. Phone and other catalogs must
/// not keep them when a category change leaves them in memory.
const vehicleExclusiveAttributeKeys = <String>{
  'make',
  'body_style',
  'mileage_km',
  'mileage_unit',
  'fuel_type',
  'transmission',
  'cylinders',
  'sunroof',
  'parking_sensors',
  'airbags',
  'carplay',
  'climate_seats',
  'inspection_status',
};

List<ListingAttribute> attributesForCategory(
  String slug,
  List<ListingAttribute> attributes,
) {
  if (slug == 'vehicles' ||
      slug.startsWith('vehicles-') ||
      isCarSaleSlug(slug)) {
    return attributes;
  }
  return [
    for (final attribute in attributes)
      if (!vehicleExclusiveAttributeKeys.contains(attribute.key)) attribute,
  ];
}

/// Condition stored with a car-sale group when the group itself is the condition.
String? carSaleCondition(String? slug) => switch (slug) {
  'vehicles-new-cars' => 'new',
  'vehicles-used-cars' => 'used',
  'vehicles-scrap-cars' => 'scrap',
  _ => null,
};

/// Manufacturer-origin codes for the vehicle browse flags.
///
/// Europe includes every European marque country, including Germany. The
/// codes describe the brand, not the GCC country of the advertisement.
const Map<String, List<String>> vehicleOriginFlagCodes = {
  'us': ['us'],
  'cn': ['cn'],
  'jp': ['jp'],
  'de': ['de'],
  'europe': europeanManufacturerCodes,
  'kr': ['kr'],
};

bool attributesMatchOrigin(Map<String, Object?> attributes, String flag) {
  return listingMatchesOriginFlag(attributes, flag);
}

String vehicleSpecGroup(String key) {
  return switch (key) {
    'make' || 'model' || 'year' => vehicleSpecOverview,
    'exterior_color' ||
    'interior_color' ||
    'body_condition' ||
    'seat_material' ||
    'body_style' => vehicleSpecAppearance,
    'origin' ||
    'mileage_km' ||
    'mileage_value' ||
    'mileage_unit' ||
    'transmission' ||
    'cylinders' ||
    'fuel_type' => vehicleSpecMechanical,
    'sunroof' ||
    'parking_sensors' ||
    'airbags' ||
    'navigation' ||
    'alarm' ||
    'bluetooth' ||
    'carplay' ||
    'climate_seats' ||
    'full_option' => vehicleSpecEquipment,
    _ => vehicleSpecSale,
  };
}

/// Local catalog used when the database has not been migrated yet.
///
/// Remote definitions win when they already exist, so production labels stay
/// in effect after the migration is applied.
List<ListingAttribute> vehicleAttributeCatalog() {
  ListingAttributeOption option(String value, String en, String ar) {
    return ListingAttributeOption(value: value, labelEn: en, labelAr: ar);
  }

  final colors = [
    option('white', 'White', 'أبيض'),
    option('black', 'Black', 'أسود'),
    option('silver', 'Silver', 'فضي'),
    option('grey', 'Grey', 'رمادي'),
    option('blue', 'Blue', 'أزرق'),
    option('red', 'Red', 'أحمر'),
    option('green', 'Green', 'أخضر'),
    option('brown', 'Brown', 'بني'),
    option('beige', 'Beige', 'بيج'),
    option('gold', 'Gold', 'ذهبي'),
    option('other', 'Other', 'أخرى'),
  ];
  return [
    _text('make', 'Manufacturer', 'الشركة المصنعة'),
    _text('model', 'Model', 'الطراز'),
    _number('year', 'Year', 'سنة الصنع', min: 1950, max: 2100),
    _select('payment_method', 'Payment', 'طريقة الدفع', [
      option('cash', 'Cash', 'نقداً'),
      option('installments', 'Installments', 'أقساط'),
      option('both', 'Cash or installments', 'نقداً أو أقساط'),
    ]),
    _multi('origin', 'Origin', 'بلد الصنع', _origins()),
    _number('mileage_km', 'Mileage', 'المسافة', min: 0, max: 2000000),
    _select('mileage_unit', 'Mileage unit', 'وحدة المسافة', [
      option('km', 'Kilometers', 'كيلومتر'),
      option('mi', 'Miles', 'ميل'),
    ]),
    _select('exterior_color', 'Exterior color', 'اللون الخارجي', colors),
    _select('interior_color', 'Interior color', 'اللون الداخلي', colors),
    _select('body_condition', 'Body condition', 'حالة الهيكل', [
      option('excellent', 'Excellent', 'ممتازة'),
      option('good', 'Good', 'جيدة'),
      option('fair', 'Fair', 'مقبولة'),
      option('needs_work', 'Needs work', 'تحتاج صيانة'),
    ]),
    _select('seat_material', 'Seat material', 'خامة المقاعد', [
      option('fabric', 'Fabric', 'قماش'),
      option('leather', 'Leather', 'جلد'),
      option('alcantara', 'Alcantara', 'ألكانتارا'),
      option('vinyl', 'Vinyl', 'فينيل'),
      option('other', 'Other', 'أخرى'),
    ]),
    _select('transmission', 'Transmission', 'ناقل الحركة', [
      option('automatic', 'Automatic', 'أوتوماتيك'),
      option('manual', 'Manual', 'عادي'),
    ]),
    _number('cylinders', 'Cylinders', 'عدد السلندرات', min: 0, max: 16),
    _switch('sunroof', 'Sunroof', 'فتحة سقف'),
    _select('fuel_type', 'Fuel', 'الوقود', [
      option('petrol', 'Petrol', 'بنزين'),
      option('diesel', 'Diesel', 'ديزل'),
      option('hybrid', 'Hybrid', 'هايبرد'),
      option('electric', 'Electric', 'كهربائي'),
    ]),
    _select('body_style', 'Body style', 'شكل الهيكل', [
      option('sedan', 'Sedan', 'سيدان'),
      option('suv', 'SUV', 'دفع رباعي'),
      option('coupe', 'Coupe', 'كوبيه'),
      option('hatchback', 'Hatchback', 'هاتشباك'),
      option('pickup', 'Pickup', 'بيك أب'),
      option('van', 'Van', 'فان'),
      option('wagon', 'Wagon', 'ستيشن'),
      option('other', 'Other', 'أخرى'),
    ]),
    _multi('parking_sensors', 'Parking sensors', 'حساسات الركن', [
      option('front', 'Front', 'أمام'),
      option('rear', 'Rear', 'خلف'),
      option('camera', 'Camera', 'كاميرا'),
    ]),
    _multi('airbags', 'Airbags', 'الوسائد الهوائية', [
      option('driver', 'Driver', 'السائق'),
      option('passenger', 'Passenger', 'الراكب'),
      option('side', 'Side', 'جانبية'),
      option('curtain', 'Curtain', 'ستائر'),
    ]),
    _switch('navigation', 'Navigation', 'نظام الملاحة'),
    _switch('alarm', 'Alarm', 'نظام الإنذار'),
    _switch('bluetooth', 'Bluetooth', 'بلوتوث'),
    _switch('carplay', 'Apple CarPlay', 'أبل كار بلاي'),
    _select('climate_seats', 'Heated or cooled seats', 'مقاعد تدفئة أو تبريد', [
      option('none', 'None', 'بدون'),
      option('heated', 'Heated', 'تدفئة'),
      option('cooled', 'Cooled', 'تبريد'),
      option('both', 'Heated and cooled', 'تدفئة وتبريد'),
    ]),
    _select('warranty', 'Warranty', 'الضمان', [
      option('none', 'No warranty', 'بدون ضمان'),
      option('factory', 'Factory warranty', 'ضمان المصنع'),
      option('dealer', 'Dealer warranty', 'ضمان الوكيل'),
      option('extended', 'Extended warranty', 'ضمان ممتد'),
    ]),
    _text('dealership', 'Dealership', 'الوكالة'),
    _switch('full_option', 'Full option', 'فل أوبشن'),
    _select('inspection_status', 'Inspection', 'الفحص', [
      option('not_inspected', 'Not inspected', 'بدون فحص'),
      option('inspected', 'Inspected', 'مفحوصة'),
      option('failed', 'Failed inspection', 'لم تجتز الفحص'),
    ]),
    _switch('urgent_sale', 'Urgent sale', 'بيع مستعجل'),
    _text('spec_notes', 'Notes', 'ملاحظات'),
  ];
}

List<ListingAttribute> mergeVehicleAttributes(List<ListingAttribute> remote) {
  final byKey = {for (final attribute in remote) attribute.key: attribute};
  final merged = <ListingAttribute>[];
  final seen = <String>{};
  for (final local in vehicleAttributeCatalog()) {
    seen.add(local.key);
    final server = byKey[local.key];
    merged.add(server == null ? local : _preferServer(server, local));
  }
  for (final attribute in remote) {
    if (seen.add(attribute.key)) merged.add(attribute);
  }
  final order = {
    for (final (index, attribute) in vehicleAttributeCatalog().indexed)
      attribute.key: index,
  };
  merged.sort((a, b) => (order[a.key] ?? 1000).compareTo(order[b.key] ?? 1000));
  return merged;
}

/// Brand-origin codes for a manufacturer. Unknown marques return nothing.
List<String> suggestedVehicleOrigins(String? make) => vehicleBrandOrigins(make);

/// Rejects a missing country for a known marque and any country the catalog
/// does not document. An unknown marque must stay empty.
ListingFieldIssue? manufacturerOriginIssue({
  required String brand,
  required String? origin,
}) {
  final known = vehicleBrandOrigins(brand).isNotEmpty;
  final chosen = origin != null && origin.isNotEmpty;
  if (!chosen) return null;
  if (!known || !manufacturerOriginAllowed(brand, origin)) {
    return ListingFieldIssue.originMismatch;
  }
  return null;
}

/// Category and one photo are required. A typed title, price, or year must
/// be valid. Blank optional fields do not block the step.
ListingFieldIssue? validateVehicleStepOne({
  required bool hasCategory,
  required String brand,
  required String model,
  required String year,
  required String price,
  required String title,
  required String description,
  required bool hasCountry,
  required bool hasCity,
  required bool phoneValid,
  required bool consent,
  required int photoCount,
  bool requirePhoto = true,
  ListingFieldIssue? videoIssue,
}) {
  if (!hasCategory) return ListingFieldIssue.categoryRequired;
  if (brand.trim().runes.length > 200 || model.trim().runes.length > 200) {
    return ListingFieldIssue.attributeInvalid;
  }
  if (year.trim().isNotEmpty) {
    final yearIssue = ListingInput.attributeIssue(
      _number('year', 'Year', 'سنة الصنع', min: 1950, max: 2100),
      year,
    );
    if (yearIssue != null) return yearIssue;
  }
  if (price.trim().isNotEmpty) {
    final priceIssue = ListingInput.priceIssue(price);
    if (priceIssue != null) return priceIssue;
  }
  if (title.trim().isNotEmpty) {
    final titleIssue = ListingInput.titleIssue(title);
    if (titleIssue != null) return titleIssue;
  }
  if (description.trim().isNotEmpty) {
    final descriptionIssue = ListingInput.descriptionIssue(description);
    if (descriptionIssue != null) return descriptionIssue;
  }
  if (requirePhoto && photoCount < 1) return ListingFieldIssue.imageRequired;
  return videoIssue;
}

class VehicleAttributeDraft {
  const VehicleAttributeDraft({required this.attributes, this.issue});

  final Map<String, Object> attributes;
  final ListingFieldIssue? issue;
}

/// Builds the JSON object stored on `listings.attributes`.
///
/// Empty optional values are left out. Keys this form does not edit stay in
/// [preserved], including values saved before these specifications existed.
VehicleAttributeDraft compileVehicleAttributes({
  required Map<String, String> textValues,
  required Map<String, String?> selectValues,
  required Map<String, bool> flags,
  required Map<String, List<String>> multi,
  Map<String, Object> preserved = const {},
}) {
  final catalog = {
    for (final item in vehicleAttributeCatalog()) item.key: item,
  };
  final result = <String, Object>{};
  for (final entry in preserved.entries) {
    if (catalog.containsKey(entry.key) || entry.key == 'mileage_value') {
      continue;
    }
    result[entry.key] = entry.value;
  }

  final mileage = _mileage(
    digits: textValues['mileage_km'] ?? '',
    unit: selectValues['mileage_unit'],
  );
  if (mileage.issue != null) {
    return VehicleAttributeDraft(attributes: result, issue: mileage.issue);
  }
  if (mileage.kilometers != null) {
    result['mileage_km'] = mileage.kilometers!;
    result['mileage_value'] = mileage.entered!;
    result['mileage_unit'] = mileage.unit!;
  }

  for (final attribute in catalog.values) {
    if (attribute.key == 'mileage_km' || attribute.key == 'mileage_unit') {
      continue;
    }
    switch (attribute.type) {
      case ListingAttributeType.boolean:
        if (flags[attribute.key] == true) result[attribute.key] = true;
      case ListingAttributeType.multiSelect:
        final values = multi[attribute.key] ?? const <String>[];
        if (values.isEmpty) {
          _keepUnknown(result, attribute, preserved[attribute.key]);
          continue;
        }
        if (values.length > 20 ||
            values.any(
              (value) =>
                  !attribute.options.any((option) => option.value == value),
            )) {
          return VehicleAttributeDraft(
            attributes: result,
            issue: ListingFieldIssue.attributeInvalid,
          );
        }
        result[attribute.key] = values;
      case ListingAttributeType.select:
        final selected = selectValues[attribute.key];
        if (selected == null || selected.isEmpty) {
          _keepUnknown(result, attribute, preserved[attribute.key]);
          continue;
        }
        final known = attribute.options.any(
          (option) => option.value == selected,
        );
        if (!known) {
          return VehicleAttributeDraft(
            attributes: result,
            issue: ListingFieldIssue.attributeInvalid,
          );
        }
        result[attribute.key] = selected;
      case ListingAttributeType.text:
      case ListingAttributeType.integer:
      case ListingAttributeType.number:
      case ListingAttributeType.date:
        final raw = _choiceOrText(attribute.key, textValues, selectValues);
        if (raw.trim().isEmpty) {
          if (!attribute.isRequired) {
            _keepUnknown(result, attribute, preserved[attribute.key]);
          }
          continue;
        }
        final issue = ListingInput.attributeIssue(attribute, raw);
        if (issue != null) {
          return VehicleAttributeDraft(attributes: result, issue: issue);
        }
        final encoded = ListingInput.encodeAttribute(attribute, raw);
        if (encoded == null) {
          return VehicleAttributeDraft(
            attributes: result,
            issue: ListingFieldIssue.attributeInvalid,
          );
        }
        result[attribute.key] = encoded;
    }
  }
  return VehicleAttributeDraft(attributes: result);
}

/// One optional inspection file. It is not a listing photo.
class InspectionFile {
  const InspectionFile({
    required this.bytesLength,
    required this.mimeType,
    required this.fileName,
  });

  final int bytesLength;
  final String mimeType;
  final String fileName;
}

ListingFieldIssue? inspectionIssue(InspectionFile? file) {
  if (file == null) return null;
  final mime = normalizeInspectionMime(file.mimeType, file.fileName);
  if (mime == null) return ListingFieldIssue.imageType;
  if (file.bytesLength <= 0) return ListingFieldIssue.imageUnavailable;
  if (file.bytesLength > inspectionMaxBytes) {
    return ListingFieldIssue.imageTooLarge;
  }
  return null;
}

String? normalizeInspectionMime(String? reported, String fileName) {
  const aliases = {'image/jpg': 'image/jpeg'};
  final mime = aliases[reported?.toLowerCase()] ?? reported?.toLowerCase();
  if (mime != null && inspectionMimeTypes.contains(mime)) return mime;
  final name = fileName.toLowerCase();
  if (name.endsWith('.pdf')) return 'application/pdf';
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  return null;
}

/// Filters that `search_listings` can apply to stored vehicle attributes.
class VehicleSearchCriteria {
  const VehicleSearchCriteria({
    this.make,
    this.model,
    this.minPrice,
    this.maxPrice,
    this.minYear,
    this.maxYear,
    this.origin,
    this.minMileageKm,
    this.maxMileageKm,
    this.condition,
    this.transmission,
    this.fuelType,
    this.inspectionStatus,
    this.paymentMethod,
  });

  static const empty = VehicleSearchCriteria();

  final String? make;
  final String? model;
  final num? minPrice;
  final num? maxPrice;
  final int? minYear;
  final int? maxYear;
  final String? origin;
  final int? minMileageKm;
  final int? maxMileageKm;
  final String? condition;
  final String? transmission;
  final String? fuelType;
  final String? inspectionStatus;
  final String? paymentMethod;

  bool get isActive =>
      _filled(make) ||
      _filled(model) ||
      minPrice != null ||
      maxPrice != null ||
      minYear != null ||
      maxYear != null ||
      _filled(origin) ||
      minMileageKm != null ||
      maxMileageKm != null ||
      _filled(condition) ||
      _filled(transmission) ||
      _filled(fuelType) ||
      _filled(inspectionStatus) ||
      _filled(paymentMethod);

  Map<String, Object> containment() {
    return {
      if (_filled(make)) 'make': make!,
      if (_filled(model)) 'model': model!,
      if (_filled(origin)) 'origin': [origin!],
      if (_filled(transmission)) 'transmission': transmission!,
      if (_filled(fuelType)) 'fuel_type': fuelType!,
      if (_filled(inspectionStatus)) 'inspection_status': inspectionStatus!,
      if (_filled(paymentMethod)) 'payment_method': paymentMethod!,
    };
  }

  Map<String, Object> ranges() {
    return {
      if (minYear != null || maxYear != null)
        'year': {
          if (minYear != null) 'min': minYear,
          if (maxYear != null) 'max': maxYear,
        },
      if (minMileageKm != null || maxMileageKm != null)
        'mileage_km': {
          if (minMileageKm != null) 'min': minMileageKm,
          if (maxMileageKm != null) 'max': maxMileageKm,
        },
    };
  }
}

/// True when one stored listing matches [criteria]. Missing specifications do
/// not match a filter that asks for them.
bool listingMatchesVehicleCriteria({
  required Map<String, Object?> attributes,
  required String? condition,
  required num? price,
  required VehicleSearchCriteria criteria,
}) {
  if (criteria.minPrice != null &&
      (price == null || price < criteria.minPrice!)) {
    return false;
  }
  if (criteria.maxPrice != null &&
      (price == null || price > criteria.maxPrice!)) {
    return false;
  }
  if (_filled(criteria.condition) && condition != criteria.condition) {
    return false;
  }
  if (!_textMatch(attributes['make'], criteria.make)) return false;
  if (!_textMatch(attributes['model'], criteria.model)) return false;
  if (!_textMatch(attributes['transmission'], criteria.transmission)) {
    return false;
  }
  if (!_textMatch(attributes['fuel_type'], criteria.fuelType)) return false;
  if (!_textMatch(attributes['inspection_status'], criteria.inspectionStatus)) {
    return false;
  }
  if (!_textMatch(attributes['payment_method'], criteria.paymentMethod)) {
    return false;
  }
  if (_filled(criteria.origin)) {
    final origin = attributes['origin'];
    final values = origin is List
        ? origin.map((item) => '$item')
        : const <String>[];
    if (!values.contains(criteria.origin)) return false;
  }
  if (!_inRange(attributes['year'], criteria.minYear, criteria.maxYear)) {
    return false;
  }
  if (!_inRange(
    attributes['mileage_km'],
    criteria.minMileageKm,
    criteria.maxMileageKm,
  )) {
    return false;
  }
  return true;
}

int? mileageToKilometers(int entered, String unit) {
  if (entered < 0) return null;
  if (unit == 'mi') {
    final kilometers = (entered * 1.609344).round();
    if (kilometers > 2000000) return null;
    return kilometers;
  }
  if (entered > 2000000) return null;
  return entered;
}

(String, String)? vehicleConditionLabels(String value) {
  return switch (value) {
    'new' => ('New', 'جديد'),
    'used' => ('Used', 'مستعمل'),
    'scrap' => ('Scrap', 'سكراب'),
    'like_new' => ('Like new', 'كالجديد'),
    'refurbished' => ('Refurbished', 'مجددة'),
    'for_parts' => ('For parts', 'للقطع'),
    _ => null,
  };
}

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
  required num min,
  required num max,
  bool required = false,
}) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.integer,
    min: min,
    max: max,
    isRequired: required,
  );
}

ListingAttribute _select(
  String key,
  String en,
  String ar,
  List<ListingAttributeOption> options,
) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.select,
    options: options,
    isRequired: false,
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

ListingAttribute _switch(String key, String en, String ar) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.boolean,
    isRequired: false,
  );
}

List<ListingAttributeOption> _origins() {
  ListingAttributeOption option(String value, String en, String ar) {
    return ListingAttributeOption(value: value, labelEn: en, labelAr: ar);
  }

  return [
    option('jp', 'Japan', 'اليابان'),
    option('kr', 'South Korea', 'كوريا الجنوبية'),
    option('us', 'United States', 'الولايات المتحدة'),
    option('de', 'Germany', 'ألمانيا'),
    option('gb', 'United Kingdom', 'المملكة المتحدة'),
    option('it', 'Italy', 'إيطاليا'),
    option('fr', 'France', 'فرنسا'),
    option('se', 'Sweden', 'السويد'),
    option('cn', 'China', 'الصين'),
    option('in', 'India', 'الهند'),
    option('other', 'Other', 'أخرى'),
  ];
}

ListingAttribute _preferServer(
  ListingAttribute server,
  ListingAttribute local,
) {
  final options = server.options.isEmpty ? local.options : server.options;
  return ListingAttribute(
    key: server.key,
    labelEn: server.labelEn.isEmpty ? local.labelEn : server.labelEn,
    labelAr: server.labelAr.isEmpty ? local.labelAr : server.labelAr,
    type: server.type,
    options: options,
    min: server.min ?? local.min,
    max: server.max ?? local.max,
    isRequired: server.isRequired,
  );
}

class _Mileage {
  const _Mileage({this.entered, this.kilometers, this.unit, this.issue});

  final int? entered;
  final int? kilometers;
  final String? unit;
  final ListingFieldIssue? issue;
}

_Mileage _mileage({required String digits, required String? unit}) {
  final text = digits.trim();
  if (text.isEmpty) return const _Mileage();
  final chosen = unit == 'mi' ? 'mi' : 'km';
  if (!RegExp(r'^\d+$').hasMatch(text)) {
    return const _Mileage(issue: ListingFieldIssue.attributeInvalid);
  }
  final entered = int.parse(text);
  final kilometers = mileageToKilometers(entered, chosen);
  if (kilometers == null) {
    return const _Mileage(issue: ListingFieldIssue.attributeInvalid);
  }
  return _Mileage(entered: entered, kilometers: kilometers, unit: chosen);
}

/// A dropdown value wins over a leftover text controller.
///
/// `other` is the typed value stored under `other:<key>`.
String _choiceOrText(
  String key,
  Map<String, String> text,
  Map<String, String?> selects,
) {
  final selected = selects[key];
  if (selected == 'other') return text['other:$key'] ?? '';
  if (selected != null && selected.isNotEmpty) return selected;
  return text[key] ?? '';
}

void _keepUnknown(
  Map<String, Object> result,
  ListingAttribute attribute,
  Object? existing,
) {
  if (existing == null) return;
  if (attribute.type == ListingAttributeType.select && existing is String) {
    final known = attribute.options.any((option) => option.value == existing);
    if (!known) result[attribute.key] = existing;
    return;
  }
  if (attribute.type == ListingAttributeType.multiSelect && existing is List) {
    result[attribute.key] = existing
        .whereType<Object>()
        .map((item) => '$item')
        .toList();
  }
}

bool _filled(String? value) => value != null && value.trim().isNotEmpty;

bool _textMatch(Object? stored, String? expected) {
  if (!_filled(expected)) return true;
  return stored?.toString() == expected;
}

bool _inRange(Object? stored, num? min, num? max) {
  if (min == null && max == null) return true;
  if (stored is! num) return false;
  if (min != null && stored < min) return false;
  if (max != null && stored > max) return false;
  return true;
}
