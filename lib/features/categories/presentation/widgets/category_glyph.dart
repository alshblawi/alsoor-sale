import 'package:flutter/material.dart';

import '../../data/category_image_catalog.dart';
import '../../domain/ad_category.dart';
import '../category_photos.dart';
import 'category_icon_plate.dart';

/// Small photographic mark for a category, shared by both languages.
class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph({super.key, required this.category, this.size = 48});

  final AdCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CategoryPhoto(slug: category.slug, size: size, radius: size * 0.22);
  }
}

/// Rounded photograph for a category or subcategory slug.
class CategoryPhoto extends StatelessWidget {
  const CategoryPhoto({
    super.key,
    required this.slug,
    this.size = 48,
    this.radius = 12,
  });

  final String slug;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final catalog = CategoryImageCatalog.maybeOf(context);
    if (catalog == null) return _mark(context);
    return ListenableBuilder(
      listenable: catalog,
      builder: (context, _) => _mark(context),
    );
  }

  Widget _mark(BuildContext context) {
    final asset = categoryPhotoAsset(slug) ?? categoryFallbackAsset;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: CategoryIconPlate(
          asset: asset,
          brightness: Theme.of(context).brightness,
          size: size,
        ),
      ),
    );
  }
}
