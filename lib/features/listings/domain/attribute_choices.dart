import '../../categories/domain/ad_subcategory.dart';
import 'market_catalog.dart';
import 'market_catalog_data.dart';
import 'vehicle_brand_origin.dart';

/// One selectable value for a structured listing detail.
class AttributeChoice {
  const AttributeChoice({
    required this.value,
    required this.labelEn,
    required this.labelAr,
  });

  final String value;
  final String labelEn;
  final String labelAr;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? labelAr : labelEn;
}

const attributeOtherValue = 'other';

/// Dropdown values for details that are stored as text.
///
/// The category slug may be a subcategory. Choices follow the parent so the
/// same options appear after a more specific category is chosen.
/// Parent value that narrows model, breed, or edition choices.
String? choiceParentOf(String? Function(String key) read) {
  for (final key in const [
    'make',
    'manufacturer',
    'brand',
    'species',
    'platform',
  ]) {
    final value = read(key);
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}

List<AttributeChoice> attributeChoices({
  required String categorySlug,
  required String key,
  String? make,
}) {
  final family = _choiceFamily(categorySlug);
  return _withRemote(
    family: family,
    key: key,
    parent: make,
    local: _localChoices(
      categorySlug: categorySlug,
      family: family,
      key: key,
      make: make,
    ),
  );
}

List<AttributeChoice> _localChoices({
  required String categorySlug,
  required String family,
  required String key,
  String? make,
}) {
  final brand = make?.trim();
  if (key == 'model') {
    final models = _modelsFor(family);
    if (brand == null || brand.isEmpty) return _union(models.values);
    return models[brand] ?? const [attributeOther];
  }
  if (key == 'edition') {
    final platform = brand != null && brand.isNotEmpty
        ? brand
        : categorySlug.contains('nintendo')
        ? 'nintendo'
        : categorySlug.contains('xbox')
        ? 'xbox'
        : categorySlug.contains('playstation')
        ? 'playstation'
        : null;
    return _fromRows(editionRows(platform));
  }
  if (key == 'make' || key == 'manufacturer' || key == 'brand') {
    final brands = _brandsFor(family);
    if (brands.isNotEmpty) return brands;
  }
  if (key == 'property_type') return _propertyTypes;
  if (key == 'service_type') return _serviceTypes;
  if (key == 'specialty') return _specialties;
  if (key == 'product_type' ||
      key == 'equipment_type' ||
      key == 'item_type' ||
      key == 'furniture_type') {
    return _fromRows(productRowsFor(family));
  }
  if (key == 'gender') return _genders;
  if (key == 'color') return _colors;
  if (key == 'species') return _species;
  if (key == 'breed') {
    if (brand == null || brand.isEmpty) {
      return _union(_breedChoices().values);
    }
    return _breedChoices()[brand] ?? const [attributeOther];
  }
  if (key == 'processor') return _processors;
  if (key == 'screen_size') {
    if (family == 'tvs') return _tvSizes;
    if (family == 'monitors') return _monitorSizes;
    return _screenSizes;
  }
  if (key == 'subject') return _subjects;
  final parent = AdSubcategory.parentOf(categorySlug)?.slug ?? categorySlug;
  return _fixed['$parent.$key'] ?? const [];
}

const attributeOther = AttributeChoice(
  value: attributeOtherValue,
  labelEn: 'Other',
  labelAr: 'أخرى',
);

String _choiceFamily(String slug) {
  if (slug.contains('motorcycle')) return 'motorcycles';
  if (slug.contains('jet-ski') || slug.contains('boat')) return 'marine';
  if (slug.contains('heavy-equipment')) return 'equipment';
  if (slug.contains('food-truck')) return 'food-trucks';
  if (slug.contains('truck')) return 'trucks';
  if (slug.contains('vehicles-parts') ||
      slug.contains('vehicles-accessories') ||
      slug.contains('vehicles-equipment')) {
    return 'vehicle-parts';
  }
  if (slug.startsWith('vehicles')) return 'vehicles';
  if (slug.contains('tablet')) return 'tablets';
  if (slug == 'electronics-pcs') return 'computers';
  if (slug == 'electronics-pc-headsets') return 'audio';
  if (slug == 'electronics-pc-keyboards') return 'keyboards';
  if (slug == 'electronics-pc-mice') return 'mice';
  if (slug.contains('component') || slug.contains('electronics-pc-')) {
    return 'components';
  }
  if (slug.contains('monitor')) return 'monitors';
  if (slug == 'electronics-desktops') return 'gaming';
  if (slug.contains('laptop') ||
      slug.contains('desktop') ||
      slug.contains('computer')) {
    return 'computers';
  }
  if (slug.contains('watch')) return 'wearables';
  if (slug.contains('headphone') || slug.contains('receiver')) return 'audio';
  if (slug.contains('printer')) return 'printers';
  if (slug.contains('router') || slug.contains('network')) return 'networking';
  if (slug.contains('navigation')) return 'navigation';
  if (slug.contains('appliance')) return 'appliances';
  if (slug.contains('camera')) return 'cameras';
  if (slug.contains('playstation') ||
      slug.contains('xbox') ||
      slug.contains('nintendo') ||
      slug.contains('gaming')) {
    return 'gaming';
  }
  if (slug.contains('television') || slug.contains('tvs')) return 'tvs';
  if (slug == 'electronics-phone-accessories') return 'phone-accessories';
  if (slug.contains('phone') ||
      slug.contains('iphone') ||
      slug == 'electronics-samsung' ||
      slug == 'electronics-huawei' ||
      slug == 'electronics-xiaomi') {
    return 'phones';
  }
  if (slug.startsWith('furniture')) return 'furniture';
  if (slug.startsWith('fashion')) return 'fashion';
  if (slug.startsWith('sports')) return 'sports';
  if (slug.startsWith('camping')) return 'camping';
  if (slug.startsWith('gifts')) return 'gifts';
  if (slug.startsWith('animals')) return 'animals';
  if (slug.startsWith('contracting') || slug.startsWith('services')) {
    return 'services';
  }
  if (slug.startsWith('education')) return 'education';
  if (slug.startsWith('jobs')) return 'jobs';
  if (slug.startsWith('real-estate')) return 'property';
  if (slug.startsWith('electronics')) return 'electronics';
  if (slug.startsWith('miscellaneous')) return 'general';
  return 'general';
}

const _makes = <AttributeChoice>[
  AttributeChoice(value: 'toyota', labelEn: 'Toyota', labelAr: 'تويوتا'),
  AttributeChoice(value: 'nissan', labelEn: 'Nissan', labelAr: 'نيسان'),
  AttributeChoice(value: 'hyundai', labelEn: 'Hyundai', labelAr: 'هيونداي'),
  AttributeChoice(value: 'kia', labelEn: 'Kia', labelAr: 'كيا'),
  AttributeChoice(value: 'ford', labelEn: 'Ford', labelAr: 'فورد'),
  AttributeChoice(
    value: 'chevrolet',
    labelEn: 'Chevrolet',
    labelAr: 'شيفروليه',
  ),
  AttributeChoice(value: 'mercedes', labelEn: 'Mercedes', labelAr: 'مرسيدس'),
  AttributeChoice(value: 'bmw', labelEn: 'BMW', labelAr: 'بي إم دبليو'),
  AttributeChoice(value: 'lexus', labelEn: 'Lexus', labelAr: 'لكزس'),
  AttributeChoice(value: 'honda', labelEn: 'Honda', labelAr: 'هوندا'),
  AttributeChoice(value: 'gmc', labelEn: 'GMC', labelAr: 'جي إم سي'),
  AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
];

const _toyota = <AttributeChoice>[
  AttributeChoice(value: 'camry', labelEn: 'Camry', labelAr: 'كامري'),
  AttributeChoice(value: 'corolla', labelEn: 'Corolla', labelAr: 'كورولا'),
  AttributeChoice(
    value: 'land-cruiser',
    labelEn: 'Land Cruiser',
    labelAr: 'لاند كروزر',
  ),
  AttributeChoice(value: 'hilux', labelEn: 'Hilux', labelAr: 'هايلكس'),
  AttributeChoice(value: 'prado', labelEn: 'Prado', labelAr: 'برادو'),
  AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
];

const _nissan = <AttributeChoice>[
  AttributeChoice(value: 'patrol', labelEn: 'Patrol', labelAr: 'باترول'),
  AttributeChoice(value: 'sunny', labelEn: 'Sunny', labelAr: 'صني'),
  AttributeChoice(value: 'altima', labelEn: 'Altima', labelAr: 'ألتيما'),
  AttributeChoice(value: 'x-trail', labelEn: 'X-Trail', labelAr: 'إكس تريل'),
  AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
];

final _vehicleModels = <String, List<AttributeChoice>>{
  'toyota': _toyota,
  'nissan': _nissan,
  'lexus': _lexus,
  'mercedes-benz': _mercedes,
  'bmw': _bmw,
  'audi': _audi,
  'porsche': _porsche,
  'land-rover': _landRover,
  'range-rover': _rangeRover,
  'ford': _ford,
  'chevrolet': _chevrolet,
  'gmc': _gmc,
  'dodge': _dodge,
  'jeep': _jeep,
  'kia': _kia,
  'hyundai': _hyundai,
  'honda': _honda,
  'mazda': _mazda,
  'mitsubishi': _mitsubishi,
  'suzuki': _suzuki,
  'genesis': _genesis,
  'byd': _byd,
};

const _mercedes = <AttributeChoice>[
  AttributeChoice(value: 'c-class', labelEn: 'C-Class', labelAr: 'الفئة C'),
  AttributeChoice(value: 'e-class', labelEn: 'E-Class', labelAr: 'الفئة E'),
  AttributeChoice(value: 's-class', labelEn: 'S-Class', labelAr: 'الفئة S'),
  AttributeChoice(value: 'g-class', labelEn: 'G-Class', labelAr: 'الفئة G'),
  attributeOther,
];

const _bmw = <AttributeChoice>[
  AttributeChoice(value: '3-series', labelEn: '3 Series', labelAr: 'الفئة 3'),
  AttributeChoice(value: '5-series', labelEn: '5 Series', labelAr: 'الفئة 5'),
  AttributeChoice(value: '7-series', labelEn: '7 Series', labelAr: 'الفئة 7'),
  AttributeChoice(value: 'x5', labelEn: 'X5', labelAr: 'X5'),
  attributeOther,
];

List<AttributeChoice> _cars(List<(String, String, String)> models) {
  return [
    for (final model in models)
      AttributeChoice(value: model.$1, labelEn: model.$2, labelAr: model.$3),
    attributeOther,
  ];
}

final _lexus = _cars(const [
  ('lx', 'LX', 'LX'),
  ('es', 'ES', 'ES'),
  ('rx', 'RX', 'RX'),
]);
final _audi = _cars(const [
  ('a4', 'A4', 'A4'),
  ('a6', 'A6', 'A6'),
  ('q5', 'Q5', 'Q5'),
  ('q7', 'Q7', 'Q7'),
]);
final _porsche = _cars(const [
  ('cayenne', 'Cayenne', 'كايين'),
  ('911', '911', '911'),
  ('macan', 'Macan', 'ماكان'),
]);
final _landRover = _cars(const [
  ('defender', 'Defender', 'ديفندر'),
  ('discovery', 'Discovery', 'ديسكفري'),
]);
final _rangeRover = _cars(const [
  ('range-rover', 'Range Rover', 'رينج روفر'),
  ('sport', 'Range Rover Sport', 'رينج روفر سبورت'),
  ('velar', 'Velar', 'فيلار'),
]);
final _ford = _cars(const [
  ('explorer', 'Explorer', 'إكسبلورر'),
  ('expedition', 'Expedition', 'إكسبديشن'),
  ('f-150', 'F-150', 'F-150'),
]);
final _chevrolet = _cars(const [
  ('tahoe', 'Tahoe', 'تاهو'),
  ('silverado', 'Silverado', 'سيلفرادو'),
]);
final _gmc = _cars(const [
  ('yukon', 'Yukon', 'يوكن'),
  ('sierra', 'Sierra', 'سييرا'),
]);
final _dodge = _cars(const [
  ('charger', 'Charger', 'تشارجر'),
  ('durango', 'Durango', 'دورانجو'),
]);
final _jeep = _cars(const [
  ('wrangler', 'Wrangler', 'رانجلر'),
  ('grand-cherokee', 'Grand Cherokee', 'جراند شيروكي'),
]);
final _kia = _cars(const [
  ('sportage', 'Sportage', 'سبورتاج'),
  ('sorento', 'Sorento', 'سورينتو'),
]);
final _hyundai = _cars(const [
  ('tucson', 'Tucson', 'توسان'),
  ('sonata', 'Sonata', 'سوناتا'),
]);
final _honda = _cars(const [
  ('civic', 'Civic', 'سيفيك'),
  ('accord', 'Accord', 'أكورد'),
  ('cr-v', 'CR-V', 'سي آر في'),
]);
final _mazda = _cars(const [
  ('cx-5', 'CX-5', 'CX-5'),
  ('cx-9', 'CX-9', 'CX-9'),
]);
final _mitsubishi = _cars(const [
  ('pajero', 'Pajero', 'باجيرو'),
  ('outlander', 'Outlander', 'أوتلاندر'),
]);
final _suzuki = _cars(const [
  ('jimny', 'Jimny', 'جيمني'),
  ('swift', 'Swift', 'سويفت'),
]);
final _genesis = _cars(const [('gv80', 'GV80', 'GV80'), ('g80', 'G80', 'G80')]);
final _byd = _cars(const [('seal', 'Seal', 'سيل'), ('han', 'Han', 'هان')]);

final _fixed = <String, List<AttributeChoice>>{
  'vehicles.make': _makes,
  'electronics.brand': const [
    AttributeChoice(value: 'apple', labelEn: 'Apple', labelAr: 'آبل'),
    AttributeChoice(value: 'samsung', labelEn: 'Samsung', labelAr: 'سامسونج'),
    AttributeChoice(value: 'sony', labelEn: 'Sony', labelAr: 'سوني'),
    AttributeChoice(value: 'lg', labelEn: 'LG', labelAr: 'إل جي'),
    AttributeChoice(value: 'huawei', labelEn: 'Huawei', labelAr: 'هواوي'),
    AttributeChoice(value: 'xiaomi', labelEn: 'Xiaomi', labelAr: 'شاومي'),
    AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
  ],
  'animals.animal_type': const [
    AttributeChoice(value: 'cat', labelEn: 'Cat', labelAr: 'قط'),
    AttributeChoice(value: 'dog', labelEn: 'Dog', labelAr: 'كلب'),
    AttributeChoice(value: 'bird', labelEn: 'Bird', labelAr: 'طائر'),
    AttributeChoice(value: 'horse', labelEn: 'Horse', labelAr: 'حصان'),
    AttributeChoice(value: 'livestock', labelEn: 'Livestock', labelAr: 'مواشٍ'),
    AttributeChoice(value: 'fish', labelEn: 'Fish', labelAr: 'سمك'),
    AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
  ],
  'fashion-family.size': const [
    AttributeChoice(value: 'xs', labelEn: 'XS', labelAr: 'XS'),
    AttributeChoice(value: 's', labelEn: 'S', labelAr: 'S'),
    AttributeChoice(value: 'm', labelEn: 'M', labelAr: 'M'),
    AttributeChoice(value: 'l', labelEn: 'L', labelAr: 'L'),
    AttributeChoice(value: 'xl', labelEn: 'XL', labelAr: 'XL'),
    AttributeChoice(value: 'xxl', labelEn: 'XXL', labelAr: 'XXL'),
    AttributeChoice(
      value: 'one-size',
      labelEn: 'One size',
      labelAr: 'مقاس واحد',
    ),
    AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
  ],
  'furniture.material': const [
    AttributeChoice(value: 'wood', labelEn: 'Wood', labelAr: 'خشب'),
    AttributeChoice(value: 'metal', labelEn: 'Metal', labelAr: 'معدن'),
    AttributeChoice(value: 'fabric', labelEn: 'Fabric', labelAr: 'قماش'),
    AttributeChoice(value: 'leather', labelEn: 'Leather', labelAr: 'جلد'),
    AttributeChoice(value: 'glass', labelEn: 'Glass', labelAr: 'زجاج'),
    AttributeChoice(value: 'plastic', labelEn: 'Plastic', labelAr: 'بلاستيك'),
    AttributeChoice(value: 'other', labelEn: 'Other', labelAr: 'أخرى'),
  ],
};

List<AttributeChoice> _brandsFor(String family) {
  if (family == 'vehicles') return _vehicleMakeChoices();
  if (family == 'vehicle-parts') {
    return _union([
      _vehicleMakeChoices(),
      _fromRows(marketBrandRows()['vehicle-parts'] ?? const []),
    ]);
  }
  final rows = marketBrandRows()[family];
  if (rows == null || rows.isEmpty) return const [];
  return _fromRows(rows);
}

Map<String, List<AttributeChoice>> _modelsFor(String family) {
  if (family == 'vehicles' || family == 'vehicle-parts') {
    return _mergeGroups(_vehicleModels, _fromGroups(extraVehicleModelRows));
  }
  final rows = marketModelRows()[family];
  if (rows == null) return const {};
  return _fromGroups(rows);
}

Map<String, List<AttributeChoice>> _breedChoices() {
  return _fromGroups(catalogBreedRows);
}

List<AttributeChoice> _union(Iterable<List<AttributeChoice>> groups) {
  final seen = <String>{};
  final all = <AttributeChoice>[];
  for (final group in groups) {
    for (final choice in group) {
      if (choice.value == attributeOtherValue || !seen.add(choice.value)) {
        continue;
      }
      all.add(choice);
    }
  }
  all.add(attributeOther);
  return all;
}

List<AttributeChoice> _fromRows(List<CatalogRow> rows) {
  return [
    for (final row in rows)
      AttributeChoice(value: row.$1, labelEn: row.$2, labelAr: row.$3),
    attributeOther,
  ];
}

Map<String, List<AttributeChoice>> _fromGroups(
  Map<String, List<CatalogRow>> groups,
) {
  return {
    for (final entry in groups.entries) entry.key: _fromRows(entry.value),
  };
}

Map<String, List<AttributeChoice>> _mergeGroups(
  Map<String, List<AttributeChoice>> base,
  Map<String, List<AttributeChoice>> extra,
) {
  final keys = {...base.keys, ...extra.keys};
  return {
    for (final key in keys)
      key: _union([base[key] ?? const [], extra[key] ?? const []]),
  };
}

List<AttributeChoice> _withRemote({
  required String family,
  required String key,
  String? parent,
  required List<AttributeChoice> local,
}) {
  final parentKey = parent?.trim() ?? '';
  final extras = [
    for (final row in MarketCatalog.remote)
      if (row.family == family &&
          row.attributeKey == key &&
          row.value != attributeOtherValue &&
          (parentKey.isEmpty || row.parentValue == parentKey))
        AttributeChoice(
          value: row.value,
          labelEn: row.labelEn,
          labelAr: row.labelAr,
        ),
  ];
  if (extras.isEmpty) return local;
  if (local.isEmpty) return _union([extras]);
  return _union([local, extras]);
}

List<AttributeChoice> _vehicleMakeChoices() {
  final arabic = RegExp(r'[\u0600-\u06FF]');
  return [
    for (final brand in vehicleBrands)
      if (vehicleBrandOrigins(brand.id).isNotEmpty)
        AttributeChoice(
          value: brand.id,
          labelEn: _displayLatin(_latin(brand.aliases)),
          labelAr: brand.aliases.firstWhere(
            arabic.hasMatch,
            orElse: () => _displayLatin(_latin(brand.aliases)),
          ),
        ),
    attributeOther,
  ];
}

String _latin(List<String> aliases) {
  for (final alias in aliases) {
    if (!RegExp(r'[\u0600-\u06FF]').hasMatch(alias)) return alias;
  }
  return aliases.first;
}

const _upperBrands = {'bmw', 'gmc', 'byd', 'vw', 'gwm', 'mg'};

/// Brand aliases are stored in lowercase for search. Labels use normal names.
String _displayLatin(String alias) {
  return alias.replaceAllMapped(RegExp(r'[A-Za-z0-9]+'), (match) {
    final word = match.group(0)!;
    if (_upperBrands.contains(word.toLowerCase())) return word.toUpperCase();
    if (word.length <= 1) return word.toUpperCase();
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  });
}

const _propertyTypes = <AttributeChoice>[
  AttributeChoice(value: 'apartment', labelEn: 'Apartment', labelAr: 'شقة'),
  AttributeChoice(value: 'villa', labelEn: 'Villa', labelAr: 'فيلا'),
  AttributeChoice(value: 'house', labelEn: 'House', labelAr: 'بيت'),
  AttributeChoice(value: 'land', labelEn: 'Land', labelAr: 'أرض'),
  AttributeChoice(
    value: 'commercial',
    labelEn: 'Commercial Property',
    labelAr: 'عقار تجاري',
  ),
  AttributeChoice(value: 'office', labelEn: 'Office', labelAr: 'مكتب'),
  AttributeChoice(value: 'shop', labelEn: 'Shop', labelAr: 'محل'),
  AttributeChoice(value: 'warehouse', labelEn: 'Warehouse', labelAr: 'مستودع'),
  AttributeChoice(value: 'chalet', labelEn: 'Chalet', labelAr: 'شاليه'),
  attributeOther,
];

const _serviceTypes = <AttributeChoice>[
  AttributeChoice(value: 'repair', labelEn: 'Repair', labelAr: 'صيانة'),
  AttributeChoice(
    value: 'installation',
    labelEn: 'Installation',
    labelAr: 'تركيب',
  ),
  AttributeChoice(value: 'cleaning', labelEn: 'Cleaning', labelAr: 'تنظيف'),
  AttributeChoice(value: 'delivery', labelEn: 'Delivery', labelAr: 'توصيل'),
  AttributeChoice(
    value: 'consulting',
    labelEn: 'Consulting',
    labelAr: 'استشارة',
  ),
  attributeOther,
];

const _genders = <AttributeChoice>[
  AttributeChoice(value: 'women', labelEn: 'Women', labelAr: 'نسائي'),
  AttributeChoice(value: 'men', labelEn: 'Men', labelAr: 'رجالي'),
  AttributeChoice(value: 'kids', labelEn: 'Kids', labelAr: 'أطفال'),
  AttributeChoice(value: 'unisex', labelEn: 'Unisex', labelAr: 'للجنسين'),
];

const _specialties = <AttributeChoice>[
  AttributeChoice(value: 'plumbing', labelEn: 'Plumbing', labelAr: 'سباكة'),
  AttributeChoice(
    value: 'electrical',
    labelEn: 'Electrical',
    labelAr: 'كهرباء',
  ),
  AttributeChoice(
    value: 'air-conditioning',
    labelEn: 'Air conditioning',
    labelAr: 'تكييف',
  ),
  AttributeChoice(value: 'painting', labelEn: 'Painting', labelAr: 'دهان'),
  AttributeChoice(value: 'carpentry', labelEn: 'Carpentry', labelAr: 'نجارة'),
  AttributeChoice(value: 'cleaning', labelEn: 'Cleaning', labelAr: 'تنظيف'),
  AttributeChoice(value: 'moving', labelEn: 'Moving', labelAr: 'نقل عفش'),
  AttributeChoice(value: 'tutoring', labelEn: 'Tutoring', labelAr: 'تدريس'),
  AttributeChoice(value: 'satellite', labelEn: 'Satellite', labelAr: 'ستلايت'),
  AttributeChoice(value: 'tailoring', labelEn: 'Tailoring', labelAr: 'خياطة'),
  AttributeChoice(value: 'salon', labelEn: 'Salon', labelAr: 'صالون'),
  AttributeChoice(value: 'laundry', labelEn: 'Laundry', labelAr: 'مغسلة'),
  AttributeChoice(
    value: 'pest-control',
    labelEn: 'Pest control',
    labelAr: 'مكافحة الحشرات',
  ),
  AttributeChoice(value: 'locksmith', labelEn: 'Locksmith', labelAr: 'أقفال'),
  AttributeChoice(value: 'welding', labelEn: 'Welding', labelAr: 'لحام'),
  AttributeChoice(value: 'aluminum', labelEn: 'Aluminum', labelAr: 'ألمنيوم'),
  AttributeChoice(value: 'glass', labelEn: 'Glass', labelAr: 'زجاج'),
  AttributeChoice(value: 'tiles', labelEn: 'Tiles', labelAr: 'بلاط'),
  AttributeChoice(value: 'flooring', labelEn: 'Flooring', labelAr: 'أرضيات'),
  AttributeChoice(value: 'insulation', labelEn: 'Insulation', labelAr: 'عزل'),
  AttributeChoice(value: 'elevators', labelEn: 'Elevators', labelAr: 'مصاعد'),
  AttributeChoice(value: 'gardening', labelEn: 'Gardening', labelAr: 'حدائق'),
  AttributeChoice(
    value: 'appliance-repair',
    labelEn: 'Appliance repair',
    labelAr: 'تصليح الأجهزة',
  ),
  AttributeChoice(value: 'delivery', labelEn: 'Delivery', labelAr: 'توصيل'),
  AttributeChoice(value: 'catering', labelEn: 'Catering', labelAr: 'تموين'),
  attributeOther,
];

const _colors = <AttributeChoice>[
  AttributeChoice(value: 'black', labelEn: 'Black', labelAr: 'أسود'),
  AttributeChoice(value: 'white', labelEn: 'White', labelAr: 'أبيض'),
  AttributeChoice(value: 'silver', labelEn: 'Silver', labelAr: 'فضي'),
  AttributeChoice(value: 'gray', labelEn: 'Gray', labelAr: 'رمادي'),
  AttributeChoice(value: 'blue', labelEn: 'Blue', labelAr: 'أزرق'),
  AttributeChoice(value: 'red', labelEn: 'Red', labelAr: 'أحمر'),
  AttributeChoice(value: 'green', labelEn: 'Green', labelAr: 'أخضر'),
  AttributeChoice(value: 'beige', labelEn: 'Beige', labelAr: 'بيج'),
  AttributeChoice(value: 'brown', labelEn: 'Brown', labelAr: 'بني'),
  AttributeChoice(value: 'gold', labelEn: 'Gold', labelAr: 'ذهبي'),
  attributeOther,
];

const _species = <AttributeChoice>[
  AttributeChoice(value: 'dog', labelEn: 'Dog', labelAr: 'كلب'),
  AttributeChoice(value: 'cat', labelEn: 'Cat', labelAr: 'قط'),
  AttributeChoice(value: 'bird', labelEn: 'Bird', labelAr: 'طائر'),
  AttributeChoice(value: 'horse', labelEn: 'Horse', labelAr: 'حصان'),
  AttributeChoice(value: 'camel', labelEn: 'Camel', labelAr: 'جمل'),
  AttributeChoice(value: 'livestock', labelEn: 'Livestock', labelAr: 'مواشٍ'),
  AttributeChoice(value: 'fish', labelEn: 'Fish', labelAr: 'سمك'),
  attributeOther,
];

const _processors = <AttributeChoice>[
  AttributeChoice(
    value: 'apple-m',
    labelEn: 'Apple M series',
    labelAr: 'معالجات آبل M',
  ),
  AttributeChoice(
    value: 'intel-core-i5',
    labelEn: 'Intel Core i5',
    labelAr: 'إنتل كور i5',
  ),
  AttributeChoice(
    value: 'intel-core-i7',
    labelEn: 'Intel Core i7',
    labelAr: 'إنتل كور i7',
  ),
  AttributeChoice(
    value: 'intel-core-i9',
    labelEn: 'Intel Core i9',
    labelAr: 'إنتل كور i9',
  ),
  AttributeChoice(
    value: 'amd-ryzen-5',
    labelEn: 'AMD Ryzen 5',
    labelAr: 'AMD رايزن 5',
  ),
  AttributeChoice(
    value: 'amd-ryzen-7',
    labelEn: 'AMD Ryzen 7',
    labelAr: 'AMD رايزن 7',
  ),
  AttributeChoice(
    value: 'amd-ryzen-9',
    labelEn: 'AMD Ryzen 9',
    labelAr: 'AMD رايزن 9',
  ),
  AttributeChoice(
    value: 'intel-core-ultra',
    labelEn: 'Intel Core Ultra',
    labelAr: 'إنتل كور ألترا',
  ),
  AttributeChoice(
    value: 'snapdragon-x',
    labelEn: 'Snapdragon X',
    labelAr: 'سناب دراجون X',
  ),
  attributeOther,
];

const _screenSizes = <AttributeChoice>[
  AttributeChoice(value: '13-inch', labelEn: '13 inch', labelAr: '13 بوصة'),
  AttributeChoice(value: '14-inch', labelEn: '14 inch', labelAr: '14 بوصة'),
  AttributeChoice(value: '15-inch', labelEn: '15 inch', labelAr: '15 بوصة'),
  AttributeChoice(value: '16-inch', labelEn: '16 inch', labelAr: '16 بوصة'),
  AttributeChoice(value: '17-inch', labelEn: '17 inch', labelAr: '17 بوصة'),
  attributeOther,
];

const _tvSizes = <AttributeChoice>[
  AttributeChoice(value: '32-inch', labelEn: '32 inch', labelAr: '32 بوصة'),
  AttributeChoice(value: '43-inch', labelEn: '43 inch', labelAr: '43 بوصة'),
  AttributeChoice(value: '50-inch', labelEn: '50 inch', labelAr: '50 بوصة'),
  AttributeChoice(value: '55-inch', labelEn: '55 inch', labelAr: '55 بوصة'),
  AttributeChoice(value: '65-inch', labelEn: '65 inch', labelAr: '65 بوصة'),
  AttributeChoice(value: '75-inch', labelEn: '75 inch', labelAr: '75 بوصة'),
  AttributeChoice(value: '85-inch', labelEn: '85 inch', labelAr: '85 بوصة'),
  AttributeChoice(value: '98-inch', labelEn: '98 inch', labelAr: '98 بوصة'),
  attributeOther,
];

const _monitorSizes = <AttributeChoice>[
  AttributeChoice(value: '24-inch', labelEn: '24 inch', labelAr: '24 بوصة'),
  AttributeChoice(value: '27-inch', labelEn: '27 inch', labelAr: '27 بوصة'),
  AttributeChoice(value: '32-inch', labelEn: '32 inch', labelAr: '32 بوصة'),
  AttributeChoice(value: '34-inch', labelEn: '34 inch', labelAr: '34 بوصة'),
  AttributeChoice(value: '49-inch', labelEn: '49 inch', labelAr: '49 بوصة'),
  attributeOther,
];

const _subjects = <AttributeChoice>[
  AttributeChoice(value: 'arabic', labelEn: 'Arabic', labelAr: 'اللغة العربية'),
  AttributeChoice(
    value: 'english',
    labelEn: 'English',
    labelAr: 'اللغة الإنجليزية',
  ),
  AttributeChoice(
    value: 'mathematics',
    labelEn: 'Mathematics',
    labelAr: 'الرياضيات',
  ),
  AttributeChoice(value: 'science', labelEn: 'Science', labelAr: 'العلوم'),
  AttributeChoice(value: 'physics', labelEn: 'Physics', labelAr: 'الفيزياء'),
  AttributeChoice(
    value: 'chemistry',
    labelEn: 'Chemistry',
    labelAr: 'الكيمياء',
  ),
  attributeOther,
];
