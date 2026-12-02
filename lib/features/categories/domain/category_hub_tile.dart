/// One image card on a category hub.
class CategoryHubTile {
  const CategoryHubTile({
    required this.slug,
    required this.imageSlug,
    required this.nameEn,
    required this.nameAr,
    this.featured = false,
    this.newBadge = false,
  });

  final String slug;
  final String imageSlug;
  final String nameEn;
  final String nameAr;
  final bool featured;
  final bool newBadge;

  String labelFor(String languageCode) =>
      languageCode == 'ar' ? nameAr : nameEn;
}
