import 'package:flutter/material.dart';

import '../../../../core/localization/l10n.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/fade_slide_in.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../domain/ad_category.dart';
import '../category_colors.dart';
import 'category_glyph.dart';
import 'category_image_card.dart';

/// Square category photograph with the title underneath.
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, required this.onTap});

  final AdCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = category.label(context.l10n);
    return Semantics(
      button: true,
      label: label,
      child: CategoryImageCard(slug: category.slug, title: label, onTap: onTap),
    );
  }
}

/// Four-column grid of every main category, using the shared image card.
class SliverCategoryGrid extends StatelessWidget {
  const SliverCategoryGrid({
    super.key,
    required this.onSelected,
    this.animate = true,
    this.hiddenSlugs = const {},
  });

  final ValueChanged<AdCategory> onSelected;
  final bool animate;
  final Set<String> hiddenSlugs;

  @override
  Widget build(BuildContext context) {
    final categories = [
      for (final category in AdCategory.values)
        if (!hiddenSlugs.contains(category.slug)) category,
    ];
    return SliverToBoxAdapter(
      child: CategoryImageGrid(
        phoneColumns: 3,
        rowSpacing: AppSpacing.xs,
        children: [
          for (var index = 0; index < categories.length; index++)
            _tile(categories[index], index),
        ],
      ),
    );
  }

  Widget _tile(AdCategory category, int index) {
    Widget tile = CategoryTile(
      key: Key('category-${category.slug}'),
      category: category,
      onTap: () => onSelected(category),
    );
    if (!animate) return tile;
    return FadeSlideIn(
      delay: Duration(milliseconds: 30 * index),
      child: tile,
    );
  }
}

BoxDecoration _categoryWell(BuildContext context, {double radius = 20}) {
  final brightness = Theme.of(context).brightness;
  return BoxDecoration(
    color: categoryCardColor(brightness),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: categoryCardBorder(brightness)),
    boxShadow: AppShadows.subtle,
  );
}

/// Wide row-style card used on the Categories tab.
class CategoryListCard extends StatelessWidget {
  const CategoryListCard({
    super.key,
    required this.category,
    required this.onTap,
  });

  final AdCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = category.label(context.l10n);
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      semanticLabel: label,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: context.palette.silver100),
            boxShadow: AppShadows.subtle,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: _categoryWell(context, radius: 14),
                child: CategoryGlyph(category: category, size: 32),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: context.palette.silver300,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
