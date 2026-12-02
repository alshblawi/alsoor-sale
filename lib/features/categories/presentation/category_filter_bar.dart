import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../listings/presentation/price_range_fields.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/category_fields.dart';
import '../../listings/domain/listing_models.dart';
import '../../listings/domain/vehicle_listing.dart';
import 'filter_fields.dart';

/// Category-feed filters. Values are applied by the caller through the
/// database query, not against the already loaded page.
class CategoryFilterBar extends StatefulWidget {
  const CategoryFilterBar({
    super.key,
    required this.slug,
    required this.value,
    required this.onChanged,
  });

  final String slug;
  final BrowseCriteria value;
  final ValueChanged<BrowseCriteria> onChanged;

  @override
  State<CategoryFilterBar> createState() => _CategoryFilterBarState();
}

class _CategoryFilterBarState extends State<CategoryFilterBar> {
  late final TextEditingController _min;
  late final TextEditingController _max;

  @override
  void initState() {
    super.initState();
    _min = TextEditingController(text: widget.value.minPrice?.toString() ?? '');
    _max = TextEditingController(text: widget.value.maxPrice?.toString() ?? '');
  }

  @override
  void didUpdateWidget(CategoryFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug) {
      _min.text = widget.value.minPrice?.toString() ?? '';
      _max.text = widget.value.maxPrice?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  bool get _jobs =>
      widget.slug == jobVacancySlug || widget.slug == jobSeekerSlug;

  bool get _services =>
      widget.slug == 'services' ||
      widget.slug.startsWith('services-') ||
      widget.slug.endsWith('-services');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final purposeFixed = realEstateTransactionSlug(widget.slug) != null;
    final typeFixed = impliedRealEstatePropertyType(widget.slug) != null;
    final keys = [
      for (final key in browseFilterKeys(widget.slug))
        if (key != 'furnishing')
          if (key != 'listing_purpose' || !purposeFixed)
            if (key != 'property_type' || !typeFixed) key,
    ];
    final catalog = widget.slug == 'vehicles' || isCarSaleSlug(widget.slug)
        ? mergeVehicleAttributes(const [])
        : categoryAttributeCatalog(widget.slug) ??
              realEstateBrowseFields(widget.slug);
    final fields = [
      for (final key in keys)
        for (final field in catalog)
          if (field.key == key) field,
    ];
    final language = Localizations.localeOf(context).languageCode;
    final controls = <Widget>[
      if (!_jobs && !_services)
        LabeledFilter(
          label: l10n.filterCondition,
          child: FilterChoiceField(
            fieldKey: 'condition',
            selected: widget.value.condition,
            options: [
              (null, l10n.filterAll),
              for (final value in const ['new', 'used', 'scrap'])
                (value, localizedAttributeLabel(language, value)),
            ],
            onSelected: (value) =>
                _emit(condition: value, clearCondition: value == null),
          ),
        ),
      for (final field in fields)
        if (field.type == ListingAttributeType.select)
          LabeledFilter(
            label: field.labelFor(language),
            child: FilterChoiceField(
              fieldKey: field.key,
              selected: widget.value.equals[field.key],
              options: filterChoices(
                allLabel: l10n.filterAll,
                languageCode: language,
                options: field.options,
              ),
              onSelected: (value) => _select(field.key, value),
            ),
          )
        else if (field.type == ListingAttributeType.text &&
            _choices(field.key).isNotEmpty)
          LabeledFilter(
            label: field.labelFor(language),
            child: FilterChoiceField(
              fieldKey: field.key,
              selected: widget.value.equals[field.key],
              options: filterChoices(
                allLabel: l10n.filterAll,
                languageCode: language,
                options: [
                  for (final choice in _choices(field.key))
                    ListingAttributeOption(
                      value: choice.value,
                      labelEn: choice.labelEn,
                      labelAr: choice.labelAr,
                    ),
                ],
              ),
              onSelected: (value) => _select(field.key, value),
            ),
          )
        else if (field.type == ListingAttributeType.text)
          _FilterText(
            fieldKey: field.key,
            label: field.labelFor(language),
            value: widget.value.equals[field.key],
            onSubmitted: (value) {
              final next = {...widget.value.equals};
              if (value == null || value.isEmpty) {
                next.remove(field.key);
              } else {
                next[field.key] = value;
              }
              _emit(equals: next);
            },
          )
        else if (field.type == ListingAttributeType.integer ||
            field.type == ListingAttributeType.number)
          _FilterText(
            fieldKey: field.key,
            label: field.labelFor(language),
            numeric: true,
            value: widget.value.minimums[field.key]?.toString(),
            onSubmitted: (value) {
              final minimums = {...widget.value.minimums};
              final parsed = num.tryParse(value ?? '');
              if (parsed == null) {
                minimums.remove(field.key);
              } else {
                minimums[field.key] = parsed;
              }
              _emit(minimums: minimums);
            },
          ),
    ];
    final invalid = widget.value.hasInvalidRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_jobs)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              0,
            ),
            child: PriceRangeFields(
              minController: _min,
              maxController: _max,
              labelsAbove: true,
              decoration: filterFieldDecoration(context),
              commitWhileEditing: true,
              onSubmitted: (_) => _emit(),
            ),
          ),
        if (controls.isNotEmpty) ...[
          const SizedBox(height: filterFieldGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: FilterFieldGrid(
              key: const Key('category-filters'),
              singleColumn: true,
              children: controls,
            ),
          ),
        ],
        if (invalid)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Text(
              l10n.browseInvalidRange,
              key: const Key('invalid-filter-range'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }

  List<AttributeChoice> _choices(String key) {
    final brand = choiceParentOf((key) => widget.value.equals[key]);
    return attributeChoices(categorySlug: widget.slug, key: key, make: brand);
  }

  void _select(String key, String? value) {
    final next = {...widget.value.equals};
    if (value == null || value.isEmpty) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    if (key == 'make' ||
        key == 'manufacturer' ||
        key == 'brand' ||
        key == 'platform') {
      final childKey = key == 'platform' ? 'edition' : 'model';
      final current = next[childKey];
      final models = attributeChoices(
        categorySlug: widget.slug,
        key: childKey,
        make: value,
      );
      if (current != null && !models.any((choice) => choice.value == current)) {
        next.remove(childKey);
      }
    }
    if (key == 'species') {
      final current = next['breed'];
      final breeds = attributeChoices(
        categorySlug: widget.slug,
        key: 'breed',
        make: value,
      );
      if (current != null && !breeds.any((choice) => choice.value == current)) {
        next.remove('breed');
      }
    }
    _emit(equals: next);
  }

  void _emit({
    String? condition,
    Map<String, String>? equals,
    Map<String, num>? minimums,
    bool clearCondition = false,
  }) {
    final min = num.tryParse(_min.text.trim());
    final max = num.tryParse(_max.text.trim());
    widget.onChanged(
      BrowseCriteria(
        minPrice: min,
        maxPrice: max,
        condition: clearCondition ? null : condition ?? widget.value.condition,
        equals: equals ?? widget.value.equals,
        minimums: minimums ?? widget.value.minimums,
      ),
    );
  }
}

class _FilterText extends StatefulWidget {
  const _FilterText({
    required this.fieldKey,
    required this.value,
    required this.onSubmitted,
    this.label,
    this.numeric = false,
  });

  final String fieldKey;
  final String? label;
  final String? value;
  final ValueChanged<String?> onSubmitted;
  final bool numeric;

  @override
  State<_FilterText> createState() => _FilterTextState();
}

class _FilterTextState extends State<_FilterText> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(_FilterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        _controller.text != (widget.value ?? '')) {
      _controller.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LabeledFilter(
      label: widget.label ?? widget.fieldKey,
      child: FilterTextField(
        fieldKey: widget.fieldKey,
        controller: _controller,
        numeric: widget.numeric,
        onSubmitted: (text) =>
            widget.onSubmitted(text.trim().isEmpty ? null : text.trim()),
      ),
    );
  }
}
