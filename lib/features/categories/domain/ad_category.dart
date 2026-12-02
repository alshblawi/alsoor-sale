import '../../../core/localization/l10n.dart';

enum AdCategory {
  vehicles('vehicles', '🚗'),
  realEstate('real-estate', '🏠'),
  electronics('electronics', '💻'),
  contracting('contracting', '👷🏻‍♂️'),
  digitalStores('digital-stores', '🛍️'),
  camping('camping', '🏕️'),
  sports('sports', '🏀'),
  fashionFamily('fashion-family', '👕'),
  gifts('gifts', '🎁'),
  furniture('furniture', '🛋️'),
  jobs('jobs', '💼'),
  services('services', '🛎️'),
  animals('animals', '🐾'),
  agriculture('agriculture', '🌿'),
  education('education', '📚'),
  childrensToys('fashion-toys', '🧸'),
  miscellaneous('miscellaneous', '🏷️');

  const AdCategory(this.slug, this.emoji);

  /// Stable identifier used in routes and future API calls.
  final String slug;

  /// Native category mark. Shown as Unicode, not as a drawn icon.
  final String emoji;

  /// Classified ads. Digital stores are a storefront, not a listing category.
  static List<AdCategory> get classified => [
    for (final category in values)
      if (category != AdCategory.digitalStores) category,
  ];

  static AdCategory? fromSlug(String slug) {
    for (final category in values) {
      if (category.slug == slug) return category;
    }
    return null;
  }

  String label(AppLocalizations l10n) => switch (this) {
    AdCategory.vehicles => l10n.categoryVehicles,
    AdCategory.realEstate => l10n.categoryRealEstate,
    AdCategory.electronics => l10n.categoryElectronics,
    AdCategory.contracting => l10n.categoryContracting,
    AdCategory.digitalStores => l10n.categoryDigitalStores,
    AdCategory.camping => l10n.categoryCamping,
    AdCategory.sports => l10n.categorySports,
    AdCategory.fashionFamily => l10n.categoryFashionFamily,
    AdCategory.gifts => l10n.categoryGifts,
    AdCategory.furniture => l10n.categoryFurniture,
    AdCategory.jobs => l10n.categoryJobs,
    AdCategory.services => l10n.categoryServices,
    AdCategory.animals => l10n.categoryAnimals,
    AdCategory.agriculture => l10n.categoryAgriculture,
    AdCategory.education => l10n.categoryEducation,
    AdCategory.childrensToys => l10n.categoryChildrensToys,
    AdCategory.miscellaneous => l10n.categoryMiscellaneous,
  };
}
