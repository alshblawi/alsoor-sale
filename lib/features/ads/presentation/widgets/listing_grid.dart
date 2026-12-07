import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/responsive.dart';
import 'ad_card.dart';

/// Height of the text block under a listing photo.
///
/// Matches [AdCard]. [compact] matches the shorter Home recommended card:
/// tighter padding, two title lines, and the same badge row on every card.
double listingCardFooterHeight(BuildContext context, {bool compact = false}) {
  final theme = Theme.of(context);
  final direction = Directionality.of(context);
  final scaler = MediaQuery.textScalerOf(context);
  final gap = compact ? 2.0 : AppSpacing.xxs;
  final pad = compact ? 6.0 : AppSpacing.xs;
  var height = pad * 2 + pinnedListingMarkHeight;
  final titleLine = _lineHeight(
    listingCardVehicleTitleStyle(theme),
    direction,
    scaler,
  );
  height += compact ? titleLine * 2 : titleLine;
  height += gap;
  height += _lineHeight(listingCardFactStyle(theme), direction, scaler);
  height += 12;
  final priceLine = _lineHeight(
    listingCardPriceStyle(theme, dark: theme.brightness == Brightness.dark),
    direction,
    scaler,
  );
  final metaLine = _lineHeight(theme.textTheme.bodySmall, direction, scaler);
  height += math.max(priceLine, metaLine);
  return height;
}

double _lineHeight(
  TextStyle? style,
  TextDirection direction,
  TextScaler scaler,
) {
  final painter = TextPainter(
    text: TextSpan(text: 'أA', style: style),
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}

/// Listing grid used by categories, search, and the iPad home feed.
///
/// Phone-width grids keep a minimum tile height of 268 and grow when the
/// image and scaled text need more room.
/// Wider grids size each tile to a 4:3 photo plus the measured footer, so
/// the card neither overflows nor leaves a fixed empty band.
class AdaptiveListingGrid extends StatelessWidget {
  const AdaptiveListingGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = false,
    this.physics,
    this.preservePhoneGrid = false,
    this.asList = false,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  /// Keeps the phone tile size. The website uses this so its grid stays put.
  final bool preservePhoneGrid;
  final bool asList;

  static const double phoneMaxCrossAxisExtent = 240;
  static const double phoneMainAxisExtent = 268;
  static const double tabletMaxTileWidth = 280;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final resolved = padding.resolve(Directionality.of(context));
        final extent = math.max(
          0.0,
          constraints.maxWidth - resolved.horizontal,
        );
        final tablet = !preservePhoneGrid && extent >= Breakpoints.medium;
        if (asList) {
          return ListView.separated(
            key: const Key('listing-list-view'),
            padding: padding,
            shrinkWrap: shrinkWrap,
            physics: physics,
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xxs),
            itemBuilder: itemBuilder,
          );
        }
        return GridView.builder(
          key: Key(tablet ? 'tablet-listing-grid' : 'phone-listing-grid'),
          padding: padding,
          shrinkWrap: shrinkWrap,
          physics: physics,
          itemCount: itemCount,
          gridDelegate: tablet
              ? _tabletDelegate(context, extent)
              : SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: phoneMaxCrossAxisExtent,
                  mainAxisExtent: preservePhoneGrid
                      ? phoneMainAxisExtent
                      : _phoneTileHeight(context, extent),
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                ),
          itemBuilder: itemBuilder,
        );
      },
    );
  }

  double _phoneTileHeight(BuildContext context, double extent) {
    const spacing = AppSpacing.sm;
    final columns = math.max(
      1,
      (extent / (phoneMaxCrossAxisExtent + spacing)).ceil(),
    );
    final tileWidth = (extent - spacing * (columns - 1)) / columns;
    final extraTitleLine = _lineHeight(
      listingCardVehicleTitleStyle(Theme.of(context)),
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
    );
    return math.max(
      phoneMainAxisExtent,
      (tileWidth / listingCardImageAspect +
              listingCardFooterHeight(context) +
              extraTitleLine +
              2)
          .ceilToDouble(),
    );
  }

  SliverGridDelegate _tabletDelegate(BuildContext context, double extent) {
    const spacing = AppSpacing.md;
    final columns = (extent / tabletMaxTileWidth).ceil().clamp(2, 6);
    final tileWidth = (extent - spacing * (columns - 1)) / columns;
    // Border.all paints inside the card, so the column is one pixel shorter
    // on the top and bottom than the tile itself.
    final raw =
        tileWidth / listingCardImageAspect +
        listingCardFooterHeight(context) +
        2;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final tileHeight = (raw * pixelRatio).ceilToDouble() / pixelRatio;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisExtent: tileHeight,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
    );
  }
}
