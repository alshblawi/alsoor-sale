import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/category_image_catalog.dart';
import '../category_photos.dart';
import 'category_icon_plate.dart';

/// The Vehicles subcategory card: a square photo, then the title underneath.
class CategoryImageCard extends StatelessWidget {
  const CategoryImageCard({
    super.key,
    required this.slug,
    required this.title,
    required this.onTap,
    this.assetSlug,
    this.imageKey,
    this.aspectRatio = 1,
    this.badge,
    this.largeTitle = false,
  });

  final String slug;
  final String title;
  final VoidCallback onTap;
  final String? assetSlug;
  final Key? imageKey;
  final double aspectRatio;
  final String? badge;
  final bool largeTitle;

  @override
  Widget build(BuildContext context) {
    final catalog = CategoryImageCatalog.maybeOf(context);
    if (catalog == null) return _card(context, null);
    return ListenableBuilder(
      listenable: catalog,
      builder: (context, _) => _card(context, catalog.urlFor(slug)),
    );
  }

  Widget _card(BuildContext context, String? remoteUrl) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final asset =
        categoryPhotoAsset(slug, label: title) ??
        categoryPhotoAsset(assetSlug ?? slug) ??
        categoryFallbackAsset;
    final resolvedRemote = asset == categoryOtherIconAsset ? null : remoteUrl;
    final titleStyle =
        (largeTitle ? theme.textTheme.titleSmall : theme.textTheme.labelMedium)
            ?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.25,
            );
    final other = asset == categoryOtherIconAsset;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.lgAll,
      splashColor: const Color(0x22000000),
      highlightColor: const Color(0x141F3969),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            key: imageKey,
            aspectRatio: aspectRatio,
            child: _plate(palette, theme, asset, resolvedRemote, badge, other),
          ),
          const SizedBox(height: AppSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Align(
              alignment: Alignment.topCenter,
              child: Text(
                title,
                key: const Key('category-name-label'),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: titleStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _plate(
    AppPalette palette,
    ThemeData theme,
    String asset,
    String? resolvedRemote,
    String? badge,
    bool other,
  ) {
    final artwork = CategoryIconPlate(
      asset: asset,
      brightness: theme.brightness,
      remoteUrl: resolvedRemote,
    );
    return Container(
      key: const Key('category-icon-frame'),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? palette.silver200
              : const Color(0xFFE6E6E6),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x14000000),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          other
              ? Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.86,
                    heightFactor: 0.86,
                    child: artwork,
                  ),
                )
              : artwork,
          if (badge != null)
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      badge,
                      key: const Key('vehicle-hub-new-badge'),
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.onGraphite,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Image cards capped so an iPad stays readable.
/// Phones use [phoneColumns]; wider screens stay at four.
class CategoryImageGrid extends StatefulWidget {
  const CategoryImageGrid({
    super.key,
    required this.children,
    this.phoneColumns = 3,
    this.rowSpacing = AppSpacing.md,
  });

  final List<Widget> children;

  /// Preferred number of columns on a phone with room for the full row.
  final int phoneColumns;
  final double rowSpacing;

  static const columns = 4;
  static const gap = AppSpacing.sm;
  static const maxWidth = 720.0;

  @override
  State<CategoryImageGrid> createState() => _CategoryImageGridState();
}

class _CategoryImageGridState extends State<CategoryImageGrid> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      CategoryImageCatalog.maybeOf(context)?.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: CategoryImageGrid.maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = switch (width) {
              < 320 => widget.phoneColumns.clamp(1, 2),
              < 640 => widget.phoneColumns,
              _ => CategoryImageGrid.columns,
            };
            final tileWidth =
                (constraints.maxWidth - CategoryImageGrid.gap * (columns - 1)) /
                columns;
            return Wrap(
              spacing: CategoryImageGrid.gap,
              runSpacing: widget.rowSpacing,
              children: [
                for (final child in widget.children)
                  SizedBox(width: tileWidth, child: child),
              ],
            );
          },
        ),
      ),
    );
  }
}
