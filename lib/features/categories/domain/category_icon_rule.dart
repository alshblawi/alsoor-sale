import 'ad_category.dart';
import 'ad_subcategory.dart';
import 'category_groups.dart';
import 'category_hub.dart';

/// One icon for every subcategory named Other / أخرى.
const categoryOtherIconAsset = 'assets/categories/other-grid.png';

/// English and Arabic names that select [categoryOtherIconAsset].
const otherCategoryNameEn = 'Other';
const otherCategoryNameAr = 'أخرى';

/// Names used to decide which icon a category shows.
class CategoryIconNames {
  const CategoryIconNames({required this.nameEn, required this.nameAr});

  final String nameEn;
  final String nameAr;
}

/// Names loaded from Supabase. A refresh replaces the whole map, so a
/// category created in the admin panel picks up the shared icon without a
/// new app release.
Map<String, CategoryIconNames> remoteCategoryIconNames = const {};

void replaceRemoteCategoryIconNames(Map<String, CategoryIconNames> names) {
  remoteCategoryIconNames = Map.unmodifiable(names);
}

/// True when [name] is exactly Other or أخرى. Longer names such as
/// "Other Mobile Phones" stay on their own icons.
bool isOtherCategoryName(String? name) {
  final value = name?.trim();
  if (value == null || value.isEmpty) return false;
  return value == otherCategoryNameAr || value.toLowerCase() == 'other';
}

/// The shared four-square icon wins over a slug's own file and over a
/// remote image. Explicit names, then refreshed Supabase names, then the
/// bundled catalog.
bool categoryUsesSharedOtherIcon({
  required String slug,
  String? nameEn,
  String? nameAr,
  String? label,
}) {
  // Real Estate keeps a separate Other icon for each transaction.
  if (slug == 'real-estate-sale-other' ||
      slug == 'real-estate-rent-other' ||
      slug == 'real-estate-exchange-other') {
    return false;
  }
  if (isOtherCategoryName(nameEn) ||
      isOtherCategoryName(nameAr) ||
      isOtherCategoryName(label)) {
    return true;
  }
  final remote = remoteCategoryIconNames[slug];
  if (remote != null) {
    return isOtherCategoryName(remote.nameEn) ||
        isOtherCategoryName(remote.nameAr);
  }
  final local = _localCategoryIconNames[slug];
  if (local == null) return false;
  return isOtherCategoryName(local.nameEn) || isOtherCategoryName(local.nameAr);
}

final Map<String, CategoryIconNames> _localCategoryIconNames =
    _collectLocalCategoryIconNames();

Map<String, CategoryIconNames> _collectLocalCategoryIconNames() {
  final names = <String, CategoryIconNames>{};
  void add(String slug, String nameEn, String nameAr) {
    names[slug] = CategoryIconNames(nameEn: nameEn, nameAr: nameAr);
  }

  for (final subcategory in AdSubcategory.values) {
    add(subcategory.slug, subcategory.nameEn, subcategory.nameAr);
  }
  for (final category in AdCategory.values) {
    for (final tile in categoryHubTiles(category)) {
      add(tile.slug, tile.nameEn, tile.nameAr);
    }
    for (final section in categoryHubSections(category) ?? const []) {
      for (final tile in section.tiles) {
        add(tile.slug, tile.nameEn, tile.nameAr);
      }
    }
  }
  for (final tile in computerComponentTiles) {
    add(tile.slug, tile.nameEn, tile.nameAr);
  }
  return Map.unmodifiable(names);
}
