import 'package:flutter/material.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../routing/app_routes.dart';
import '../../../../routing/category_back.dart';
import '../../../listings/domain/vehicle_brand_origin.dart';

const _flagEmoji = {
  'us': '🇺🇸',
  'cn': '🇨🇳',
  'jp': '🇯🇵',
  'de': '🇩🇪',
  'europe': '🇪🇺',
  'kr': '🇰🇷',
};

/// Manufacturer-origin flags shown under New Cars and Used Cars.
class ManufacturerOriginSection extends StatelessWidget {
  const ManufacturerOriginSection({super.key});

  /// Equal diameter of every flag circle.
  static const flagSize = 64.0;

  /// Space between circular flags. Circles stay this far apart on every width.
  static const flagGap = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = {
      'us': l10n.vehicleOriginUsa,
      'cn': l10n.vehicleOriginChina,
      'jp': l10n.vehicleOriginJapan,
      'de': l10n.vehicleOriginGermany,
      'europe': l10n.vehicleOriginEurope,
      'kr': l10n.vehicleOriginSouthKorea,
    };
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    final labelHeight =
        ((labelStyle?.fontSize ?? 11) * (labelStyle?.height ?? 1.45) * 2)
            .ceilToDouble() +
        2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.vehicleOriginHeading,
          key: const Key('vehicle-origin-heading'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: flagSize + AppSpacing.xxs + labelHeight,
          child: SingleChildScrollView(
            key: const Key('vehicle-origin-flags'),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (
                  var index = 0;
                  index < manufacturerOriginFlags.length;
                  index++
                ) ...[
                  if (index > 0) const SizedBox(width: flagGap),
                  _OriginFlag(
                    code: manufacturerOriginFlags[index],
                    emoji: _flagEmoji[manufacturerOriginFlags[index]]!,
                    label:
                        labels[manufacturerOriginFlags[index]] ??
                        manufacturerOriginFlags[index],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OriginFlag extends StatelessWidget {
  const _OriginFlag({
    required this.code,
    required this.emoji,
    required this.label,
  });

  final String code;
  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ManufacturerOriginSection.flagSize,
      child: InkWell(
        key: Key('vehicle-origin-$code'),
        borderRadius: AppRadii.pillAll,
        onTap: () => pushCategoryLevel(
          context,
          AppRoutes.categoryFeed('vehicles', origin: code),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              key: Key('vehicle-origin-circle-$code'),
              width: ManufacturerOriginSection.flagSize,
              height: ManufacturerOriginSection.flagSize,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.palette.surface,
                  border: Border.all(color: context.palette.hairline),
                ),
                child: Center(
                  child: FittedBox(
                    child: Text(emoji, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            SizedBox(
              width: ManufacturerOriginSection.flagSize,
              child: Text(
                label,
                key: Key('vehicle-origin-label-$code'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
