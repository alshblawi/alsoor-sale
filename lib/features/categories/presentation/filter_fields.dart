import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format/english_digits.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/listing_models.dart';
import '../../listings/domain/market_catalog.dart';
import '../../listings/domain/vehicle_listing.dart';

const filterFieldGap = AppSpacing.md;

/// Bordered field used inside the filter drawer so controls stay visible
/// on both light and dark surfaces.
InputDecoration filterFieldDecoration(BuildContext context) {
  final theme = Theme.of(context);
  final palette = theme.extension<AppPalette>();
  final dark = theme.brightness == Brightness.dark;
  final borderColor = dark
      ? (palette?.silver200 ?? const Color(0xFF3A3A3F))
      : const Color(0xFFE6E6E6);
  final fill = dark
      ? (palette?.surface ?? const Color(0xFF18181B))
      : Colors.white;
  final accent = palette?.accent ?? const Color(0xFF000000);
  OutlineInputBorder outline(Color color, [double width = 1.2]) {
    return OutlineInputBorder(
      borderRadius: AppRadii.mdAll,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    filled: true,
    fillColor: fill,
    isDense: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: outline(borderColor),
    enabledBorder: outline(borderColor),
    focusedBorder: outline(accent, 1.8),
  );
}

/// Lays filter controls in two columns when both fit, otherwise one column.
class FilterFieldGrid extends StatelessWidget {
  const FilterFieldGrid({
    super.key,
    required this.children,
    this.singleColumn = false,
  });

  final List<Widget> children;
  final bool singleColumn;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final twoColumns =
            !singleColumn && constraints.maxWidth >= 360 && scale <= 1.2;
        if (!twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0) const SizedBox(height: filterFieldGap),
                children[index],
              ],
            ],
          );
        }
        final width = (constraints.maxWidth - filterFieldGap) / 2;
        return Wrap(
          spacing: filterFieldGap,
          runSpacing: filterFieldGap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class LabeledFilter extends StatelessWidget {
  const LabeledFilter({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          textAlign: TextAlign.start,
          maxLines: 2,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class FilterTextField extends StatelessWidget {
  const FilterTextField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.onSubmitted,
    this.numeric = false,
  });

  final String fieldKey;
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: Key('filter-$fieldKey'),
      controller: controller,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: [
        if (numeric) const EnglishDigitFormatter(),
        if (numeric) FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.start,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: filterFieldDecoration(context),
      onChanged: onSubmitted,
      onSubmitted: onSubmitted,
    );
  }
}

/// Opens a full-width option sheet so long labels are never clipped.
class FilterChoiceField extends StatelessWidget {
  const FilterChoiceField({
    super.key,
    required this.fieldKey,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  final String fieldKey;
  final String? selected;
  final List<(String?, String)> options;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    var shown = '';
    for (final option in options) {
      if (option.$1 == selected) {
        shown = option.$2;
        break;
      }
    }
    if (shown.isEmpty && options.isNotEmpty) shown = options.first.$2;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('filter-$fieldKey'),
        borderRadius: AppRadii.mdAll,
        onTap: () => _open(context),
        child: InputDecorator(
          decoration: filterFieldDecoration(context),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  shown,
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.expand_more, size: 22, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final pick = await showOptionSheet(
      context: context,
      options: options,
      selected: selected,
    );
    if (pick != null) onSelected(pick.value);
  }
}

/// The chosen option. A dismissed sheet returns null. "All" is a selection
/// whose value is null.
class OptionSelection {
  const OptionSelection(this.value);

  final String? value;
}

Future<OptionSelection?> showOptionSheet({
  required BuildContext context,
  required List<(String?, String)> options,
  String? selected,
}) {
  final colors = Theme.of(context).colorScheme;
  return showModalBottomSheet<OptionSelection>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: colors.surface,
    builder: (sheetContext) {
      return _OptionSheet(options: options, selected: selected);
    },
  );
}

class _OptionSheet extends StatefulWidget {
  const _OptionSheet({required this.options, required this.selected});

  final List<(String?, String)> options;
  final String? selected;

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final searchable = widget.options.length > 8;
    final visible = [
      for (final option in widget.options)
        if (catalogQueryMatches(_query, option.$2, option.$1 ?? '')) option,
    ];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.7;
    final list = ListView(
      shrinkWrap: !searchable,
      children: [
        for (final option in visible)
          ListTile(
            key: Key('filter-option-${option.$1 ?? 'all'}'),
            title: Text(option.$2, textAlign: TextAlign.start),
            trailing: option.$1 == widget.selected
                ? const Icon(
                    Icons.check_rounded,
                    color: AppColors.controlActive,
                  )
                : null,
            onTap: () => Navigator.of(context).pop(OptionSelection(option.$1)),
          ),
      ],
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: searchable
              ? Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: TextField(
                        key: const Key('filter-option-search'),
                        decoration: InputDecoration(
                          hintText: MaterialLocalizations.of(
                            context,
                          ).searchFieldLabel,
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ),
                    Expanded(child: list),
                  ],
                )
              : list,
        ),
      ),
    );
  }
}

/// Searchable replacement for a long dropdown. Short lists stay as dropdowns.
class SearchableChoiceFormField extends FormField<String> {
  SearchableChoiceFormField({
    super.key,
    required List<AttributeChoice> choices,
    required String languageCode,
    required InputDecoration decoration,
    required ValueChanged<String?> onChanged,
    String? value,
    super.validator,
    bool enabled = true,
  }) : super(
         initialValue: value,
         builder: (state) {
           final current = choices.cast<AttributeChoice?>().firstWhere(
             (choice) => choice?.value == state.value,
             orElse: () => null,
           );
           final shown = current?.labelFor(languageCode) ?? '';
           return InkWell(
             onTap: enabled
                 ? () async {
                     final pick = await showOptionSheet(
                       context: state.context,
                       selected: state.value,
                       options: [
                         for (final choice in choices)
                           (choice.value, choice.labelFor(languageCode)),
                       ],
                     );
                     if (!state.mounted || pick?.value == null) return;
                     state.didChange(pick!.value);
                     onChanged(pick.value);
                   }
                 : null,
             child: InputDecorator(
               decoration: decoration.copyWith(errorText: state.errorText),
               child: Row(
                 children: [
                   Expanded(
                     child: Text(
                       shown.isEmpty ? ' ' : shown,
                       maxLines: 2,
                       overflow: TextOverflow.ellipsis,
                     ),
                   ),
                   const Icon(Icons.expand_more),
                 ],
               ),
             ),
           );
         },
       );
}

String localizedAttributeLabel(String languageCode, String value) {
  final condition = vehicleConditionLabels(value);
  if (condition == null) return value;
  return languageCode == 'ar' ? condition.$2 : condition.$1;
}

List<(String?, String)> filterChoices({
  required String allLabel,
  required String languageCode,
  required List<ListingAttributeOption> options,
}) {
  return [
    (null, allLabel),
    for (final option in options) (option.value, option.labelFor(languageCode)),
  ];
}
