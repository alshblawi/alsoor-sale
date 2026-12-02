import 'ad_category.dart';
import 'catalog_hubs.dart';
import 'category_hub_tile.dart';

/// A labelled block of category tiles, such as Mobile phones.
class CategoryHubSection {
  const CategoryHubSection({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.tiles,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final List<CategoryHubTile> tiles;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}

/// Keeps one exact Other / أخرى tile at the end of its own group.
///
/// Tiles are matched by slug, so two categories that share a label stay
/// separate when they are not in the same list. A future tile named exactly
/// Other moves to the end without a new sort list.
List<CategoryHubTile> tilesWithOtherLast(List<CategoryHubTile> tiles) {
  final seen = <String>{};
  final rest = <CategoryHubTile>[];
  final others = <CategoryHubTile>[];
  for (final tile in tiles) {
    if (!seen.add(tile.slug)) continue;
    final english = tile.nameEn.trim().toLowerCase();
    final arabic = tile.nameAr.trim();
    if (english == 'other' || arabic == 'أخرى') {
      others.add(tile);
    } else {
      rest.add(tile);
    }
  }
  return [...rest, ...others];
}

const _phone = 'electronics-phones';
const _computer = 'electronics-computers';
const _camera = 'electronics-cameras';
const _gaming = 'electronics-gaming';
const _electronics = 'electronics';
const _contracting = 'contracting';
const _services = 'services';
const _cleaning = 'services-cleaning';
const _moving = 'services-moving';
const _camping = 'camping';
const _tent = 'camping-tents';
const _sports = 'sports';
const _bicycle = 'sports-bicycles';

const computerComponentsSlug = 'electronics-computer-components';
const computerAccessoriesSlug = 'electronics-computer-accessories';
const computersSlug = 'electronics-pcs';

const computerComponentTiles = <CategoryHubTile>[
  CategoryHubTile(
    slug: 'electronics-pc-ram',
    imageSlug: 'electronics-pc-ram',
    nameEn: 'RAM',
    nameAr: 'رامات',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-motherboards',
    imageSlug: 'electronics-pc-motherboards',
    nameEn: 'Motherboards',
    nameAr: 'لوحات أم',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-headsets',
    imageSlug: 'electronics-pc-headsets',
    nameEn: 'Headphones & Headsets',
    nameAr: 'سماعات',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-storage',
    imageSlug: 'electronics-pc-storage',
    nameEn: 'Storage Drives',
    nameAr: 'هاردسكات',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-graphics',
    imageSlug: 'electronics-pc-graphics',
    nameEn: 'Graphics Cards',
    nameAr: 'كروت شاشة',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-flash',
    imageSlug: 'electronics-pc-flash',
    nameEn: 'USB Flash Drives',
    nameAr: 'فلاشات USB',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-processors',
    imageSlug: 'electronics-pc-processors',
    nameEn: 'Processors',
    nameAr: 'معالجات',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-power',
    imageSlug: 'electronics-pc-power',
    nameEn: 'Power Supplies',
    nameAr: 'مزودات الطاقة',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-cases',
    imageSlug: 'electronics-pc-cases',
    nameEn: 'PC Cases',
    nameAr: 'كيسات الكمبيوتر',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-cooling',
    imageSlug: 'electronics-pc-cooling',
    nameEn: 'PC Cooling',
    nameAr: 'تبريد الكمبيوتر',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-input',
    imageSlug: 'electronics-pc-input',
    nameEn: 'Keyboards & Mice',
    nameAr: 'كيبورد وماوس',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-monitors',
    imageSlug: 'electronics-pc-monitors',
    nameEn: 'Computer Monitors',
    nameAr: 'شاشات كمبيوتر',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-cables',
    imageSlug: 'electronics-pc-cables',
    nameEn: 'Cables',
    nameAr: 'وايرات وكيبلات',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-network',
    imageSlug: 'electronics-pc-network',
    nameEn: 'Network & Wi-Fi Adapters',
    nameAr: 'كروت شبكة وواي فاي',
  ),
  CategoryHubTile(
    slug: 'electronics-pc-other',
    imageSlug: 'electronics-pc-other',
    nameEn: 'Other',
    nameAr: 'أخرى',
  ),
];

/// The 18 Computer Accessories choices, in catalog order.
const accessoryChildOrder = <String>[
  'electronics-pc-storage',
  'electronics-pc-ram',
  'electronics-pc-processors',
  'electronics-pc-graphics',
  'electronics-pc-motherboards',
  'electronics-pc-cooling',
  'electronics-pc-power',
  'electronics-pc-cases',
  'electronics-pc-headsets',
  'electronics-pc-microphones',
  'electronics-pc-keyboards',
  'electronics-pc-mice',
  'electronics-monitors',
  'electronics-pc-cables',
  'electronics-pc-adapters',
  'electronics-pc-webcams',
  'electronics-pc-flash',
  'electronics-pc-other',
];

/// Older rows kept so existing listings stay inside Computer Accessories.
/// They are not tiles.
const preservedAccessorySlugs = <String>[
  computerComponentsSlug,
  'electronics-pc-input',
  'electronics-pc-network',
  'electronics-pc-monitors',
];

const realEstateSaleSlug = 'real-estate-sale';
const realEstateRentSlug = 'real-estate-rent';
const realEstateExchangeSlug = 'real-estate-exchange';

const realEstateSaleChildren = <String>[
  'real-estate-sale-house',
  'real-estate-sale-apartment',
  'real-estate-sale-land',
  'real-estate-sale-commercial',
  'real-estate-sale-chalet',
  'real-estate-sale-farm',
  'real-estate-sale-building',
  'real-estate-sale-wanted',
  'real-estate-sale-other',
];

const realEstateRentChildren = <String>[
  'real-estate-rent-house',
  'real-estate-rent-apartment',
  'real-estate-rent-chalet',
  'real-estate-rent-farm',
  'real-estate-rent-floor',
  'real-estate-rent-wanted',
  'real-estate-rent-building',
  'real-estate-rent-commercial',
  'real-estate-rent-other',
];

const realEstateExchangeChildren = <String>[
  'real-estate-exchange-plots',
  'real-estate-exchange-wanted',
  'real-estate-exchange-other',
];

/// Earlier property-type categories. They stay in the database because
/// listings can still reference them, and they are not shown as choices.
const retiredRealEstateSlugs = <String>[
  'real-estate-apartments',
  'real-estate-villas',
  'real-estate-land',
  'real-estate-offices',
  'real-estate-chalets',
];

/// Subcategory that owns this slug, when it is not a direct child of a
/// top-level category. Null keeps the existing top-level parent.
String? nestedCategoryParent(String slug) {
  if (realEstateSaleChildren.contains(slug)) return realEstateSaleSlug;
  if (realEstateRentChildren.contains(slug)) return realEstateRentSlug;
  if (realEstateExchangeChildren.contains(slug)) return realEstateExchangeSlug;
  if (accessoryChildOrder.contains(slug) ||
      preservedAccessorySlugs.contains(slug)) {
    return computerAccessoriesSlug;
  }
  return null;
}

bool computerComponentFamily(String? slug) {
  if (slug == computerComponentsSlug) return true;
  for (final tile in computerComponentTiles) {
    if (tile.slug == slug) return true;
  }
  return false;
}

List<String> get computerComponentSlugs => [
  computerComponentsSlug,
  for (final tile in computerComponentTiles) tile.slug,
];

CategoryHubTile _tile({
  required String slug,
  required String imageSlug,
  required String nameEn,
  required String nameAr,
}) {
  return CategoryHubTile(
    slug: slug,
    imageSlug: imageSlug,
    nameEn: nameEn,
    nameAr: nameAr,
  );
}

final electronicsHubSections = <CategoryHubSection>[
  CategoryHubSection(
    id: 'electronics-mobile',
    nameEn: 'Mobile phones',
    nameAr: 'الهواتف',
    tiles: [
      CategoryHubTile(
        slug: 'electronics-iphone',
        imageSlug: _phone,
        nameEn: 'iPhone',
        nameAr: 'آيفون',
      ),
      CategoryHubTile(
        slug: 'electronics-samsung',
        imageSlug: _phone,
        nameEn: 'Samsung Galaxy',
        nameAr: 'سامسونج جالكسي',
      ),
      CategoryHubTile(
        slug: 'electronics-huawei',
        imageSlug: _phone,
        nameEn: 'Huawei',
        nameAr: 'هواوي',
      ),
      CategoryHubTile(
        slug: 'electronics-xiaomi',
        imageSlug: _phone,
        nameEn: 'Xiaomi',
        nameAr: 'شاومي',
      ),
      CategoryHubTile(
        slug: 'electronics-phone-accessories',
        imageSlug: _phone,
        nameEn: 'Mobile Accessories',
        nameAr: 'إكسسوارات الهواتف',
      ),
      CategoryHubTile(
        slug: 'electronics-phones',
        imageSlug: _phone,
        nameEn: 'Other',
        nameAr: 'أخرى',
      ),
    ],
  ),
  CategoryHubSection(
    id: 'electronics-computers-group',
    nameEn: 'Computers & Tablets',
    nameAr: 'الكمبيوترات والأجهزة اللوحية',
    tiles: [
      CategoryHubTile(
        slug: computersSlug,
        imageSlug: computersSlug,
        nameEn: 'Computers',
        nameAr: 'أجهزة الكمبيوتر',
      ),
      CategoryHubTile(
        slug: 'electronics-tablets',
        imageSlug: 'electronics-tablets',
        nameEn: 'Tablets',
        nameAr: 'أجهزة لوحية',
      ),
      CategoryHubTile(
        slug: 'electronics-laptops',
        imageSlug: 'electronics-laptops',
        nameEn: 'Laptops',
        nameAr: 'أجهزة لابتوب',
      ),
      CategoryHubTile(
        slug: 'electronics-desktops',
        imageSlug: 'electronics-desktops',
        nameEn: 'Handheld Gaming Consoles',
        nameAr: 'أجهزة الألعاب المحمولة',
      ),
      CategoryHubTile(
        slug: computerAccessoriesSlug,
        imageSlug: computerAccessoriesSlug,
        nameEn: 'Computer Accessories',
        nameAr: 'مستلزمات الكمبيوتر',
      ),
      CategoryHubTile(
        slug: 'electronics-computers',
        imageSlug: _computer,
        nameEn: 'Other',
        nameAr: 'أخرى',
      ),
    ],
  ),
  CategoryHubSection(
    id: 'electronics-cameras-group',
    nameEn: 'Cameras',
    nameAr: 'الكاميرات',
    tiles: [
      CategoryHubTile(
        slug: 'electronics-security-cameras',
        imageSlug: _camera,
        nameEn: 'Security Cameras',
        nameAr: 'كاميرات مراقبة',
      ),
      CategoryHubTile(
        slug: 'electronics-digital-cameras',
        imageSlug: _camera,
        nameEn: 'Digital Cameras',
        nameAr: 'كاميرات رقمية',
      ),
      CategoryHubTile(
        slug: 'electronics-professional-cameras',
        imageSlug: _camera,
        nameEn: 'Professional Cameras',
        nameAr: 'كاميرات احترافية',
      ),
      CategoryHubTile(
        slug: 'electronics-cameras',
        imageSlug: _camera,
        nameEn: 'Other',
        nameAr: 'أخرى',
      ),
    ],
  ),
  CategoryHubSection(
    id: 'electronics-games',
    nameEn: 'Games',
    nameAr: 'الألعاب',
    tiles: gamesHubTiles,
  ),
  CategoryHubSection(
    id: 'electronics-other-group',
    nameEn: 'Other electronics',
    nameAr: 'إلكترونيات أخرى',
    tiles: [
      CategoryHubTile(
        slug: 'electronics-appliances',
        imageSlug: _electronics,
        nameEn: 'Home Appliances',
        nameAr: 'أجهزة منزلية',
      ),
      CategoryHubTile(
        slug: 'electronics-phone-numbers',
        imageSlug: _phone,
        nameEn: 'Phone Numbers',
        nameAr: 'أرقام هواتف',
      ),
      CategoryHubTile(
        slug: 'electronics-routers',
        imageSlug: _electronics,
        nameEn: 'Routers',
        nameAr: 'راوترات',
      ),
      CategoryHubTile(
        slug: 'electronics-networking',
        imageSlug: _electronics,
        nameEn: 'Networking Equipment',
        nameAr: 'معدات الشبكات',
      ),
      CategoryHubTile(
        slug: 'electronics-navigation',
        imageSlug: _electronics,
        nameEn: 'Navigation Devices',
        nameAr: 'أجهزة ملاحة',
      ),
      CategoryHubTile(
        slug: 'electronics-printers',
        imageSlug: _electronics,
        nameEn: 'Printers',
        nameAr: 'طابعات',
      ),
      CategoryHubTile(
        slug: 'electronics-smartwatches',
        imageSlug: _electronics,
        nameEn: 'Smartwatches',
        nameAr: 'ساعات ذكية',
      ),
      CategoryHubTile(
        slug: 'electronics-tvs',
        imageSlug: 'electronics-tvs',
        nameEn: 'TVs and audio',
        nameAr: 'تلفزيون وصوتيات',
      ),
      CategoryHubTile(
        slug: 'electronics-televisions',
        imageSlug: 'electronics-tvs',
        nameEn: 'Televisions',
        nameAr: 'تلفزيونات',
      ),
      CategoryHubTile(
        slug: 'electronics-receivers',
        imageSlug: 'electronics-tvs',
        nameEn: 'Receivers',
        nameAr: 'ريسيفرات',
      ),
      CategoryHubTile(
        slug: 'electronics-wanted',
        imageSlug: _electronics,
        nameEn: 'Wanted Electronics',
        nameAr: 'إلكترونيات مطلوبة',
      ),
      CategoryHubTile(
        slug: 'electronics-services',
        imageSlug: _services,
        nameEn: 'Electronics Services',
        nameAr: 'خدمات الإلكترونيات',
      ),
      CategoryHubTile(
        slug: 'electronics-repair',
        imageSlug: _services,
        nameEn: 'Electronics Repair',
        nameAr: 'صيانة الإلكترونيات',
      ),
      CategoryHubTile(
        slug: 'electronics-other',
        imageSlug: _electronics,
        nameEn: 'Other Electronics',
        nameAr: 'إلكترونيات أخرى',
      ),
    ],
  ),
];

final List<CategoryHubTile> contractingHubTiles = [
  _tile(
    slug: 'contracting-pest-control',
    imageSlug: _contracting,
    nameEn: 'Pest Control',
    nameAr: 'مكافحة الحشرات',
  ),
  _tile(
    slug: 'contracting-plumbing',
    imageSlug: 'contracting-plumbing',
    nameEn: 'Plumbing',
    nameAr: 'سباكة',
  ),
  _tile(
    slug: 'contracting-drains',
    imageSlug: 'contracting-plumbing',
    nameEn: 'Drain Cleaning',
    nameAr: 'تسليك المجاري',
  ),
  _tile(
    slug: 'contracting-locksmith',
    imageSlug: _contracting,
    nameEn: 'Locksmith Services',
    nameAr: 'خدمات الأقفال',
  ),
  _tile(
    slug: 'contracting-ac',
    imageSlug: _contracting,
    nameEn: 'Air Conditioning',
    nameAr: 'تكييف',
  ),
  _tile(
    slug: 'contracting-painting',
    imageSlug: 'contracting-finishing',
    nameEn: 'Painting',
    nameAr: 'صبغ',
  ),
  _tile(
    slug: 'contracting-interior',
    imageSlug: 'contracting-finishing',
    nameEn: 'Interior Decoration',
    nameAr: 'ديكور داخلي',
  ),
  _tile(
    slug: 'contracting-appliance-repair',
    imageSlug: _contracting,
    nameEn: 'Appliance Repair',
    nameAr: 'تصليح الأجهزة',
  ),
  _tile(
    slug: 'contracting-electrical',
    imageSlug: 'contracting-electrical',
    nameEn: 'Electrical Services',
    nameAr: 'خدمات الكهرباء',
  ),
  _tile(
    slug: 'contracting-tiles',
    imageSlug: 'contracting-finishing',
    nameEn: 'Tiles',
    nameAr: 'بلاط',
  ),
  _tile(
    slug: 'contracting-flooring',
    imageSlug: 'contracting-finishing',
    nameEn: 'Flooring',
    nameAr: 'أرضيات',
  ),
  _tile(
    slug: 'contracting-insulation',
    imageSlug: _contracting,
    nameEn: 'Insulation',
    nameAr: 'عزل',
  ),
  _tile(
    slug: 'contracting-welding',
    imageSlug: 'contracting-construction',
    nameEn: 'Welding',
    nameAr: 'لحام',
  ),
  _tile(
    slug: 'contracting-carpentry',
    imageSlug: 'contracting-construction',
    nameEn: 'Carpentry',
    nameAr: 'نجارة',
  ),
  _tile(
    slug: 'contracting-aluminum',
    imageSlug: 'contracting-construction',
    nameEn: 'Aluminum Works',
    nameAr: 'الألمنيوم',
  ),
  _tile(
    slug: 'contracting-glass',
    imageSlug: 'contracting-construction',
    nameEn: 'Glass Works',
    nameAr: 'أعمال الزجاج',
  ),
  _tile(
    slug: 'contracting-construction',
    imageSlug: 'contracting-construction',
    nameEn: 'Construction',
    nameAr: 'إنشاءات',
  ),
  _tile(
    slug: 'contracting-doors',
    imageSlug: 'contracting-construction',
    nameEn: 'Doors',
    nameAr: 'أبواب',
  ),
  _tile(
    slug: 'contracting-elevators',
    imageSlug: _contracting,
    nameEn: 'Elevators',
    nameAr: 'مصاعد',
  ),
  _tile(
    slug: 'contracting-ventilation',
    imageSlug: _contracting,
    nameEn: 'Ventilation',
    nameAr: 'تهوية',
  ),
  _tile(
    slug: 'contracting-water-tanks',
    imageSlug: 'contracting-plumbing',
    nameEn: 'Water Tanks',
    nameAr: 'خزانات مياه',
  ),
  _tile(
    slug: 'contracting-agriculture',
    imageSlug: 'contracting-materials',
    nameEn: 'Agricultural Products',
    nameAr: 'منتجات زراعية',
  ),
  _tile(
    slug: 'contracting-materials',
    imageSlug: 'contracting-materials',
    nameEn: 'Building Materials',
    nameAr: 'مواد بناء',
  ),
];

final List<CategoryHubTile> servicesHubTiles = [
  _tile(
    slug: 'services-satellite',
    imageSlug: _services,
    nameEn: 'Satellite Installation',
    nameAr: 'تركيب ستلايت',
  ),
  _tile(
    slug: 'services-moving',
    imageSlug: _moving,
    nameEn: 'Moving Services',
    nameAr: 'خدمات النقل',
  ),
  _tile(
    slug: 'services-cleaning',
    imageSlug: _cleaning,
    nameEn: 'Cleaning',
    nameAr: 'تنظيف',
  ),
  _tile(
    slug: 'services-government-paperwork',
    imageSlug: _services,
    nameEn: 'Government Paperwork',
    nameAr: 'معاملات حكومية',
  ),
  _tile(
    slug: 'services-domestic-labor',
    imageSlug: _services,
    nameEn: 'Domestic Labor Services',
    nameAr: 'خدمات العمالة المنزلية',
  ),
  _tile(
    slug: 'services-weddings',
    imageSlug: 'services-events',
    nameEn: 'Wedding Services',
    nameAr: 'خدمات الأفراح',
  ),
  _tile(
    slug: 'services-tailoring',
    imageSlug: _services,
    nameEn: 'Tailoring',
    nameAr: 'خياطة',
  ),
  _tile(
    slug: 'services-medical',
    imageSlug: _services,
    nameEn: 'Medical Services',
    nameAr: 'خدمات طبية',
  ),
  _tile(
    slug: 'services-travel',
    imageSlug: _services,
    nameEn: 'Travel Services',
    nameAr: 'خدمات السفر',
  ),
  _tile(
    slug: 'services-salons',
    imageSlug: _services,
    nameEn: 'Salons',
    nameAr: 'صالونات',
  ),
  _tile(
    slug: 'services-laundry',
    imageSlug: _cleaning,
    nameEn: 'Laundry',
    nameAr: 'مغاسل',
  ),
  _tile(
    slug: 'services-food',
    imageSlug: _services,
    nameEn: 'Food Services',
    nameAr: 'خدمات الطعام',
  ),
  _tile(
    slug: 'services-business-licensing',
    imageSlug: _services,
    nameEn: 'Business Licensing',
    nameAr: 'تراخيص تجارية',
  ),
  _tile(
    slug: 'services-advertising',
    imageSlug: _services,
    nameEn: 'Advertising Services',
    nameAr: 'خدمات إعلانية',
  ),
  _tile(
    slug: 'services-delivery',
    imageSlug: _moving,
    nameEn: 'Delivery Services',
    nameAr: 'خدمات التوصيل',
  ),
  _tile(
    slug: 'services-other',
    imageSlug: 'services-other',
    nameEn: 'Other Services',
    nameAr: 'خدمات أخرى',
  ),
];

final List<CategoryHubTile> campingHubTiles = [
  _tile(
    slug: 'camping-bouncy-castles',
    imageSlug: _camping,
    nameEn: 'Bouncy Castles',
    nameAr: 'زحاليق هوائية',
  ),
  _tile(
    slug: 'camping-supplies',
    imageSlug: 'camping-gear',
    nameEn: 'Camping Supplies',
    nameAr: 'مستلزمات التخييم',
  ),
  _tile(
    slug: 'camping-tents',
    imageSlug: _tent,
    nameEn: 'Tents',
    nameAr: 'خيام',
  ),
  _tile(
    slug: 'camping-fishing',
    imageSlug: 'camping-gear',
    nameEn: 'Fishing Equipment',
    nameAr: 'معدات الصيد',
  ),
  _tile(
    slug: 'camping-generators',
    imageSlug: 'camping-gear',
    nameEn: 'Generators',
    nameAr: 'مولدات',
  ),
  _tile(
    slug: 'camping-trips',
    imageSlug: _camping,
    nameEn: 'Outdoor Trips',
    nameAr: 'رحلات برية',
  ),
  _tile(
    slug: 'camping-cabins',
    imageSlug: 'camping-outdoor',
    nameEn: 'Cabins',
    nameAr: 'كرفانات وبيوت',
  ),
  _tile(
    slug: 'camping-solar',
    imageSlug: 'camping-gear',
    nameEn: 'Solar Equipment',
    nameAr: 'معدات الطاقة الشمسية',
  ),
  _tile(
    slug: 'camping-rentals',
    imageSlug: _tent,
    nameEn: 'Camp Rentals',
    nameAr: 'تأجير مخيمات',
  ),
  _tile(
    slug: 'camping-charcoal',
    imageSlug: 'camping-grills',
    nameEn: 'Charcoal',
    nameAr: 'فحم',
  ),
  _tile(
    slug: 'camping-firewood',
    imageSlug: 'camping-grills',
    nameEn: 'Firewood',
    nameAr: 'حطب',
  ),
  _tile(
    slug: 'camping-satellite',
    imageSlug: 'camping-gear',
    nameEn: 'Desert Satellite Equipment',
    nameAr: 'معدات ستلايت البر',
  ),
  _tile(
    slug: 'camping-other',
    imageSlug: 'camping-gear',
    nameEn: 'Other Camping Equipment',
    nameAr: 'معدات تخييم أخرى',
  ),
];

final List<CategoryHubTile> sportsHubTiles = [
  _tile(
    slug: 'sports-gyms',
    imageSlug: 'sports-fitness',
    nameEn: 'Gyms',
    nameAr: 'أندية رياضية',
  ),
  _tile(
    slug: 'sports-resorts',
    imageSlug: 'sports-water',
    nameEn: 'Wellness Resorts',
    nameAr: 'منتجعات استجمام',
  ),
  _tile(
    slug: 'sports-fields',
    imageSlug: 'sports-teams',
    nameEn: 'Sports Fields',
    nameAr: 'ملاعب',
  ),
  _tile(
    slug: 'sports-football',
    imageSlug: 'sports-teams',
    nameEn: 'Football',
    nameAr: 'كرة قدم',
  ),
  _tile(
    slug: 'sports-padel',
    imageSlug: 'sports-teams',
    nameEn: 'Padel',
    nameAr: 'بادل',
  ),
  _tile(
    slug: 'sports-bicycles',
    imageSlug: _bicycle,
    nameEn: 'Bicycles',
    nameAr: 'دراجات',
  ),
  _tile(
    slug: 'sports-hunting',
    imageSlug: _sports,
    nameEn: 'Hunting',
    nameAr: 'صيد',
  ),
  _tile(
    slug: 'sports-fishing',
    imageSlug: 'sports-water',
    nameEn: 'Fishing',
    nameAr: 'صيد أسماك',
  ),
  _tile(
    slug: 'sports-sportswear',
    imageSlug: _sports,
    nameEn: 'Sportswear',
    nameAr: 'ملابس رياضية',
  ),
  _tile(
    slug: 'sports-equipment',
    imageSlug: 'sports-fitness',
    nameEn: 'Sports Equipment',
    nameAr: 'معدات رياضية',
  ),
  _tile(
    slug: 'sports-physiotherapy',
    imageSlug: 'sports-physiotherapy',
    nameEn: 'Physiotherapy',
    nameAr: 'العلاج الطبيعي',
  ),
  _tile(
    slug: 'sports-other',
    imageSlug: _sports,
    nameEn: 'Other Sports',
    nameAr: 'رياضات أخرى',
  ),
];

List<CategoryHubSection>? categoryHubSections(AdCategory category) {
  return switch (category) {
    AdCategory.electronics => electronicsHubSections,
    _ => null,
  };
}

/// Fashion opens these three groups. Product tiles stay inside each group.
const fashionLandingTiles = <CategoryHubTile>[
  CategoryHubTile(
    slug: 'fashion-men',
    imageSlug: 'fashion-men',
    nameEn: 'Men',
    nameAr: 'الرجال',
  ),
  CategoryHubTile(
    slug: 'fashion-women',
    imageSlug: 'fashion-women',
    nameEn: 'Women',
    nameAr: 'النساء',
  ),
  CategoryHubTile(
    slug: 'fashion-children',
    imageSlug: 'fashion-children',
    nameEn: 'Kids',
    nameAr: 'الأطفال',
  ),
];

/// A navigation group that is not itself a homepage category.
List<CategoryHubTile>? categoryGroupTiles(String slug) {
  return switch (slug) {
    'fashion-men' => mensFashionHubTiles,
    'fashion-women' => womensFashionHubTiles,
    'fashion-children' => childrenFamilyHubTiles,
    'games' => gamesHubTiles,
    _ => null,
  };
}

String? categoryGroupParent(String slug) {
  return switch (slug) {
    'fashion-men' || 'fashion-women' || 'fashion-children' =>
      AdCategory.fashionFamily.slug,
    'games' => AdCategory.electronics.slug,
    _ => null,
  };
}

CategoryHubTile? categoryGroupHeading(String slug) {
  for (final tile in fashionLandingTiles) {
    if (tile.slug == slug) return tile;
  }
  if (slug == 'games') {
    return const CategoryHubTile(
      slug: 'games',
      imageSlug: 'electronics-playstation',
      nameEn: 'Games',
      nameAr: 'الألعاب',
    );
  }
  if (slug == realEstateSaleSlug) {
    return const CategoryHubTile(
      slug: realEstateSaleSlug,
      imageSlug: 'real-estate',
      nameEn: 'For Sale',
      nameAr: 'للبيع',
    );
  }
  if (slug == realEstateRentSlug) {
    return const CategoryHubTile(
      slug: realEstateRentSlug,
      imageSlug: 'real-estate',
      nameEn: 'For Rent',
      nameAr: 'للإيجار',
    );
  }
  if (slug == realEstateExchangeSlug) {
    return const CategoryHubTile(
      slug: realEstateExchangeSlug,
      imageSlug: 'real-estate',
      nameEn: 'For Exchange',
      nameAr: 'للبدل',
    );
  }
  return null;
}

List<CategoryHubSection> get fashionHubSections => [
  CategoryHubSection(
    id: 'fashion-men',
    nameEn: 'Men',
    nameAr: 'الرجال',
    tiles: mensFashionHubTiles,
  ),
  CategoryHubSection(
    id: 'fashion-women',
    nameEn: 'Women',
    nameAr: 'النساء',
    tiles: womensFashionHubTiles,
  ),
  CategoryHubSection(
    id: 'fashion-children',
    nameEn: 'Kids',
    nameAr: 'الأطفال',
    tiles: childrenFamilyHubTiles,
  ),
  CategoryHubSection(
    id: 'fashion-unclassified',
    nameEn: 'Not classified yet',
    nameAr: 'غير مصنفة بعد',
    tiles: fashionUnclassifiedTiles,
  ),
];

final fashionUnclassifiedTiles = <CategoryHubTile>[
  _tile(
    slug: 'fashion-clothing',
    imageSlug: 'fashion-clothing',
    nameEn: 'Clothing',
    nameAr: 'ملابس',
  ),
  _tile(
    slug: 'fashion-shoes',
    imageSlug: 'fashion-shoes',
    nameEn: 'Shoes',
    nameAr: 'أحذية',
  ),
  _tile(
    slug: 'fashion-bags',
    imageSlug: 'fashion-bags',
    nameEn: 'Bags',
    nameAr: 'حقائب',
  ),
  _tile(
    slug: 'fashion-kids',
    imageSlug: 'fashion-kids',
    nameEn: 'Kids',
    nameAr: 'أطفال',
  ),
  _tile(
    slug: 'fashion-accessories',
    imageSlug: 'fashion-accessories',
    nameEn: 'Accessories',
    nameAr: 'إكسسوارات',
  ),
  _tile(
    slug: 'fashion-family-supplies',
    imageSlug: 'fashion-family-supplies',
    nameEn: 'Family Supplies',
    nameAr: 'مستلزمات الأسرة',
  ),
  _tile(
    slug: 'fashion-family-other',
    imageSlug: 'fashion-family-other',
    nameEn: 'Other Family Products',
    nameAr: 'منتجات أسرية أخرى',
  ),
];

final agricultureHubTiles = <CategoryHubTile>[
  _tile(
    slug: 'agriculture-nurseries',
    imageSlug: 'agriculture-nurseries',
    nameEn: 'Nurseries & Plants',
    nameAr: 'مشاتل ونباتات',
  ),
  _tile(
    slug: 'agriculture-trees',
    imageSlug: 'agriculture-trees',
    nameEn: 'Trees & Seedlings',
    nameAr: 'أشجار وشتلات',
  ),
  _tile(
    slug: 'agriculture-flowers',
    imageSlug: 'agriculture-flowers',
    nameEn: 'Flowers',
    nameAr: 'زهور وورود',
  ),
  _tile(
    slug: 'agriculture-seeds',
    imageSlug: 'agriculture-seeds',
    nameEn: 'Seeds, Soil & Fertilizers',
    nameAr: 'بذور وتربة وأسمدة',
  ),
  _tile(
    slug: 'contracting-garden-design',
    imageSlug: 'contracting-garden-design',
    nameEn: 'Garden Design',
    nameAr: 'تصميم الحدائق',
  ),
  _tile(
    slug: 'agriculture-maintenance',
    imageSlug: 'agriculture-maintenance',
    nameEn: 'Garden Maintenance',
    nameAr: 'صيانة الحدائق',
  ),
  _tile(
    slug: 'agriculture-irrigation',
    imageSlug: 'agriculture-irrigation',
    nameEn: 'Irrigation Systems',
    nameAr: 'أنظمة الري',
  ),
  _tile(
    slug: 'agriculture-grass',
    imageSlug: 'agriculture-grass',
    nameEn: 'Natural & Artificial Grass',
    nameAr: 'عشب طبيعي وصناعي',
  ),
  _tile(
    slug: 'agriculture-equipment',
    imageSlug: 'agriculture-equipment',
    nameEn: 'Agricultural & Gardening Equipment',
    nameAr: 'معدات وأدوات زراعية',
  ),
  _tile(
    slug: 'agriculture-decor',
    imageSlug: 'agriculture-decor',
    nameEn: 'Garden Decorations & Supplies',
    nameAr: 'ديكورات ومستلزمات الحدائق',
  ),
  _tile(
    slug: 'agriculture-services',
    imageSlug: 'agriculture-services',
    nameEn: 'Agricultural Services',
    nameAr: 'خدمات زراعية',
  ),
];

final gamesHubTiles = <CategoryHubTile>[
  CategoryHubTile(
    slug: 'electronics-playstation',
    imageSlug: 'electronics-playstation',
    nameEn: 'PS',
    nameAr: 'بلايستيشن',
  ),
  CategoryHubTile(
    slug: 'electronics-nintendo-switch',
    imageSlug: 'electronics-nintendo-switch',
    nameEn: 'Switch',
    nameAr: 'سويتش',
  ),
  CategoryHubTile(
    slug: 'electronics-xbox',
    imageSlug: 'electronics-xbox',
    nameEn: 'Xbox',
    nameAr: 'إكس بوكس',
  ),
  CategoryHubTile(
    slug: 'electronics-video-games',
    imageSlug: 'electronics-video-games',
    nameEn: 'Game Discs',
    nameAr: 'أشرطة العاب',
  ),
  CategoryHubTile(
    slug: 'electronics-gaming-accounts',
    imageSlug: 'electronics-gaming-accounts',
    nameEn: 'Gaming Accounts',
    nameAr: 'حسابات ألعاب',
  ),
  CategoryHubTile(
    slug: 'electronics-gaming-cards',
    imageSlug: 'electronics-gaming-cards',
    nameEn: 'Gaming Gift Cards',
    nameAr: 'بطاقات ألعاب',
  ),
  CategoryHubTile(
    slug: 'electronics-gaming',
    imageSlug: _gaming,
    nameEn: 'Other',
    nameAr: 'أخرى',
  ),
];

List<CategoryHubTile>? curatedHubTiles(AdCategory category) {
  return switch (category) {
    AdCategory.electronics => [
      for (final section in electronicsHubSections) ...section.tiles,
    ],
    AdCategory.contracting => contractingHubTiles,
    AdCategory.services => servicesHubTiles,
    AdCategory.camping => campingHubTiles,
    AdCategory.sports => sportsHubTiles,
    AdCategory.animals => animalsHubTiles,
    AdCategory.fashionFamily => [
      ...mensFashionHubTiles,
      ...womensFashionHubTiles,
      ...childrenFamilyHubTiles,
    ],
    AdCategory.agriculture => agricultureHubTiles,
    AdCategory.gifts => giftsHubTiles,
    AdCategory.furniture => furnitureHubTiles,
    AdCategory.education => educationHubTiles,
    AdCategory.miscellaneous => miscellaneousHubTiles,
    AdCategory.jobs => jobsHubTiles,
    _ => null,
  };
}

/// New groups reuse an existing photograph instead of shipping a new file.
final Set<String> categorySlugsWithoutOwnPhoto = {
  for (final category in AdCategory.values)
    for (final tile in curatedHubTiles(category) ?? const <CategoryHubTile>[])
      if (tile.imageSlug != tile.slug) tile.slug,
};
