import 'ad_category.dart';
import 'ad_subcategory.dart';
import 'category_groups.dart';
import 'category_hub_tile.dart';

export 'category_hub_tile.dart';

/// Display order and the existing photograph each vehicle group reuses.
const List<CategoryHubTile> vehicleHubTiles = [
  CategoryHubTile(
    slug: 'vehicles-new-cars',
    imageSlug: 'vehicles-cars',
    nameEn: 'New Cars',
    nameAr: 'سيارات جديدة',
    featured: true,
    newBadge: true,
  ),
  CategoryHubTile(
    slug: 'vehicles-used-cars',
    imageSlug: 'vehicles-cars',
    nameEn: 'Used Cars',
    nameAr: 'سيارات مستعملة',
    featured: true,
  ),
  CategoryHubTile(
    slug: 'vehicles-rentals',
    imageSlug: 'vehicles-rentals',
    nameEn: 'Car Rentals',
    nameAr: 'تأجير السيارات',
  ),
  CategoryHubTile(
    slug: 'vehicles-classic-cars',
    imageSlug: 'vehicles-cars',
    nameEn: 'Classic Cars',
    nameAr: 'سيارات كلاسيكية',
  ),
  CategoryHubTile(
    slug: 'vehicles-scrap-cars',
    imageSlug: 'vehicles-cars',
    nameEn: 'Scrap Cars',
    nameAr: 'سيارات سكراب',
  ),
  CategoryHubTile(
    slug: 'vehicles-wanted-cars',
    imageSlug: 'vehicles-cars',
    nameEn: 'Wanted Cars',
    nameAr: 'سيارات مطلوبة',
  ),
  CategoryHubTile(
    slug: 'vehicles-cars',
    imageSlug: 'vehicles-cars',
    nameEn: 'Cars',
    nameAr: 'سيارات',
  ),
  CategoryHubTile(
    slug: 'vehicles-motorcycles',
    imageSlug: 'vehicles-motorcycles',
    nameEn: 'Motorcycles',
    nameAr: 'دراجات',
  ),
  CategoryHubTile(
    slug: 'vehicles-boats',
    imageSlug: 'vehicles-boats',
    nameEn: 'Boats',
    nameAr: 'قوارب',
  ),
  CategoryHubTile(
    slug: 'vehicles-jet-skis',
    imageSlug: 'vehicles-boats',
    nameEn: 'Jet Skis',
    nameAr: 'جت سكي',
  ),
  CategoryHubTile(
    slug: 'vehicles-trucks',
    imageSlug: 'vehicles-trucks',
    nameEn: 'Trucks',
    nameAr: 'شاحنات',
  ),
  CategoryHubTile(
    slug: 'vehicles-heavy-equipment',
    imageSlug: 'vehicles-trucks',
    nameEn: 'Heavy Equipment',
    nameAr: 'معدات ثقيلة',
  ),
  CategoryHubTile(
    slug: 'vehicles-food-trucks',
    imageSlug: 'vehicles-trucks',
    nameEn: 'Food Trucks',
    nameAr: 'عربات الطعام',
  ),
  CategoryHubTile(
    slug: 'vehicles-parts',
    imageSlug: 'vehicles-parts',
    nameEn: 'Spare Parts',
    nameAr: 'قطع غيار',
  ),
  CategoryHubTile(
    slug: 'vehicles-accessories',
    imageSlug: 'vehicles-parts',
    nameEn: 'Accessories',
    nameAr: 'إكسسوارات',
  ),
  CategoryHubTile(
    slug: 'vehicles-equipment',
    imageSlug: 'vehicles-parts',
    nameEn: 'Vehicle Equipment',
    nameAr: 'معدات المركبات',
  ),
  CategoryHubTile(
    slug: 'vehicles-engine-services',
    imageSlug: 'services-maintenance',
    nameEn: 'Engine Services',
    nameAr: 'خدمات المحركات',
  ),
  CategoryHubTile(
    slug: 'vehicles-mechanical-repairs',
    imageSlug: 'services-maintenance',
    nameEn: 'Mechanical Repairs',
    nameAr: 'إصلاح ميكانيكي',
  ),
  CategoryHubTile(
    slug: 'vehicles-electrical-repairs',
    imageSlug: 'services-maintenance',
    nameEn: 'Electrical Repairs',
    nameAr: 'إصلاح كهربائي',
  ),
  CategoryHubTile(
    slug: 'vehicles-remote-programming',
    imageSlug: 'electronics',
    nameEn: 'Remote Programming',
    nameAr: 'برمجة ريموت',
  ),
  CategoryHubTile(
    slug: 'vehicles-detailing',
    imageSlug: 'services-cleaning',
    nameEn: 'Washing and Detailing',
    nameAr: 'غسيل وتلميع',
  ),
  CategoryHubTile(
    slug: 'vehicles-tinting',
    imageSlug: 'vehicles-tinting',
    nameEn: 'Tinting & Protection',
    nameAr: 'تظليل وحماية',
  ),
  CategoryHubTile(
    slug: 'vehicles-towing',
    imageSlug: 'vehicles-trucks',
    nameEn: 'Towing',
    nameAr: 'سطحة',
  ),
  CategoryHubTile(
    slug: 'vehicles-insurance',
    imageSlug: 'services',
    nameEn: 'Vehicle Insurance',
    nameAr: 'تأمين مركبات',
  ),
  CategoryHubTile(
    slug: 'vehicles-shipping',
    imageSlug: 'vehicles-shipping',
    nameEn: 'International Vehicle Shipping',
    nameAr: 'شحن دولي للمركبات',
  ),
  CategoryHubTile(
    slug: 'vehicles-import-export',
    imageSlug: 'vehicles-import-export',
    nameEn: 'Car Import & Export',
    nameAr: 'استيراد وتصدير',
  ),
  CategoryHubTile(
    slug: 'vehicles-driving-schools',
    imageSlug: 'vehicles-cars',
    nameEn: 'Driving Schools',
    nameAr: 'مدارس تعليم القيادة',
  ),
  CategoryHubTile(
    slug: 'vehicles-boat-services',
    imageSlug: 'vehicles-boats',
    nameEn: 'Boat Services',
    nameAr: 'خدمات القوارب',
  ),
  CategoryHubTile(
    slug: 'vehicles-services-other',
    imageSlug: 'services',
    nameEn: 'Other Vehicle Services',
    nameAr: 'خدمات مركبات أخرى',
  ),
];

/// New vehicle groups that do not have their own photograph yet.
const List<String> vehicleGroupsWithoutOwnPhoto = [
  'vehicles-new-cars',
  'vehicles-used-cars',
  'vehicles-classic-cars',
  'vehicles-scrap-cars',
  'vehicles-wanted-cars',
  'vehicles-jet-skis',
  'vehicles-heavy-equipment',
  'vehicles-food-trucks',
  'vehicles-accessories',
  'vehicles-equipment',
  'vehicles-engine-services',
  'vehicles-mechanical-repairs',
  'vehicles-electrical-repairs',
  'vehicles-remote-programming',
  'vehicles-detailing',
  'vehicles-towing',
  'vehicles-insurance',
  'vehicles-driving-schools',
  'vehicles-boat-services',
  'vehicles-services-other',
];

String? acceptedChildSlug(String parentSlug, String? slug) {
  final parent = AdCategory.fromSlug(parentSlug);
  if (parent == null || slug == null) return null;
  if (parent == AdCategory.realEstate &&
      retiredRealEstateSlugs.contains(slug)) {
    return slug;
  }
  for (final item in AdSubcategory.forParent(parent)) {
    if (item.slug == slug) return slug;
  }
  return null;
}

/// Direct children of [parentSlug] in catalog order.
///
/// A component row belongs to the components group. Every other subcategory
/// belongs to its top-level category. A category with no children is empty;
/// missing model rows are not invented.
List<String> directChildSlugs(String parentSlug) {
  if (parentSlug == computerAccessoriesSlug) return accessoryChildOrder;
  return [
    for (final item in AdSubcategory.values)
      if (!AdSubcategory.hiddenFromSelection.contains(item.slug) &&
          (nestedCategoryParent(item.slug) ?? item.parent.slug) == parentSlug)
        item.slug,
  ];
}

/// [slug] plus every catalog descendant. A leaf returns only itself.
List<String> categoryScopeSlugs(String slug) {
  if (slug == computerAccessoriesSlug) {
    return [slug, ...accessoryChildOrder, ...preservedAccessorySlugs];
  }
  final retired = slug == AdCategory.realEstate.slug
      ? retiredRealEstateSlugs
      : const <String>[];
  return [
    slug,
    ...retired,
    for (final child in directChildSlugs(slug)) ...categoryScopeSlugs(child),
  ];
}

/// A category page that should show child cards instead of an advertisement grid.
bool categoryHasChildCards(String slug) {
  if (categoryGroupTiles(slug) != null) return true;
  return directChildSlugs(slug).isNotEmpty;
}

/// Chip values for the category that is open now.
///
/// The first value is All inside that category. It is null on a top-level
/// feed and the category slug when All must stay inside a nested group.
/// An empty list means the bar is hidden because this category has no children.
List<String?> feedSubcategorySlugs(AdCategory category, String? selected) {
  final scope = selected == null || selected == category.slug
      ? category.slug
      : selected;
  final children = directChildSlugs(scope);
  if (children.isEmpty) return const [];
  final all = scope == category.slug ? null : scope;
  return [all, ...children];
}

List<CategoryHubTile> categoryHubTiles(AdCategory category) {
  final curated = curatedHubTiles(category);
  if (curated != null) return curated;
  if (category == AdCategory.vehicles) {
    final known = {
      for (final item in AdSubcategory.forParent(category)) item.slug,
    };
    return [
      for (final tile in vehicleHubTiles)
        if (known.contains(tile.slug) && tile.slug != 'vehicles-cars') tile,
    ];
  }
  return [
    for (final slug in directChildSlugs(category.slug))
      if (AdSubcategory.values.where((item) => item.slug == slug).firstOrNull
          case final item?)
        CategoryHubTile(
          slug: item.slug,
          imageSlug: item.slug,
          nameEn: item.nameEn,
          nameAr: item.nameAr,
        ),
  ];
}
