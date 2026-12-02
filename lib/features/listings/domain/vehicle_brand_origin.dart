/// Manufacturer-brand origin for cars.
///
/// A brand maps to the country of the marque, not the factory, the seller,
/// or the country where the advertisement was published. Unknown and
/// ambiguous marques are absent, so a filter never guesses them.
class VehicleBrand {
  const VehicleBrand({
    required this.id,
    required this.origins,
    required this.aliases,
  });

  /// Stable identifier. It is not translated and is not a listing value.
  final String id;

  /// ISO-style origin codes. A documented joint marque may have more than one.
  final List<String> origins;

  /// English and Arabic names, including the values the forms already store.
  final List<String> aliases;
}

/// European marque countries. Germany is included, so a German brand matches
/// both the Germany flag and the Europe flag.
const List<String> europeanManufacturerCodes = [
  'al',
  'ad',
  'at',
  'be',
  'ba',
  'bg',
  'hr',
  'cy',
  'cz',
  'dk',
  'ee',
  'fi',
  'fr',
  'de',
  'gr',
  'hu',
  'is',
  'ie',
  'it',
  'lv',
  'li',
  'lt',
  'lu',
  'mt',
  'md',
  'mc',
  'me',
  'nl',
  'mk',
  'no',
  'pl',
  'pt',
  'ro',
  'sm',
  'rs',
  'sk',
  'si',
  'es',
  'se',
  'ch',
  'ua',
  'gb',
  'va',
];

const List<VehicleBrand> vehicleBrands = [
  VehicleBrand(id: 'toyota', origins: ['jp'], aliases: ['toyota', 'تويوتا']),
  VehicleBrand(id: 'honda', origins: ['jp'], aliases: ['honda', 'هوندا']),
  VehicleBrand(id: 'nissan', origins: ['jp'], aliases: ['nissan', 'نيسان']),
  VehicleBrand(id: 'lexus', origins: ['jp'], aliases: ['lexus', 'لكزس']),
  VehicleBrand(id: 'mazda', origins: ['jp'], aliases: ['mazda', 'مازدا']),
  VehicleBrand(id: 'subaru', origins: ['jp'], aliases: ['subaru', 'سوبارو']),
  VehicleBrand(
    id: 'mitsubishi',
    origins: ['jp'],
    aliases: ['mitsubishi', 'ميتسوبيشي'],
  ),
  VehicleBrand(id: 'suzuki', origins: ['jp'], aliases: ['suzuki', 'سوزوكي']),
  VehicleBrand(id: 'hyundai', origins: ['kr'], aliases: ['hyundai', 'هيونداي']),
  VehicleBrand(id: 'kia', origins: ['kr'], aliases: ['kia', 'كيا']),
  VehicleBrand(id: 'genesis', origins: ['kr'], aliases: ['genesis', 'جينيسيس']),
  VehicleBrand(
    id: 'infiniti',
    origins: ['jp'],
    aliases: ['infiniti', 'إنفينيتي', 'انفينيتي'],
  ),
  VehicleBrand(
    id: 'daihatsu',
    origins: ['jp'],
    aliases: ['daihatsu', 'دايهاتسو'],
  ),
  VehicleBrand(
    id: 'isuzu',
    origins: ['jp'],
    aliases: ['isuzu', 'إيسوزو', 'ايسوزو'],
  ),
  VehicleBrand(id: 'ford', origins: ['us'], aliases: ['ford', 'فورد']),
  VehicleBrand(
    id: 'chevrolet',
    origins: ['us'],
    aliases: ['chevrolet', 'chevy', 'شيفروليه', 'شفروليه'],
  ),
  VehicleBrand(id: 'tesla', origins: ['us'], aliases: ['tesla', 'تسلا']),
  VehicleBrand(
    id: 'gmc',
    origins: ['us'],
    aliases: ['gmc', 'جي ام سي', 'جي إم سي'],
  ),
  VehicleBrand(
    id: 'cadillac',
    origins: ['us'],
    aliases: ['cadillac', 'كاديلاك'],
  ),
  VehicleBrand(id: 'jeep', origins: ['us'], aliases: ['jeep', 'جيب']),
  VehicleBrand(id: 'dodge', origins: ['us'], aliases: ['dodge', 'دودج']),
  VehicleBrand(
    id: 'chrysler',
    origins: ['us'],
    aliases: ['chrysler', 'كرايسلر'],
  ),
  VehicleBrand(id: 'lincoln', origins: ['us'], aliases: ['lincoln', 'لينكولن']),
  VehicleBrand(id: 'ram', origins: ['us'], aliases: ['ram', 'رام']),
  VehicleBrand(id: 'buick', origins: ['us'], aliases: ['buick', 'بيويك']),
  VehicleBrand(id: 'rivian', origins: ['us'], aliases: ['rivian', 'ريفيان']),
  VehicleBrand(id: 'lucid', origins: ['us'], aliases: ['lucid', 'لوسيد']),
  VehicleBrand(id: 'byd', origins: ['cn'], aliases: ['byd', 'بي واي دي']),
  VehicleBrand(id: 'geely', origins: ['cn'], aliases: ['geely', 'جيلي']),
  VehicleBrand(id: 'chery', origins: ['cn'], aliases: ['chery', 'شيري']),
  VehicleBrand(id: 'haval', origins: ['cn'], aliases: ['haval', 'هافال']),
  VehicleBrand(
    id: 'great-wall',
    origins: ['cn'],
    aliases: ['great wall', 'gwm', 'جريت وول'],
  ),
  VehicleBrand(id: 'changan', origins: ['cn'], aliases: ['changan', 'شانجان']),
  VehicleBrand(id: 'hongqi', origins: ['cn'], aliases: ['hongqi', 'هونشي']),
  VehicleBrand(id: 'nio', origins: ['cn'], aliases: ['nio', 'نيو']),
  VehicleBrand(
    id: 'xpeng',
    origins: ['cn'],
    aliases: ['xpeng', 'إكس بنج', 'اكس بنج'],
  ),
  VehicleBrand(
    id: 'li-auto',
    origins: ['cn'],
    aliases: ['li auto', 'لي أوتو', 'لي اوتو'],
  ),
  VehicleBrand(id: 'zeekr', origins: ['cn'], aliases: ['zeekr', 'زيكر']),
  VehicleBrand(id: 'jetour', origins: ['cn'], aliases: ['jetour', 'جيتور']),
  VehicleBrand(
    id: 'omoda',
    origins: ['cn'],
    aliases: ['omoda', 'أومودا', 'اومودا'],
  ),
  VehicleBrand(
    id: 'bmw',
    origins: ['de'],
    aliases: ['bmw', 'بي ام دبليو', 'بي إم دبليو'],
  ),
  VehicleBrand(
    id: 'mercedes-benz',
    origins: ['de'],
    aliases: [
      'mercedes',
      'mercedes-benz',
      'mercedes benz',
      'مرسيدس',
      'مرسيدس بنز',
    ],
  ),
  VehicleBrand(
    id: 'volkswagen',
    origins: ['de'],
    aliases: ['volkswagen', 'vw', 'فولكسفاغن', 'فولكس فاجن'],
  ),
  VehicleBrand(id: 'audi', origins: ['de'], aliases: ['audi', 'أودي', 'اودي']),
  VehicleBrand(id: 'porsche', origins: ['de'], aliases: ['porsche', 'بورشه']),
  VehicleBrand(id: 'opel', origins: ['de'], aliases: ['opel', 'أوبل', 'اوبل']),
  VehicleBrand(id: 'maybach', origins: ['de'], aliases: ['maybach', 'مايباخ']),
  VehicleBrand(id: 'volvo', origins: ['se'], aliases: ['volvo', 'فولفو']),
  VehicleBrand(id: 'saab', origins: ['se'], aliases: ['saab', 'ساب']),
  VehicleBrand(
    id: 'koenigsegg',
    origins: ['se'],
    aliases: ['koenigsegg', 'كونيجسيج'],
  ),
  VehicleBrand(
    id: 'polestar',
    origins: ['se'],
    aliases: ['polestar', 'بولستار'],
  ),
  VehicleBrand(id: 'ferrari', origins: ['it'], aliases: ['ferrari', 'فيراري']),
  VehicleBrand(
    id: 'lamborghini',
    origins: ['it'],
    aliases: ['lamborghini', 'لامبورغيني', 'لامبورجيني'],
  ),
  VehicleBrand(
    id: 'maserati',
    origins: ['it'],
    aliases: ['maserati', 'مازيراتي'],
  ),
  VehicleBrand(
    id: 'alfa-romeo',
    origins: ['it'],
    aliases: ['alfa romeo', 'alfa-romeo', 'ألفا روميو', 'الفا روميو'],
  ),
  VehicleBrand(id: 'fiat', origins: ['it'], aliases: ['fiat', 'فيات']),
  VehicleBrand(id: 'pagani', origins: ['it'], aliases: ['pagani', 'باجاني']),
  VehicleBrand(id: 'peugeot', origins: ['fr'], aliases: ['peugeot', 'بيجو']),
  VehicleBrand(
    id: 'citroen',
    origins: ['fr'],
    aliases: ['citroen', 'citroën', 'ستروين', 'سيتروين'],
  ),
  VehicleBrand(id: 'renault', origins: ['fr'], aliases: ['renault', 'رينو']),
  VehicleBrand(id: 'ds', origins: ['fr'], aliases: ['ds', 'دي اس']),
  VehicleBrand(id: 'bugatti', origins: ['fr'], aliases: ['bugatti', 'بوجاتي']),
  VehicleBrand(
    id: 'alpine',
    origins: ['fr'],
    aliases: ['alpine', 'ألبين', 'البين'],
  ),
  VehicleBrand(
    id: 'land-rover',
    origins: ['gb'],
    aliases: ['land rover', 'land-rover', 'لاند روفر'],
  ),
  VehicleBrand(id: 'jaguar', origins: ['gb'], aliases: ['jaguar', 'جاكوار']),
  VehicleBrand(id: 'bentley', origins: ['gb'], aliases: ['bentley', 'بنتلي']),
  VehicleBrand(
    id: 'rolls-royce',
    origins: ['gb'],
    aliases: ['rolls-royce', 'rolls royce', 'رولز رويس'],
  ),
  VehicleBrand(
    id: 'aston-martin',
    origins: ['gb'],
    aliases: ['aston martin', 'aston-martin', 'أستون مارتن', 'استون مارتن'],
  ),
  VehicleBrand(id: 'mclaren', origins: ['gb'], aliases: ['mclaren', 'مكلارين']),
  VehicleBrand(id: 'mini', origins: ['gb'], aliases: ['mini', 'ميني']),
  // Morris Garages began in Britain. Later ownership does not change that.
  VehicleBrand(id: 'mg', origins: ['gb'], aliases: ['mg', 'ام جي', 'إم جي']),
  VehicleBrand(id: 'lotus', origins: ['gb'], aliases: ['lotus', 'لوتس']),
  VehicleBrand(id: 'seat', origins: ['es'], aliases: ['seat', 'سيات']),
  VehicleBrand(id: 'cupra', origins: ['es'], aliases: ['cupra', 'كوبرا']),
  VehicleBrand(
    id: 'skoda',
    origins: ['cz'],
    aliases: ['skoda', 'škoda', 'سكودا'],
  ),
  VehicleBrand(id: 'dacia', origins: ['ro'], aliases: ['dacia', 'داسيا']),
  VehicleBrand(
    id: 'exeed',
    origins: ['cn'],
    aliases: ['exeed', 'إكسيد', 'اكسيد'],
  ),
  VehicleBrand(id: 'jaecoo', origins: ['cn'], aliases: ['jaecoo', 'جيكو']),
  VehicleBrand(
    id: 'gac',
    origins: ['cn'],
    aliases: ['gac', 'جي ايه سي', 'جي إيه سي'],
  ),
  VehicleBrand(id: 'tank', origins: ['cn'], aliases: ['tank', 'تانك']),
  VehicleBrand(id: 'maxus', origins: ['cn'], aliases: ['maxus', 'ماكسوس']),
  VehicleBrand(id: 'foton', origins: ['cn'], aliases: ['foton', 'فوتون']),
  VehicleBrand(id: 'jac', origins: ['cn'], aliases: ['jac', 'جاك']),
  VehicleBrand(id: 'baic', origins: ['cn'], aliases: ['baic', 'بايك']),
  VehicleBrand(id: 'dfsk', origins: ['cn'], aliases: ['dfsk', 'دي اف اس كي']),
  VehicleBrand(id: 'kaiyi', origins: ['cn'], aliases: ['kaiyi', 'كايي']),
  VehicleBrand(
    id: 'forthing',
    origins: ['cn'],
    aliases: ['forthing', 'فورثينج'],
  ),
  VehicleBrand(id: 'bestune', origins: ['cn'], aliases: ['bestune', 'بيستون']),
  VehicleBrand(id: 'soueast', origins: ['cn'], aliases: ['soueast', 'ساوايست']),
  VehicleBrand(
    id: 'leapmotor',
    origins: ['cn'],
    aliases: ['leapmotor', 'ليب موتور'],
  ),
  VehicleBrand(
    id: 'dongfeng',
    origins: ['cn'],
    aliases: ['dongfeng', 'دونغ فينغ', 'دونغفنغ'],
  ),
  VehicleBrand(id: 'hino', origins: ['jp'], aliases: ['hino', 'هينو']),
  VehicleBrand(
    id: 'fuso',
    origins: ['jp'],
    aliases: ['fuso', 'mitsubishi fuso', 'فوسو'],
  ),
  VehicleBrand(id: 'scania', origins: ['se'], aliases: ['scania', 'سكانيا']),
  VehicleBrand(id: 'man', origins: ['de'], aliases: ['man', 'مان']),
  VehicleBrand(
    id: 'iveco',
    origins: ['it'],
    aliases: ['iveco', 'إيفيكو', 'ايفيكو'],
  ),
  VehicleBrand(id: 'daf', origins: ['nl'], aliases: ['daf', 'داف']),
  VehicleBrand(id: 'shacman', origins: ['cn'], aliases: ['shacman', 'شاكمان']),
  VehicleBrand(
    id: 'sinotruk',
    origins: ['cn'],
    aliases: ['sinotruk', 'سينوترك'],
  ),
  VehicleBrand(id: 'faw', origins: ['cn'], aliases: ['faw', 'فاو']),
  // Geely and Volvo Cars founded this marque together.
  VehicleBrand(
    id: 'lynk-co',
    origins: ['cn', 'se'],
    aliases: ['lynk & co', 'lynk and co', 'lynk', 'لينك اند كو', 'لينك آند كو'],
  ),
];

/// Lowercase, unfolded Arabic, with punctuation treated as a space.
String normalizeVehicleBrand(String value) {
  var text = value.trim().toLowerCase();
  text = text.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');
  const folded = {
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ى': 'ي',
    'ة': 'ه',
    'ؤ': 'و',
    'ئ': 'ي',
  };
  text = text.split('').map((char) => folded[char] ?? char).join();
  text = text.replaceAll('&', ' and ');
  text = text.replaceAll(RegExp(r'[^a-z0-9\u0600-\u06ff]+'), ' ');
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

final Map<String, VehicleBrand> _brandByAlias = _brandsByAlias();

Map<String, VehicleBrand> _brandsByAlias() {
  final map = <String, VehicleBrand>{};
  for (final brand in vehicleBrands) {
    for (final alias in brand.aliases) {
      final key = normalizeVehicleBrand(alias);
      if (key.isEmpty) continue;
      final current = map[key];
      if (current != null && current.id != brand.id) continue;
      map[key] = brand;
    }
  }
  return map;
}

/// Normalized aliases claimed by two different marques. The catalog has none.
List<String> vehicleBrandAliasConflicts() {
  final owner = <String, String>{};
  final conflicts = <String>[];
  for (final brand in vehicleBrands) {
    for (final alias in brand.aliases) {
      final key = normalizeVehicleBrand(alias);
      if (key.isEmpty) continue;
      final previous = owner[key];
      if (previous != null && previous != brand.id) {
        conflicts.add('$key:$previous:${brand.id}');
      } else {
        owner[key] = brand.id;
      }
    }
  }
  return conflicts;
}

/// Origin codes for [make], or an empty list when the marque is unknown.
List<String> vehicleBrandOrigins(String? make) {
  if (make == null) return const [];
  final key = normalizeVehicleBrand(make);
  if (key.isEmpty) return const [];
  return _brandByAlias[key]?.origins ?? const [];
}

/// Stored attribute written by the car form. Older listings omit it.
const String manufacturerOriginKey = 'manufacturer_origin';

/// Vehicles browsing flags, in the order shown under New Cars and Used Cars.
const List<String> manufacturerOriginFlags = [
  'us',
  'cn',
  'jp',
  'de',
  'europe',
  'kr',
];

/// Countries a seller can store. Europe is a browsing group, not a country.
class ManufacturerCountry {
  const ManufacturerCountry({
    required this.code,
    required this.flag,
    required this.labelEn,
    required this.labelAr,
  });

  final String code;
  final String flag;
  final String labelEn;
  final String labelAr;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? labelAr : labelEn;
}

const List<ManufacturerCountry> manufacturerCountries = [
  ManufacturerCountry(
    code: 'us',
    flag: '🇺🇸',
    labelEn: 'United States',
    labelAr: 'الولايات المتحدة',
  ),
  ManufacturerCountry(
    code: 'jp',
    flag: '🇯🇵',
    labelEn: 'Japan',
    labelAr: 'اليابان',
  ),
  ManufacturerCountry(
    code: 'de',
    flag: '🇩🇪',
    labelEn: 'Germany',
    labelAr: 'ألمانيا',
  ),
  ManufacturerCountry(
    code: 'cn',
    flag: '🇨🇳',
    labelEn: 'China',
    labelAr: 'الصين',
  ),
  ManufacturerCountry(
    code: 'kr',
    flag: '🇰🇷',
    labelEn: 'South Korea',
    labelAr: 'كوريا الجنوبية',
  ),
  ManufacturerCountry(
    code: 'gb',
    flag: '🇬🇧',
    labelEn: 'United Kingdom',
    labelAr: 'المملكة المتحدة',
  ),
  ManufacturerCountry(
    code: 'se',
    flag: '🇸🇪',
    labelEn: 'Sweden',
    labelAr: 'السويد',
  ),
  ManufacturerCountry(
    code: 'it',
    flag: '🇮🇹',
    labelEn: 'Italy',
    labelAr: 'إيطاليا',
  ),
  ManufacturerCountry(
    code: 'fr',
    flag: '🇫🇷',
    labelEn: 'France',
    labelAr: 'فرنسا',
  ),
  ManufacturerCountry(
    code: 'es',
    flag: '🇪🇸',
    labelEn: 'Spain',
    labelAr: 'إسبانيا',
  ),
  ManufacturerCountry(
    code: 'cz',
    flag: '🇨🇿',
    labelEn: 'Czechia',
    labelAr: 'التشيك',
  ),
  ManufacturerCountry(
    code: 'ro',
    flag: '🇷🇴',
    labelEn: 'Romania',
    labelAr: 'رومانيا',
  ),
  ManufacturerCountry(
    code: 'nl',
    flag: '🇳🇱',
    labelEn: 'Netherlands',
    labelAr: 'هولندا',
  ),
];

/// The country to preselect for [make], or null when the marque is unknown.
///
/// The value is a country code. A German brand suggests Germany, which also
/// matches the Europe flag. A joint marque suggests one documented country.
String? suggestedManufacturerOrigin(String? make) {
  final origins = vehicleBrandOrigins(make);
  if (origins.isEmpty) return null;
  if (origins.length == 1) return origins.first;
  const preference = [
    'de',
    'us',
    'jp',
    'cn',
    'kr',
    'gb',
    'se',
    'it',
    'fr',
    'es',
    'cz',
    'ro',
    'nl',
  ];
  for (final code in preference) {
    if (origins.contains(code)) return code;
  }
  return origins.first;
}

/// The country to show when an existing car is opened for editing.
///
/// A saved country is kept when the catalog allows it for that brand. Anything
/// else falls back to the suggestion, and an unknown brand stays empty.
String? restoredManufacturerOrigin({
  required bool carSale,
  required Object? saved,
  required String? brand,
}) {
  if (!carSale) return null;
  if (saved is String && manufacturerOriginAllowed(brand, saved)) return saved;
  return suggestedManufacturerOrigin(brand);
}

/// True when [origin] is one of the documented countries for [make].
///
/// An unknown marque has no allowed country. A region such as Europe is not a
/// country and cannot be stored.
bool manufacturerOriginAllowed(String? make, String? origin) {
  if (origin == null || origin.isEmpty) return false;
  return vehicleBrandOrigins(make).contains(origin);
}

/// Whether one stored listing belongs on a browsing flag.
///
/// A saved country is used only when the catalog documents it for that brand.
/// Every other listing, including those with no saved country, uses the brand.
/// An unknown brand matches nothing.
bool listingMatchesOriginFlag(Map<String, Object?> attributes, String flag) {
  final codes = _flagCodes(flag);
  if (codes == null) return false;
  final make = attributes['make'];
  final origins = vehicleBrandOrigins(make is String ? make : null);
  final saved = attributes[manufacturerOriginKey];
  final effective = saved is String && origins.contains(saved)
      ? <String>[saved]
      : origins;
  return effective.any(codes.contains);
}

/// True when the manufacturer's brand belongs to [flag].
bool vehicleBrandMatchesFlag(String? make, String flag) {
  final codes = _flagCodes(flag);
  if (codes == null) return false;
  final origins = vehicleBrandOrigins(make);
  return origins.any(codes.contains);
}

/// Brand spellings whose origin intersects [originCodes].
///
/// These are the literals the database compares with the stored make before
/// it applies the page limit. An unknown make is not in the list.
List<String> vehicleMakeAliasesForOrigins(List<String> originCodes) {
  if (originCodes.isEmpty) return const [];
  final wanted = originCodes.toSet();
  final aliases = <String>{};
  for (final brand in vehicleBrands) {
    if (!brand.origins.any(wanted.contains)) continue;
    for (final alias in brand.aliases) {
      final clean = alias.trim();
      if (clean.isNotEmpty) aliases.add(clean);
    }
  }
  return aliases.toList()..sort();
}

/// PostgREST predicate applied before the page limit.
///
/// A saved country matches its flag, and every European country also matches
/// Europe. A listing with no saved country matches only a verified brand.
String vehicleOriginListingFilter(String flag) {
  final codes = _flagCodes(flag);
  if (codes == null) return '';
  final saved = [
    for (final country in manufacturerCountries)
      if (codes.contains(country.code)) country.code,
  ];
  final savedClause = saved
      .map((value) => 'attributes->>$manufacturerOriginKey.eq.$value')
      .join(',');
  final aliases = vehicleMakeAliasesForOrigins(codes.toList());
  if (aliases.isEmpty) return savedClause;
  final makes = [
    for (final alias in aliases)
      'attributes->>make.ilike.${_postgrestLiteral(alias)}',
  ].join(',');
  return '$savedClause,and(attributes->>$manufacturerOriginKey.is.null,or($makes))';
}

String _postgrestLiteral(String value) {
  return '"${value.replaceAll('"', '').trim()}"';
}

Set<String>? _flagCodes(String flag) {
  return switch (flag) {
    'us' => const {'us'},
    'cn' => const {'cn'},
    'jp' => const {'jp'},
    'de' => const {'de'},
    'europe' => europeanManufacturerCodes.toSet(),
    'kr' => const {'kr'},
    _ => null,
  };
}
