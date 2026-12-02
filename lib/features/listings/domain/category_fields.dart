import 'catalog_fields.dart';
import 'listing_models.dart';

/// Why a listing form shows an extra note. This is not a stored credential
/// or a claim that ALSOOR verified the seller.
enum CategoryListingNotice {
  sensitiveService,
  accountSafety,
  animalClaim,
  authenticity,
  jobPreference,
}

CategoryListingNotice? categoryListingNoticeFor(String? slug) {
  return switch (slug) {
    'services-government-paperwork' ||
    'services-domestic-labor' ||
    'services-medical' ||
    'services-business-licensing' ||
    'electronics-phone-numbers' => CategoryListingNotice.sensitiveService,
    'electronics-gaming-accounts' => CategoryListingNotice.accountSafety,
    _ => switch (expandedListingNoticeFor(slug)) {
      ExpandedListingNotice.animalClaim => CategoryListingNotice.animalClaim,
      ExpandedListingNotice.authenticity => CategoryListingNotice.authenticity,
      ExpandedListingNotice.jobPreference =>
        CategoryListingNotice.jobPreference,
      null => null,
    },
  };
}

/// Fields for one subcategory. Null means the category keeps its stored rules.
///
/// Price, description, and condition stay on the listing itself. These lists
/// are the extra details, and every entry is optional.
List<ListingAttribute>? categoryAttributeCatalog(String? slug) {
  final expanded = expandedCategoryCatalog(slug);
  if (expanded != null) return expanded;
  if (slug == 'real-estate' || (slug?.startsWith('real-estate-') ?? false)) {
    return realEstateBrowseFields(slug);
  }
  if (slug == 'electronics-computer-components' ||
      (slug?.startsWith('electronics-pc-') ?? false)) {
    return _fields[_Profile.computerAccessory];
  }
  final profile = _profiles[slug];
  if (profile == null) return null;
  return _fields[profile];
}

enum _Profile {
  phone,
  phoneAccessory,
  tabletLaptop,
  desktop,
  computerAccessory,
  monitor,
  securityCamera,
  camera,
  console,
  game,
  gamingAccount,
  appliance,
  wearable,
  network,
  television,
  electronicsService,
  contracting,
  generalService,
  campStay,
  campPower,
  campFishing,
  campGoods,
  sportsVenue,
  sportsGear,
}

const _profiles = <String, _Profile>{
  'electronics-phones': _Profile.phone,
  'electronics-iphone': _Profile.phone,
  'electronics-samsung': _Profile.phone,
  'electronics-huawei': _Profile.phone,
  'electronics-xiaomi': _Profile.phone,
  'electronics-phones-other': _Profile.phone,
  'electronics-phone-accessories': _Profile.phoneAccessory,
  'electronics-tablets': _Profile.tabletLaptop,
  'electronics-laptops': _Profile.tabletLaptop,
  'electronics-pcs': _Profile.desktop,
  'electronics-desktops': _Profile.console,
  'electronics-computer-accessories': _Profile.computerAccessory,
  'electronics-monitors': _Profile.monitor,
  'electronics-security-cameras': _Profile.securityCamera,
  'electronics-digital-cameras': _Profile.camera,
  'electronics-professional-cameras': _Profile.camera,
  'electronics-playstation': _Profile.console,
  'electronics-nintendo-switch': _Profile.console,
  'electronics-xbox': _Profile.console,
  'electronics-video-games': _Profile.game,
  'electronics-gaming-cards': _Profile.game,
  'electronics-gaming-accounts': _Profile.gamingAccount,
  'electronics-appliances': _Profile.appliance,
  'electronics-headphones': _Profile.wearable,
  'electronics-smartwatches': _Profile.wearable,
  'electronics-routers': _Profile.network,
  'electronics-networking': _Profile.network,
  'electronics-navigation': _Profile.network,
  'electronics-printers': _Profile.network,
  'electronics-receivers': _Profile.network,
  'electronics-other': _Profile.network,
  'electronics-televisions': _Profile.television,
  'electronics-services': _Profile.electronicsService,
  'electronics-repair': _Profile.electronicsService,
  'contracting-pest-control': _Profile.contracting,
  'contracting-plumbing': _Profile.contracting,
  'contracting-drains': _Profile.contracting,
  'contracting-locksmith': _Profile.contracting,
  'contracting-ac': _Profile.contracting,
  'contracting-painting': _Profile.contracting,
  'contracting-interior': _Profile.contracting,
  'contracting-garden-design': _Profile.contracting,
  'contracting-landscaping': _Profile.contracting,
  'contracting-appliance-repair': _Profile.contracting,
  'contracting-electrical': _Profile.contracting,
  'contracting-tiles': _Profile.contracting,
  'contracting-flooring': _Profile.contracting,
  'contracting-insulation': _Profile.contracting,
  'contracting-welding': _Profile.contracting,
  'contracting-carpentry': _Profile.contracting,
  'contracting-aluminum': _Profile.contracting,
  'contracting-glass': _Profile.contracting,
  'contracting-construction': _Profile.contracting,
  'contracting-doors': _Profile.contracting,
  'contracting-elevators': _Profile.contracting,
  'contracting-ventilation': _Profile.contracting,
  'contracting-water-tanks': _Profile.contracting,
  'contracting-agriculture': _Profile.contracting,
  'contracting-materials': _Profile.contracting,
  'services-satellite': _Profile.generalService,
  'services-moving': _Profile.generalService,
  'services-cleaning': _Profile.generalService,
  'services-government-paperwork': _Profile.generalService,
  'services-domestic-labor': _Profile.generalService,
  'services-weddings': _Profile.generalService,
  'services-tailoring': _Profile.generalService,
  'services-medical': _Profile.generalService,
  'services-travel': _Profile.generalService,
  'services-salons': _Profile.generalService,
  'services-laundry': _Profile.generalService,
  'services-food': _Profile.generalService,
  'services-business-licensing': _Profile.generalService,
  'services-advertising': _Profile.generalService,
  'services-delivery': _Profile.generalService,
  'services-other': _Profile.generalService,
  'camping-bouncy-castles': _Profile.campStay,
  'camping-tents': _Profile.campStay,
  'camping-trips': _Profile.campStay,
  'camping-cabins': _Profile.campStay,
  'camping-rentals': _Profile.campStay,
  'camping-generators': _Profile.campPower,
  'camping-solar': _Profile.campPower,
  'camping-satellite': _Profile.campPower,
  'camping-fishing': _Profile.campFishing,
  'camping-supplies': _Profile.campGoods,
  'camping-charcoal': _Profile.campGoods,
  'camping-firewood': _Profile.campGoods,
  'camping-other': _Profile.campGoods,
  'sports-gyms': _Profile.sportsVenue,
  'sports-resorts': _Profile.sportsVenue,
  'sports-fields': _Profile.sportsVenue,
  'sports-football': _Profile.sportsGear,
  'sports-padel': _Profile.sportsGear,
  'sports-bicycles': _Profile.sportsGear,
  'sports-hunting': _Profile.sportsGear,
  'sports-fishing': _Profile.sportsGear,
  'sports-sportswear': _Profile.sportsGear,
  'sports-equipment': _Profile.sportsGear,
  'sports-other': _Profile.sportsGear,
};

ListingAttribute _text(String key, String en, String ar) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.text,
    isRequired: false,
  );
}

ListingAttribute _number(String key, String en, String ar) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.integer,
    min: 0,
    max: 80,
    isRequired: false,
  );
}

ListingAttribute _bool(String key, String en, String ar) {
  return ListingAttribute(
    key: key,
    labelEn: en,
    labelAr: ar,
    type: ListingAttributeType.boolean,
    isRequired: false,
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

ListingAttributeOption _option(String value, String en, String ar) {
  return ListingAttributeOption(value: value, labelEn: en, labelAr: ar);
}

final _storage = _select('storage', 'Storage capacity', 'سعة التخزين', [
  _option('8gb', '8 GB', '8 جيجا'),
  _option('16gb', '16 GB', '16 جيجا'),
  _option('32gb', '32 GB', '32 جيجا'),
  _option('64gb', '64 GB', '64 جيجا'),
  _option('128gb', '128 GB', '128 جيجا'),
  _option('256gb', '256 GB', '256 جيجا'),
  _option('512gb', '512 GB', '512 جيجا'),
  _option('1tb', '1 TB', '1 تيرا'),
  _option('2tb', '2 TB', '2 تيرا'),
  _option('4tb', '4 TB', '4 تيرا'),
  _option('8tb', '8 TB', '8 تيرا'),
  _option('other', 'Other', 'أخرى'),
]);

final _ram = _select('ram', 'RAM', 'الذاكرة', [
  _option('2gb', '2 GB', '2 جيجا'),
  _option('4gb', '4 GB', '4 جيجا'),
  _option('6gb', '6 GB', '6 جيجا'),
  _option('8gb', '8 GB', '8 جيجا'),
  _option('12gb', '12 GB', '12 جيجا'),
  _option('16gb', '16 GB', '16 جيجا'),
  _option('32gb', '32 GB', '32 جيجا'),
  _option('64gb', '64 GB', '64 جيجا'),
  _option('other', 'Other', 'أخرى'),
]);

final _battery =
    _select('battery_condition', 'Battery condition', 'حالة البطارية', [
      _option('excellent', 'Excellent', 'ممتازة'),
      _option('good', 'Good', 'جيدة'),
      _option('fair', 'Fair', 'متوسطة'),
      _option('weak', 'Weak', 'ضعيفة'),
      _option('replaced', 'Replaced', 'مستبدلة'),
    ]);

final _warranty = _select('warranty', 'Warranty', 'الضمان', [
  _option('none', 'No warranty', 'بدون ضمان'),
  _option('remaining', 'Warranty remaining', 'الضمان ساري'),
  _option('expired', 'Warranty expired', 'الضمان منتهٍ'),
]);

final _connectivity = _select('connectivity', 'Connectivity', 'الاتصال', [
  _option('wifi', 'Wi-Fi', 'واي فاي'),
  _option('bluetooth', 'Bluetooth', 'بلوتوث'),
  _option('cellular', 'Cellular', 'شبكة الجوال'),
  _option('wired', 'Wired', 'سلكي'),
  _option('other', 'Other', 'أخرى'),
]);

final _offer = _select('offer_type', 'Sale or rental', 'بيع أو إيجار', [
  _option('sale', 'For sale', 'للبيع'),
  _option('rent', 'For rent', 'للإيجار'),
]);

final _pricing = _select('pricing_method', 'Pricing method', 'طريقة التسعير', [
  _option('fixed', 'Fixed price', 'سعر ثابت'),
  _option('quotation', 'Quotation', 'حسب المعاينة'),
]);

final _platform = _select('platform', 'Platform', 'المنصة', [
  _option('playstation', 'PlayStation', 'بلايستيشن'),
  _option('xbox', 'Xbox', 'إكس بوكس'),
  _option('pc', 'PC', 'كمبيوتر'),
  _option('nintendo', 'Nintendo', 'نينتندو'),
  _option('mobile', 'Mobile', 'جوال'),
  _option('other', 'Other', 'أخرى'),
]);

final _membership = _select(
  'membership_type',
  'Membership or rental type',
  'نوع الاشتراك أو التأجير',
  [
    _option('membership', 'Membership', 'اشتراك'),
    _option('day-pass', 'Day pass', 'دخول يومي'),
    _option('session', 'Session', 'حصة'),
    _option('rental', 'Rental', 'تأجير'),
    _option('other', 'Other', 'أخرى'),
  ],
);

final _manufacturer = _text('manufacturer', 'Manufacturer', 'الشركة المصنعة');
final _model = _text('model', 'Model', 'الطراز');
final _color = _text('color', 'Color', 'اللون');
final _accessories = _text(
  'accessories_included',
  'Accessories included',
  'الملحقات المشمولة',
);
final _processor = _text('processor', 'Processor', 'المعالج');
final _graphics = _text('graphics', 'Graphics', 'كرت الشاشة');
final _screenSize = _text('screen_size', 'Screen size', 'مقاس الشاشة');
final _resolution = _text(
  'screen_resolution',
  'Screen resolution',
  'دقة الشاشة',
);
final _lens = _text(
  'lens_compatibility',
  'Lens compatibility',
  'توافق العدسات',
);
final _cameraType = _text('camera_type', 'Camera type', 'نوع الكاميرا');
final _edition = _text('edition', 'Edition', 'الإصدار');
final _capacity = _text('capacity', 'Capacity', 'السعة');
final _dimensions = _text('dimensions', 'Dimensions', 'الأبعاد');
final _serviceArea = _text('service_area', 'Service area', 'نطاق الخدمة');
final _availability = _text('availability', 'Availability', 'التوفر');
final _experience = _number('experience_years', 'Experience', 'سنوات الخبرة');
final _materials = _bool(
  'materials_supplied',
  'Materials supplied',
  'المواد مشمولة',
);
final _serviceLocation = _text(
  'service_location',
  'Service location',
  'موقع الخدمة',
);
final _duration = _text('service_duration', 'Service duration', 'مدة الخدمة');
final _appointment = _text(
  'appointment_availability',
  'Appointment availability',
  'مواعيد الحجز',
);
final _rentalDuration = _text(
  'rental_duration',
  'Rental duration',
  'مدة الإيجار',
);
final _power = _text('power_rating', 'Power rating', 'قدرة التشغيل');
final _equipment = _text(
  'equipment_included',
  'Equipment included',
  'المعدات المشمولة',
);
final _size = _text('size', 'Size', 'المقاس');
final _equipmentType = _text('equipment_type', 'Equipment type', 'نوع المعدة');
final _productType = _text('product_type', 'Product type', 'نوع المنتج');
final _serviceType = _text('service_type', 'Service type', 'نوع الخدمة');
final _specialty = _text('specialty', 'Specialty', 'التخصص');
final _session = _text('session_duration', 'Session duration', 'مدة الحصة');
final _location = _text('location_details', 'Location', 'الموقع');

final _fields = <_Profile, List<ListingAttribute>>{
  _Profile.phone: [
    _manufacturer,
    _model,
    _storage,
    _ram,
    _color,
    _battery,
    _warranty,
    _accessories,
  ],
  _Profile.phoneAccessory: [_manufacturer, _model, _color, _warranty],
  _Profile.tabletLaptop: [
    _manufacturer,
    _model,
    _processor,
    _ram,
    _storage,
    _graphics,
    _screenSize,
    _warranty,
  ],
  _Profile.desktop: [
    _manufacturer,
    _model,
    _processor,
    _ram,
    _storage,
    _graphics,
    _warranty,
  ],
  _Profile.computerAccessory: [_manufacturer, _model, _warranty],
  _Profile.monitor: [_manufacturer, _model, _screenSize, _resolution],
  _Profile.securityCamera: [
    _manufacturer,
    _model,
    _resolution,
    _cameraType,
    _connectivity,
  ],
  _Profile.camera: [_manufacturer, _model, _resolution, _lens, _cameraType],
  _Profile.console: [_platform, _edition, _storage, _warranty],
  _Profile.game: [_platform, _edition],
  _Profile.gamingAccount: [_platform],
  _Profile.appliance: [_manufacturer, _model, _capacity, _dimensions],
  _Profile.wearable: [_manufacturer, _model, _color, _connectivity],
  _Profile.network: [_manufacturer, _model, _connectivity],
  _Profile.television: [_manufacturer, _model, _screenSize, _resolution],
  _Profile.electronicsService: [_serviceArea, _pricing, _availability],
  _Profile.contracting: [
    _serviceArea,
    _specialty,
    _pricing,
    _availability,
    _experience,
    _materials,
  ],
  _Profile.generalService: [
    _serviceType,
    _specialty,
    _serviceLocation,
    _pricing,
    _availability,
    _duration,
    _appointment,
  ],
  _Profile.campStay: [
    _manufacturer,
    _productType,
    _offer,
    _capacity,
    _size,
    _rentalDuration,
    _equipment,
    _availability,
  ],
  _Profile.campPower: [
    _manufacturer,
    _productType,
    _offer,
    _power,
    _equipment,
    _availability,
  ],
  _Profile.campFishing: [
    _manufacturer,
    _productType,
    _offer,
    _equipment,
    _availability,
  ],
  _Profile.campGoods: [
    _manufacturer,
    _productType,
    _offer,
    _size,
    _availability,
  ],
  _Profile.sportsVenue: [_membership, _session, _location, _availability],
  _Profile.sportsGear: [_manufacturer, _equipmentType, _size],
};
