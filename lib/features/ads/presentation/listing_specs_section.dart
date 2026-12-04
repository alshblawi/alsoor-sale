import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../categories/domain/ad_category.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../domain/ad.dart';
import '../domain/listing_specs.dart';

class ListingSpecsSection extends StatelessWidget {
  const ListingSpecsSection({super.key, required this.ad});

  final Ad ad;

  @override
  Widget build(BuildContext context) {
    if (ad.specs.isEmpty) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
    const groups = [
      specGroupOverview,
      vehicleSpecAppearance,
      vehicleSpecMechanical,
      vehicleSpecEquipment,
      vehicleSpecSale,
      specGroupDetails,
    ];
    final l10n = context.l10n;
    final sections = [
      for (final group in groups)
        (
          group,
          [
            for (final spec in ad.specs)
              if (spec.group == group) spec,
          ],
        ),
    ].where((section) => section.$2.isNotEmpty).toList();
    final cards = <Widget>[];
    for (final section in sections) {
      final vehicleOverview =
          ad.category == AdCategory.vehicles && section.$1 == specGroupOverview;
      if (cards.isNotEmpty) cards.add(const SizedBox(height: AppSpacing.md));
      cards.add(
        _SpecCard(
          title: _groupTitle(
            l10n,
            section.$1,
            onlyGroup: sections.length == 1 && !vehicleOverview,
          ),
          specs: section.$2,
          language: language,
          twoColumns: vehicleOverview,
        ),
      );
    }
    return Column(
      key: const Key('listing-specs'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: cards,
    );
  }
}

String _groupTitle(
  AppLocalizations l10n,
  String group, {
  required bool onlyGroup,
}) {
  if (onlyGroup) return l10n.listingSpecsTitle;
  return switch (group) {
    specGroupOverview => l10n.listingSpecsOverview,
    vehicleSpecAppearance => l10n.vehicleSectionAppearance,
    vehicleSpecMechanical => l10n.vehicleSectionMechanical,
    vehicleSpecEquipment => l10n.vehicleSectionEquipment,
    vehicleSpecSale => l10n.vehicleSectionSale,
    _ => l10n.listingSpecsDetails,
  };
}

class _SpecCard extends StatelessWidget {
  const _SpecCard({
    required this.title,
    required this.specs,
    required this.language,
    required this.twoColumns,
  });

  final String title;
  final List<ListingSpec> specs;
  final String language;
  final bool twoColumns;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              textAlign: TextAlign.start,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            for (
              var index = 0;
              index < specs.length;
              index += twoColumns ? 2 : 1
            ) ...[
              if (index > 0)
                Divider(height: 1, thickness: 0.5, color: palette.hairline),
              if (twoColumns)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _SpecRow(
                        spec: specs[index],
                        language: language,
                        stacked: true,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: index + 1 < specs.length
                          ? _SpecRow(
                              spec: specs[index + 1],
                              language: language,
                              stacked: true,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                )
              else
                _SpecRow(spec: specs[index], language: language),
            ],
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.spec,
    required this.language,
    this.stacked = false,
  });

  final ListingSpec spec;
  final String language;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final label = Text(
      spec.labelFor(language),
      style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
    );
    final value = Text(
      spec.valueFor(language),
      style: theme.textTheme.bodyMedium?.copyWith(
        color: palette.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label,
                const SizedBox(height: AppSpacing.xxs),
                value,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: label),
                const SizedBox(width: AppSpacing.sm),
                Expanded(flex: 6, child: value),
              ],
            ),
    );
  }
}
