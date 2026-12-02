import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format/english_digits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';

/// Shared minimum and maximum price inputs.
///
/// The two fields sit side by side when the row is wide enough, and stack
/// when it is not. Currency stays KWD, matching listing prices.
class PriceRangeFields extends StatelessWidget {
  const PriceRangeFields({
    super.key,
    required this.minController,
    required this.maxController,
    this.onSubmitted,
    this.minKey = const Key('filter-min-price'),
    this.maxKey = const Key('filter-max-price'),
    this.labelsAbove = false,
    this.decoration,
    this.commitWhileEditing = false,
  });

  final TextEditingController minController;
  final TextEditingController maxController;
  final ValueChanged<String>? onSubmitted;
  final Key minKey;
  final Key maxKey;
  final bool labelsAbove;
  final InputDecoration? decoration;
  final bool commitWhileEditing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final sideBySide = constraints.maxWidth >= 320 && scale <= 1.25;
        final min = _field(
          context,
          key: minKey,
          label: l10n.browsePriceFrom,
          controller: minController,
          currency: l10n.filterCurrency,
          onSubmitted: onSubmitted,
        );
        final max = _field(
          context,
          key: maxKey,
          label: l10n.browsePriceTo,
          controller: maxController,
          currency: l10n.filterCurrency,
          onSubmitted: onSubmitted,
        );
        if (!sideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              min,
              const SizedBox(height: AppSpacing.sm),
              max,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: min),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: max),
          ],
        );
      },
    );
  }

  Widget _field(
    BuildContext context, {
    required Key key,
    required String label,
    required TextEditingController controller,
    required String currency,
    required ValueChanged<String>? onSubmitted,
  }) {
    final field = TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        const EnglishDigitFormatter(),
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.start,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: (decoration ?? const InputDecoration()).copyWith(
        labelText: labelsAbove ? null : label,
        suffixText: currency,
        floatingLabelBehavior: labelsAbove
            ? FloatingLabelBehavior.never
            : FloatingLabelBehavior.auto,
      ),
      onChanged: commitWhileEditing ? onSubmitted : null,
      onSubmitted: onSubmitted,
    );
    return KeyedSubtree(
      key: key,
      child: labelsAbove
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  label,
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                field,
              ],
            )
          : field,
    );
  }
}
