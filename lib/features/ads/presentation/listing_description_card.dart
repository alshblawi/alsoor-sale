import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/content_text.dart';

/// Listing body text in a rounded surface that follows light and dark themes.
class ListingDescriptionCard extends StatelessWidget {
  const ListingDescriptionCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return DecoratedBox(
      key: const Key('listing-description-card'),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ContentText(
          text,
          key: const Key('listing-description'),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: palette.textPrimary,
            height: 1.55,
          ),
        ),
      ),
    );
  }
}
