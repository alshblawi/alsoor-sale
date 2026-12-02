import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';

/// Rounded label for a category group, shared by the grids and Add Listing.
///
/// The chip is as wide as its label. Arabic sits on the right and English
/// on the left because the chip follows the ambient text direction.
class CategoryGroupHeading extends StatelessWidget {
  const CategoryGroupHeading({super.key, required this.label, this.headingKey});

  final String label;
  final Key? headingKey;

  static const horizontalPadding = 14.0;
  static const verticalPadding = 7.0;
  static const afterHeading = AppSpacing.sm;
  static const betweenSections = AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        key: headingKey ?? const Key('category-group-heading'),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? palette.silver200
                : const Color(0xFFE6E6E6),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: Text(
            label,
            textAlign: TextAlign.start,
            softWrap: true,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}
