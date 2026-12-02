import '../../categories/domain/ad_subcategory.dart';

const imageOnlyVehicleSlugs = {
  'vehicles-electrical-repairs',
  'vehicles-mechanical-repairs',
  'vehicles-tinting',
  'vehicles-paint-protection',
  'vehicles-remote-programming',
  'vehicles-towing',
  'vehicles-insurance',
  'vehicles-shipping',
  'vehicles-driving-schools',
  'vehicles-boat-services',
  'vehicles-services-other',
  'real-estate-offices',
};

/// Services, contracting, rental offices, and the listed vehicle services.
///
/// A parent and every nested child use the photo-only publisher. Other
/// categories keep the full listing form.
bool adIsImageOnly({
  required String categorySlug,
  String? subcategorySlug,
}) {
  final leaf = subcategorySlug?.trim() ?? '';
  return isImageOnlyListingSlug(leaf.isEmpty ? categorySlug : leaf);
}

bool isImageOnlyListingSlug(String slug) {
  if (slug == 'services' || slug.startsWith('services-')) return true;
  if (slug == 'contracting' || slug.startsWith('contracting-')) return true;
  if (imageOnlyVehicleSlugs.contains(slug)) return true;
  for (final root in imageOnlyVehicleSlugs) {
    if (slug.startsWith('$root-')) return true;
  }
  return false;
}

/// Category name stored as the required title. The seller never types it.
String imageOnlyListingTitle(String slug, String languageCode) {
  return subcategoryListingTitle(slug, languageCode);
}

/// Title written when the seller leaves the title blank.
///
/// A typed title is kept. An empty title becomes the selected subcategory
/// name. A catalog name shorter than the database minimum is joined with its
/// real parent category name. No sample or placeholder copy is added.
String storedListingTitle({
  required String typed,
  required String slug,
  required String languageCode,
}) {
  final entered = typed.trim();
  if (entered.isNotEmpty) return entered;
  return subcategoryListingTitle(slug, languageCode);
}

/// Subcategory or parent category name that satisfies the title column.
String subcategoryListingTitle(String slug, String languageCode) {
  final language = languageCode == 'ar' ? 'ar' : 'en';
  String? preferred;
  String? alternate;
  var parentSlug = slug;
  for (final item in AdSubcategory.values) {
    if (item.slug != slug) continue;
    preferred = (language == 'ar' ? item.nameAr : item.nameEn).trim();
    alternate = (language == 'ar' ? item.nameEn : item.nameAr).trim();
    parentSlug = item.parent.slug;
    break;
  }
  preferred ??= _parentName(slug, language);
  final direct = _fitTitle(preferred);
  if (direct != null) return direct;
  if (slug == 'electronics-playstation') parentSlug = 'games';
  final combined = _fitTitle(
    '$preferred ${_parentName(parentSlug, language)}'.trim(),
  );
  if (combined != null) return combined;
  final other = _fitTitle(alternate);
  if (other != null) return other;
  final words = slug.replaceAll('-', ' ').trim();
  return _fitTitle(words) ?? words;
}

String? _fitTitle(String? value) {
  if (value == null) return null;
  final text = value.trim();
  final length = text.runes.length;
  if (length >= 3 && length <= 120) return text;
  if (length > 120) return String.fromCharCodes(text.runes.take(120));
  return null;
}

String _parentName(String slug, String language) {
  final names = language == 'ar' ? _parentAr : _parentEn;
  return names[slug] ?? '';
}

const _parentEn = {
  'vehicles': 'Vehicles',
  'real-estate': 'Real Estate',
  'electronics': 'Electronics',
  'contracting': 'Contracting',
  'services': 'Services',
  'camping': 'Camping',
  'sports': 'Sports',
  'animals': 'Animals',
  'fashion-family': 'Fashion',
  'fashion-toys': 'Children\'s Toys',
  'games': 'Games',
  'agriculture': 'Agriculture, Nurseries & Gardens',
  'gifts': 'Gifts',
  'furniture': 'Furniture',
  'jobs': 'Jobs',
  'education': 'Education',
  'digital-stores': 'Digital Stores',
  'miscellaneous': 'Miscellaneous',
};

const _parentAr = {
  'vehicles': 'المركبات',
  'real-estate': 'العقارات',
  'electronics': 'الإلكترونيات',
  'contracting': 'مقاولات',
  'services': 'خدمات',
  'camping': 'التخييم',
  'sports': 'الرياضة',
  'animals': 'الحيوانات',
  'fashion-family': 'الأزياء',
  'fashion-toys': 'ألعاب الأطفال',
  'games': 'الألعاب',
  'agriculture': 'الزراعة والمشاتل والحدائق',
  'gifts': 'الهدايا',
  'furniture': 'الأثاث',
  'jobs': 'الوظائف',
  'education': 'التعليم',
  'digital-stores': 'متاجر رقمية',
  'miscellaneous': 'متفرقات',
};
