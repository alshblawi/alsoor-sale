import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../../categories/domain/ad_category.dart';
import '../domain/ad.dart';

const _icons = <String, IconData>{
  'interior_color': Icons.palette_outlined,
  'mileage_value': Icons.speed_outlined,
  'exterior_color': Icons.format_paint_outlined,
  'year': Icons.calendar_today_outlined,
  'transmission': Icons.settings_outlined,
  'cylinders': Icons.tune_outlined,
  'sunroof': Icons.wb_sunny_outlined,
  'fuel_type': Icons.local_gas_station_outlined,
  'seat_material': Icons.event_seat_outlined,
  'body_style': Icons.directions_car_outlined,
  'origin': Icons.public,
  'body_condition': Icons.fact_check_outlined,
  'condition': Icons.check_circle_outline,
  'make': Icons.business_outlined,
  'model': Icons.sell_outlined,
};

String _iconKey(String key) => key == 'mileage_km' ? 'mileage_value' : key;

class ListingSpecsSection extends StatelessWidget {
  const ListingSpecsSection({super.key, required this.ad});

  final Ad ad;

  @override
  Widget build(BuildContext context) {
    if (ad.specs.isEmpty) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final palette = context.palette;
    final vehicle = ad.category == AdCategory.vehicles;
    final specs = vehicle
        ? [
            for (final key in _icons.keys)
              ...ad.specs.where((spec) => _iconKey(spec.key) == key),
            ...ad.specs.where(
              (spec) => !_icons.containsKey(_iconKey(spec.key)),
            ),
          ]
        : ad.specs;

    return LayoutBuilder(
      key: const Key('listing-specs'),
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 420 ? 2 : 3;
        final width =
            (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.md,
          children: [
            for (final spec in specs)
              SizedBox(
                width: width,
                child: Row(
                  children: [
                    Icon(
                      _icons[_iconKey(spec.key)] ?? Icons.label_outline,
                      color: palette.textSecondary,
                      size: 22,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            spec.labelFor(language),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                          ContentText(
                            spec.valueFor(language),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
