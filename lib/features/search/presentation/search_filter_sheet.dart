import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../categories/presentation/filter_fields.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/listing_models.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../../listings/presentation/price_range_fields.dart';
import '../domain/search_filters.dart';

/// The filter panel. It does not query listings until Show Results is tapped.
class SearchFilterSheet extends StatefulWidget {
  const SearchFilterSheet({
    super.key,
    required this.initial,
    required this.categories,
    required this.cities,
    required this.loadDistricts,
  });

  final SearchFilters initial;
  final List<ListingCategoryChoice> categories;
  final List<ListingCity> cities;
  final Future<List<ListingDistrict>> Function(String cityId) loadDistricts;

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late final TextEditingController _min;
  late final TextEditingController _max;
  String? _model;
  late final TextEditingController _yearMin;
  late final TextEditingController _yearMax;
  late final TextEditingController _mileageMin;
  late final TextEditingController _mileageMax;
  String? _make;
  String? _condition;
  String? _transmission;
  String? _fuel;
  String? _inspection;
  String? _payment;
  String? _categoryId;
  String? _subcategoryId;
  String? _cityId;
  String? _districtId;
  List<ListingDistrict> _districts = const [];
  PriceFilterError? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final vehicle = initial.vehicle;
    _min = TextEditingController(text: _text(initial.minPrice));
    _max = TextEditingController(text: _text(initial.maxPrice));
    _model = vehicle.model;
    _yearMin = TextEditingController(text: vehicle.minYear?.toString() ?? '');
    _yearMax = TextEditingController(text: vehicle.maxYear?.toString() ?? '');
    _mileageMin = TextEditingController(
      text: vehicle.minMileageKm?.toString() ?? '',
    );
    _mileageMax = TextEditingController(
      text: vehicle.maxMileageKm?.toString() ?? '',
    );
    _make = vehicle.make;
    _condition = vehicle.condition;
    _transmission = vehicle.transmission;
    _fuel = vehicle.fuelType;
    _inspection = vehicle.inspectionStatus;
    _payment = vehicle.paymentMethod;
    _categoryId = initial.categoryId;
    _subcategoryId = initial.subcategoryId;
    _cityId = initial.cityId;
    _districtId = initial.districtId;
    final cityId = _cityId;
    if (cityId != null) {
      widget.loadDistricts(cityId).then((rows) {
        if (!mounted) return;
        setState(() => _districts = rows);
      });
    }
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _yearMin.dispose();
    _yearMax.dispose();
    _mileageMin.dispose();
    _mileageMax.dispose();
    super.dispose();
  }

  List<ListingCategoryChoice> get _mains => [
    for (final category in widget.categories)
      if (category.isMain) category,
  ];

  List<ListingCategoryChoice> get _children => [
    for (final category in widget.categories)
      if (category.parentId == _categoryId) category,
  ];

  Future<void> _selectCity(String? id) async {
    setState(() {
      _cityId = id;
      _districtId = null;
      _districts = const [];
    });
    if (id == null) return;
    final rows = await widget.loadDistricts(id);
    if (!mounted || _cityId != id) return;
    setState(() => _districts = rows);
  }

  void _clear() {
    setState(() {
      _min.clear();
      _max.clear();
      _model = null;
      _yearMin.clear();
      _yearMax.clear();
      _mileageMin.clear();
      _mileageMax.clear();
      _make = null;
      _condition = null;
      _transmission = null;
      _fuel = null;
      _inspection = null;
      _payment = null;
      _categoryId = null;
      _subcategoryId = null;
      _cityId = null;
      _districtId = null;
      _districts = const [];
      _error = null;
    });
  }

  void _apply() {
    final price = parsePriceFilter(_min.text, _max.text);
    if (!price.isValid) {
      setState(() => _error = price.error);
      return;
    }
    final category = _find(_categoryId);
    final subcategory = _find(_subcategoryId);
    final city = _cityId == null
        ? null
        : widget.cities.cast<ListingCity?>().firstWhere(
            (item) => item?.id == _cityId,
            orElse: () => null,
          );
    final district = _districtId == null
        ? null
        : _districts.cast<ListingDistrict?>().firstWhere(
            (item) => item?.id == _districtId,
            orElse: () => null,
          );
    final language = Localizations.localeOf(context).languageCode;
    Navigator.of(context).pop(
      SearchFilters(
        minPrice: price.min,
        maxPrice: price.max,
        categoryId: category?.id,
        categoryLabel: category?.labelFor(language),
        subcategoryId: subcategory?.id,
        subcategoryLabel: subcategory?.labelFor(language),
        cityId: city?.id,
        cityLabel: city?.labelFor(language),
        districtId: district?.id,
        districtLabel: district?.labelFor(language),
        vehicle: _vehicleCriteria(),
      ),
    );
  }

  bool _vehicleSelected() {
    final slug = _find(_subcategoryId)?.slug ?? _find(_categoryId)?.slug;
    return slug != null && isVehicleListingSlug(slug);
  }

  VehicleSearchCriteria _vehicleCriteria() {
    if (!_vehicleSelected()) return VehicleSearchCriteria.empty;
    return VehicleSearchCriteria(
      make: _make,
      model: _model,
      minYear: int.tryParse(_yearMin.text.trim()),
      maxYear: int.tryParse(_yearMax.text.trim()),
      origin: null,
      minMileageKm: int.tryParse(_mileageMin.text.trim()),
      maxMileageKm: int.tryParse(_mileageMax.text.trim()),
      condition: _condition,
      transmission: _transmission,
      fuelType: _fuel,
      inspectionStatus: _inspection,
      paymentMethod: _payment,
    );
  }

  List<Widget> _vehicleFields(dynamic l10n, String language) {
    final catalog = {
      for (final attribute in vehicleAttributeCatalog())
        attribute.key: attribute,
    };
    return [
      const SizedBox(height: AppSpacing.lg),
      Text(l10n.vehicleFilterTitle as String),
      const SizedBox(height: AppSpacing.md),
      _ChoiceMenu<String>(
        key: const Key('search-filter-brand'),
        label: l10n.filterBrand as String,
        value: _make,
        items: [
          for (final choice in attributeChoices(
            categorySlug: 'vehicles',
            key: 'make',
          ))
            DropdownMenuItem(
              value: choice.value,
              child: Text(choice.labelFor(language)),
            ),
        ],
        anyLabel: l10n.filterAny as String,
        onChanged: (value) => setState(() {
          _make = value;
          final models = attributeChoices(
            categorySlug: 'vehicles',
            key: 'model',
            make: value,
          );
          if (_model != null &&
              !models.any((choice) => choice.value == _model)) {
            _model = null;
          }
        }),
      ),
      const SizedBox(height: AppSpacing.md),
      _ChoiceMenu<String>(
        key: const Key('search-filter-model'),
        label: l10n.filterModel as String,
        value: _model,
        items: [
          for (final choice in attributeChoices(
            categorySlug: 'vehicles',
            key: 'model',
            make: _make,
          ))
            DropdownMenuItem(
              value: choice.value,
              child: Text(choice.labelFor(language)),
            ),
        ],
        anyLabel: l10n.filterAny as String,
        onChanged: (value) => setState(() => _model = value),
      ),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('search-filter-year-min'),
              controller: _yearMin,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.filterYearFrom as String,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextField(
              key: const Key('search-filter-year-max'),
              controller: _yearMax,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.filterYearTo as String,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('search-filter-mileage-min'),
              controller: _mileageMin,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.filterMileageFrom as String,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextField(
              key: const Key('search-filter-mileage-max'),
              controller: _mileageMax,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.filterMileageTo as String,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      _ChoiceMenu<String>(
        key: const Key('search-filter-condition'),
        label: l10n.filterCondition as String,
        value: _condition,
        items: [
          for (final value in ['new', 'used', 'scrap'])
            DropdownMenuItem(
              value: value,
              child: Text(
                (language == 'ar'
                        ? vehicleConditionLabels(value)?.$2
                        : vehicleConditionLabels(value)?.$1) ??
                    value,
              ),
            ),
        ],
        anyLabel: l10n.filterAll as String,
        onChanged: (value) => setState(() => _condition = value),
      ),
      _optionMenu(
        catalog['transmission'],
        l10n.filterTransmission as String,
        _transmission,
        (value) => setState(() => _transmission = value),
        const Key('search-filter-transmission'),
      ),
      _optionMenu(
        catalog['fuel_type'],
        l10n.filterFuel as String,
        _fuel,
        (value) => setState(() => _fuel = value),
        const Key('search-filter-fuel'),
      ),
      _optionMenu(
        catalog['inspection_status'],
        l10n.filterInspection as String,
        _inspection,
        (value) => setState(() => _inspection = value),
        const Key('search-filter-inspection'),
      ),
      _optionMenu(
        catalog['payment_method'],
        l10n.filterPayment as String,
        _payment,
        (value) => setState(() => _payment = value),
        const Key('search-filter-payment'),
      ),
    ];
  }

  Widget _optionMenu(
    ListingAttribute? attribute,
    String label,
    String? value,
    ValueChanged<String?> onChanged,
    Key key,
  ) {
    if (attribute == null) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _ChoiceMenu<String>(
        key: key,
        label: label,
        value: value,
        items: [
          for (final option in attribute.options)
            DropdownMenuItem(
              value: option.value,
              child: Text(option.labelFor(language)),
            ),
        ],
        anyLabel: context.l10n.filterAny,
        onChanged: onChanged,
      ),
    );
  }

  ListingCategoryChoice? _find(String? id) {
    if (id == null) return null;
    for (final category in widget.categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          key: const Key('search-filter-sheet'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.filterSearch,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              PriceRangeFields(
                minController: _min,
                maxController: _max,
                minKey: const Key('search-filter-min'),
                maxKey: const Key('search-filter-max'),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  key: const Key('search-filter-error'),
                  switch (_error!) {
                    PriceFilterError.invalid => l10n.filterPriceInvalid,
                    PriceFilterError.negative => l10n.filterPriceNegative,
                    PriceFilterError.reversed => l10n.filterPriceReversed,
                  },
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_mains.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _ChoiceMenu<String>(
                  key: const Key('search-filter-category'),
                  label: l10n.filterCategory,
                  value: _categoryId,
                  items: [
                    for (final category in _mains)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(category.labelFor(language)),
                      ),
                  ],
                  anyLabel: l10n.filterAny,
                  onChanged: (id) => setState(() {
                    _categoryId = id;
                    _subcategoryId = null;
                  }),
                ),
                if (_children.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ChoiceMenu<String>(
                    key: const Key('search-filter-subcategory'),
                    label: l10n.filterSubcategory,
                    value: _subcategoryId,
                    items: [
                      for (final category in _children)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.labelFor(language)),
                        ),
                    ],
                    anyLabel: l10n.filterAny,
                    onChanged: (id) => setState(() => _subcategoryId = id),
                  ),
                ],
              ],
              if (widget.cities.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _ChoiceMenu<String>(
                  key: const Key('search-filter-city'),
                  label: l10n.filterCity,
                  value: _cityId,
                  items: [
                    for (final city in widget.cities)
                      DropdownMenuItem(
                        value: city.id,
                        child: Text(city.labelFor(language)),
                      ),
                  ],
                  anyLabel: l10n.filterAny,
                  onChanged: _selectCity,
                ),
                if (_districts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ChoiceMenu<String>(
                    key: const Key('search-filter-area'),
                    label: l10n.filterArea,
                    value: _districtId,
                    items: [
                      for (final district in _districts)
                        DropdownMenuItem(
                          value: district.id,
                          child: Text(district.labelFor(language)),
                        ),
                    ],
                    anyLabel: l10n.filterAny,
                    onChanged: (id) => setState(() => _districtId = id),
                  ),
                ],
              ],
              if (_vehicleSelected()) ..._vehicleFields(l10n, language),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      key: const Key('search-filter-clear'),
                      onPressed: _clear,
                      child: Text(
                        l10n.filterClear,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      key: const Key('search-filter-apply'),
                      onPressed: _apply,
                      child: Text(
                        l10n.filterShowResults,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceMenu<T> extends StatelessWidget {
  const _ChoiceMenu({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.anyLabel,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final String anyLabel;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = items.cast<DropdownMenuItem<T>?>().firstWhere(
      (item) => item?.value == value,
      orElse: () => null,
    );
    final shown = current == null ? anyLabel : _itemLabel(current);
    return InkWell(
      onTap: () async {
        final pick = await showOptionSheet(
          context: context,
          selected: value?.toString(),
          options: [
            (null, anyLabel),
            for (final item in items)
              (item.value?.toString(), _itemLabel(item)),
          ],
        );
        if (pick == null) return;
        onChanged(pick.value as T?);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, isDense: true),
        child: Row(
          children: [
            Expanded(
              child: Text(shown, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.expand_more),
          ],
        ),
      ),
    );
  }

  String _itemLabel(DropdownMenuItem<T> item) {
    final child = item.child;
    if (child is Text) return child.data ?? '';
    return item.value?.toString() ?? '';
  }
}

String _text(num? value) {
  if (value == null) return '';
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toString();
}
