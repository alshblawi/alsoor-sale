import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../routing/category_back.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../car_businesses/domain/car_business.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../domain/ad_category.dart';
import '../domain/ad_subcategory.dart';
import '../domain/category_groups.dart';
import '../domain/category_hub.dart';
import 'category_search_bar.dart';
import 'widgets/category_group_heading.dart';
import 'widgets/category_image_card.dart';
import 'widgets/manufacturer_origin_section.dart';

/// Image grid for one main category and every nested group under it.
class CategoryHubScreen extends StatelessWidget {
  const CategoryHubScreen({
    super.key,
    required this.category,
    this.picker = false,
  });

  final AdCategory category;
  final bool picker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final tiles = categoryHubTiles(category);
    final sections = categoryHubSections(category);
    final featured = [
      for (final tile in tiles)
        if (tile.featured) tile,
    ];
    final compact = tilesWithOtherLast([
      for (final tile in tiles)
        if (!tile.featured && tile.slug != 'vehicles-rentals') tile,
    ]);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(category.label(l10n)),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: context.contentPadding.copyWith(
                top: AppSpacing.lg,
                bottom: AppSpacing.xxxl,
              ),
              sliver: SliverToBoxAdapter(
                child: MaxWidthBox(
                  maxWidth: 720,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!picker)
                        CategorySearchBar(slug: category.slug),
                      if (!picker) const SizedBox(height: AppSpacing.md),
                      if (category == AdCategory.electronics && !picker)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            key: const Key('electronics-all-ads'),
                            onPressed: picker
                                ? null
                                : () => pushCategoryLevel(
                                    context,
                                    AppRoutes.categoryFeed(category.slug),
                                  ),
                            child: Text(l10n.seeAll),
                          ),
                        ),
                      if (category == AdCategory.fashionFamily)
                        CategoryImageGrid(
                          children: [
                            for (final tile in fashionLandingTiles)
                              CategoryImageCard(
                                slug: tile.slug,
                                assetSlug: tile.imageSlug,
                                title: tile.labelFor(language),
                                imageKey: Key('category-hub-${tile.slug}'),
                                onTap: () => _openGroup(context, tile.slug),
                              ),
                          ],
                        )
                      else if (sections != null)
                        for (final section in sections) ...[
                          CategoryGroupHeading(
                            label: section.labelFor(language),
                            headingKey: Key('category-section-${section.id}'),
                          ),
                          const SizedBox(
                            height: CategoryGroupHeading.afterHeading,
                          ),
                          CategoryImageGrid(
                            children: [
                              for (final tile in tilesWithOtherLast(
                                section.tiles,
                              ))
                                CategoryImageCard(
                                  slug: tile.slug,
                                  assetSlug: tile.imageSlug,
                                  title: tile.labelFor(language),
                                  imageKey: Key('category-hub-${tile.slug}'),
                                  onTap: () => _choose(context, tile.slug),
                                ),
                            ],
                          ),
                          const SizedBox(
                            height: CategoryGroupHeading.betweenSections,
                          ),
                        ]
                      else ...[
                        if (featured.isNotEmpty) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (
                                var index = 0;
                                index < featured.length;
                                index++
                              ) ...[
                                if (index > 0)
                                  const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: CategoryImageCard(
                                    slug: featured[index].slug,
                                    assetSlug: featured[index].imageSlug,
                                    title: featured[index].labelFor(language),
                                    imageKey: Key(
                                      'category-hub-${featured[index].slug}',
                                    ),
                                    aspectRatio: 1.35,
                                    largeTitle: true,
                                    badge: featured[index].newBadge
                                        ? l10n.vehicleHubNewBadge
                                        : null,
                                    onTap: () =>
                                        _choose(context, featured[index].slug),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        if (!picker &&
                            category.slug == AdCategory.vehicles.slug) ...[
                          const ManufacturerOriginSection(),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        if (!picker && category == AdCategory.vehicles) ...[
                          CategoryGroupHeading(
                            label: CarBusinessCopy.of(language).cars,
                            headingKey: const Key('category-section-cars'),
                          ),
                          const SizedBox(
                            height: CategoryGroupHeading.afterHeading,
                          ),
                          _CarBusinessLinks(language: language),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        CategoryImageGrid(
                          children: [
                            for (final tile in compact)
                              CategoryImageCard(
                                slug: tile.slug,
                                assetSlug: tile.imageSlug,
                                title: tile.labelFor(language),
                                imageKey: Key('category-hub-${tile.slug}'),
                                onTap: () => _choose(context, tile.slug),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGroup(BuildContext context, String slug) async {
    final tiles = categoryGroupTiles(slug);
    if (tiles == null) return;
    if (picker) {
      final selected = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (context) => CategoryGroupScreen(
            slug: slug,
            parentSlug: category.slug,
            tiles: tiles,
            picker: true,
          ),
        ),
      );
      if (selected != null && context.mounted) {
        Navigator.of(context).pop(selected);
      }
      return;
    }
    pushCategoryLevel(context, AppRoutes.category(slug));
  }

  Future<void> _choose(BuildContext context, String slug) async {
    if (picker &&
        (slug == realEstateSaleSlug ||
            slug == realEstateRentSlug ||
            slug == realEstateExchangeSlug)) {
      final selected = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (context) => CategoryGroupScreen(
            slug: slug,
            parentSlug: category.slug,
            tiles: [
              for (final child in directChildSlugs(slug))
                if (AdSubcategory.values
                        .where((item) => item.slug == child)
                        .firstOrNull
                    case final item?)
                  CategoryHubTile(
                    slug: item.slug,
                    imageSlug: item.slug,
                    nameEn: item.nameEn,
                    nameAr: item.nameAr,
                  ),
            ],
            picker: true,
          ),
        ),
      );
      if (selected != null && context.mounted) {
        Navigator.of(context).pop(selected);
      }
      return;
    }
    if (!picker &&
        (slug == realEstateSaleSlug ||
            slug == realEstateRentSlug ||
            slug == realEstateExchangeSlug)) {
      openCategoryBrowse(context, slug, parentSlug: category.slug);
      return;
    }
    if (picker && slug == computerAccessoriesSlug) {
      final selected = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (context) => const ComputerAccessoryPicker(),
        ),
      );
      if (selected != null && context.mounted) {
        Navigator.of(context).pop(selected);
      }
      return;
    }
    if (picker) {
      Navigator.of(context).pop(slug);
      return;
    }
    openCategoryBrowse(context, slug, parentSlug: category.slug);
  }
}

/// Opens the next category level: child cards, a business directory, or listings.
void openCategoryBrowse(
  BuildContext context,
  String slug, {
  String? parentSlug,
}) {
  if (slug == 'vehicles-rentals') {
    context.push(AppRoutes.carBusinesses('rentals'));
    return;
  }
  if (slug == 'vehicles-dealerships') {
    context.push(AppRoutes.carBusinesses('dealerships'));
    return;
  }
  if (slug == 'vehicles-agencies') {
    context.push(AppRoutes.carBusinesses('agencies'));
    return;
  }
  if (categoryHasChildCards(slug)) {
    pushCategoryLevel(context, AppRoutes.category(slug));
    return;
  }
  final parent = parentSlug ?? AdSubcategory.parentOf(slug)?.slug ?? slug;
  pushCategoryLevel(
    context,
    AppRoutes.categoryFeed(
      parent,
      subcategory: slug,
      condition: carSaleCondition(slug),
    ),
  );
}

/// Large cards for the direct children of one category.
class CategoryChildGrid extends StatelessWidget {
  const CategoryChildGrid({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final named = AdSubcategory.values
        .where((item) => item.slug == slug)
        .firstOrNull;
    final heading = categoryGroupHeading(slug);
    final title = heading?.labelFor(language) ?? named?.labelFor(language) ?? slug;
    final parent =
        categoryGroupParent(slug) ?? named?.parent.slug ?? slug;
    final tiles = categoryGroupTiles(slug) ??
        [
          for (final child in directChildSlugs(slug))
            if (AdSubcategory.values
                    .where((item) => item.slug == child)
                    .firstOrNull
                case final item?)
              CategoryHubTile(
                slug: item.slug,
                imageSlug: item.slug,
                nameEn: item.nameEn,
                nameAr: item.nameAr,
              ),
        ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(title),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: context.contentPadding.copyWith(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxxl,
          ),
          children: [
            CategorySearchBar(slug: slug),
            const SizedBox(height: AppSpacing.md),
            CategoryImageGrid(
              children: [
                for (final tile in tilesWithOtherLast(tiles))
                  CategoryImageCard(
                    slug: tile.slug,
                    assetSlug: tile.imageSlug,
                    title: tile.labelFor(language),
                    imageKey: Key('category-hub-${tile.slug}'),
                    onTap: () => openCategoryBrowse(
                      context,
                      tile.slug,
                      parentSlug: parent,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One Fashion group, or the video-game tiles kept under Electronics.
class CategoryGroupScreen extends StatelessWidget {
  const CategoryGroupScreen({
    super.key,
    required this.slug,
    required this.parentSlug,
    required this.tiles,
    this.picker = false,
  });

  final String slug;
  final String parentSlug;
  final List<CategoryHubTile> tiles;
  final bool picker;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final heading = categoryGroupHeading(slug);
    final title = heading?.labelFor(language) ?? slug;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(title),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: context.contentPadding.copyWith(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxxl,
          ),
          children: [
            if (!picker) CategorySearchBar(slug: slug),
            if (!picker) const SizedBox(height: AppSpacing.md),
            CategoryImageGrid(
              children: [
                for (final tile in tilesWithOtherLast(tiles))
                  CategoryImageCard(
                    slug: tile.slug,
                    assetSlug: tile.imageSlug,
                    title: tile.labelFor(language),
                    imageKey: Key('category-hub-${tile.slug}'),
                    onTap: () => _choose(context, tile.slug),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _choose(BuildContext context, String slug) async {
    if (picker) {
      Navigator.of(context).pop(slug);
      return;
    }
    openCategoryBrowse(context, slug, parentSlug: parentSlug);
  }
}

/// Add Listing choices under Computer Accessories. Browsing uses the feed chips.
class _CarBusinessLinks extends StatelessWidget {
  const _CarBusinessLinks({required this.language});

  final String language;

  @override
  Widget build(BuildContext context) {
    final copy = CarBusinessCopy.of(language);
    final tiles = [
      (CarBusinessKind.dealership, copy.dealerships, 'cars-section-dealerships', 'vehicles-dealerships'),
      (CarBusinessKind.agency, copy.agencies, 'cars-section-agencies', 'vehicles-agencies'),
      (CarBusinessKind.rental, copy.rentals, 'cars-section-rentals', 'vehicles-rentals'),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < tiles.length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: CategoryImageCard(
              slug: tiles[index].$4,
              assetSlug: tiles[index].$4,
              title: tiles[index].$2,
              imageKey: Key(tiles[index].$3),
              onTap: () => context.push(
                AppRoutes.carBusinesses(CarBusiness.kindName(tiles[index].$1)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class ComputerAccessoryPicker extends StatelessWidget {
  const ComputerAccessoryPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final choices = [
      CategoryHubTile(
        slug: computerAccessoriesSlug,
        imageSlug: computerAccessoriesSlug,
        nameEn: 'Computer Accessories',
        nameAr: 'مستلزمات الكمبيوتر',
      ),
      for (final slug in accessoryChildOrder)
        for (final item in AdSubcategory.values)
          if (item.slug == slug)
            CategoryHubTile(
              slug: item.slug,
              imageSlug: item.slug,
              nameEn: item.nameEn,
              nameAr: item.nameAr,
            ),
    ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(choices.first.labelFor(language)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: context.contentPadding.copyWith(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxxl,
          ),
          children: [
            CategoryImageGrid(
              children: [
                for (final tile in choices)
                  CategoryImageCard(
                    slug: tile.slug,
                    assetSlug: tile.imageSlug,
                    title: tile.labelFor(language),
                    imageKey: Key('category-hub-${tile.slug}'),
                    onTap: () => Navigator.of(context).pop(tile.slug),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
