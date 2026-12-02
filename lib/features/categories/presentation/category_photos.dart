import 'package:flutter/material.dart';

import '../domain/ad_category.dart';
import '../domain/ad_subcategory.dart';
import '../domain/category_groups.dart';
import '../domain/category_hub.dart';
import '../domain/category_icon_rule.dart';
import 'dedicated_category_photos.dart';
import 'generated_category_photos.dart';

export '../domain/category_icon_rule.dart';

/// Neutral thumbnail used when a category has no mapped photograph.
const categoryFallbackAsset = 'assets/categories/fallback.jpg';

/// Category artwork sits directly on the page. The container stays
/// transparent in both themes so a gray plate does not show behind it.
const categoryPhotoPlateDark = Color(0x00000000);
const categoryPhotoPlateLight = Color(0x00000000);

Color categoryPhotoPlate(Brightness brightness, {bool generated = true}) {
  return brightness == Brightness.dark
      ? categoryPhotoPlateDark
      : categoryPhotoPlateLight;
}

/// Thumbnails keyed by the stable category or subcategory slug.
///
/// A subcategory named Other / أخرى always uses [categoryOtherIconAsset],
/// ahead of its own file. Arabic and English share that icon.
String? categoryPhotoAsset(
  String slug, {
  String? nameEn,
  String? nameAr,
  String? label,
}) {
  if (categoryUsesSharedOtherIcon(
    slug: slug,
    nameEn: nameEn,
    nameAr: nameAr,
    label: label,
  )) {
    return categoryOtherIconAsset;
  }
  if (_extraCategoryAssets.containsKey(slug)) {
    return _extraCategoryAssets[slug];
  }
  if (generatedCategoryPhotoSlugs.contains(slug)) {
    return 'assets/categories/$slug.png';
  }
  if (dedicatedCategoryPhotoSlugs.contains(slug) ||
      _photoSlugs.contains(slug)) {
    return 'assets/categories/$slug.jpg';
  }
  return null;
}

const _extraCategoryAssets = <String, String>{
  'vehicles-dealerships': 'assets/categories/vehicles-dealerships.png',
  'vehicles-agencies': 'assets/categories/vehicles-agencies.png',
  'fashion-men': 'assets/categories/fashion-men.png',
  'fashion-women': 'assets/categories/fashion-women.png',
  'fashion-children': 'assets/categories/fashion-children.png',
};

final Set<String> _photoSlugs = {
  for (final category in AdCategory.values) category.slug,
  for (final subcategory in AdSubcategory.values)
    if (!vehicleGroupsWithoutOwnPhoto.contains(subcategory.slug) &&
        !categorySlugsWithoutOwnPhoto.contains(subcategory.slug))
      subcategory.slug,
};
