import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/category_icon_rule.dart';

/// Public category image URLs. An old database without `image_path` throws,
/// and the catalog then keeps the bundled assets.
Future<Map<String, String>> loadCategoryImages(SupabaseClient client) async {
  final rows = await client
      .from('categories')
      .select('slug, image_path')
      .not('image_path', 'is', null);
  final urls = <String, String>{};
  for (final row in rows) {
    final slug = row['slug'] as String?;
    final path = row['image_path'] as String?;
    if (slug == null || path == null || path.isEmpty) continue;
    urls[slug] = client.storage.from('category-images').getPublicUrl(path);
  }
  return urls;
}

/// Every active and inactive category name. The icon rule reads this map
/// after each refresh, including categories created in the admin panel.
Future<Map<String, CategoryIconNames>> loadCategoryNames(
  SupabaseClient client,
) async {
  final rows = await client.from('categories').select('slug, name_en, name_ar');
  final names = <String, CategoryIconNames>{};
  for (final row in rows) {
    final slug = row['slug'] as String?;
    if (slug == null || slug.isEmpty) continue;
    names[slug] = CategoryIconNames(
      nameEn: row['name_en'] as String? ?? '',
      nameAr: row['name_ar'] as String? ?? '',
    );
  }
  return names;
}
