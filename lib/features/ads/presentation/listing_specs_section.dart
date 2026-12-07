import 'package:flutter/material.dart';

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

/// Digits (Latin or Arabic-Indic) that should keep LTR number/unit shaping.
final _startsWithDigit = RegExp(r'^[\d٠-٩]');

/// Shared listing specifications grid. Every category uses the same label-over-
/// value tile so mileage and every other field align the same way.
class ListingSpecsSection extends StatelessWidget {
  const ListingSpecsSection({super.key, required this.ad});

  final Ad ad;

  @override
  Widget build(BuildContext context) {
    if (ad.specs.isEmpty) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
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
                child: ListingSpecTile(
                  icon: _icons[_iconKey(spec.key)] ?? Icons.label_outline,
                  label: spec.labelFor(language),
                  value: spec.valueFor(language),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One specification: icon, then label, then value stacked under the label.
class ListingSpecTile extends StatelessWidget {
  const ListingSpecTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: palette.textSecondary, size: 22),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                label,
                key: const Key('listing-spec-label'),
                textAlign: TextAlign.start,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: palette.textSecondary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _SpecValue(
                  value: value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpecValue extends StatelessWidget {
  const _SpecValue({required this.value, required this.style});

  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = value.trim();
    if (_startsWithDigit.hasMatch(text)) {
      // Numbers and units stay LTR, but the run is parked at the UI start edge.
      return Text(
        key: const Key('listing-spec-value'),
        text,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.left,
        style: style,
      );
    }
    return ContentText(value, key: const Key('listing-spec-value'), style: style);
  }
}
