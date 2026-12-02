import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/category_fields.dart';
import '../../listings/domain/listing_models.dart';

/// Compact category filters shown above sorting on an advertisement screen.
class CategoryQuickFilters extends StatelessWidget {
  const CategoryQuickFilters({
    super.key,
    required this.slug,
    required this.value,
    required this.onChanged,
    this.job = JobSearchCriteria.empty,
    this.onJobChanged,
  });

  final String slug;
  final BrowseCriteria value;
  final ValueChanged<BrowseCriteria> onChanged;
  final JobSearchCriteria job;
  final ValueChanged<JobSearchCriteria>? onJobChanged;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final language = arabic ? 'ar' : 'en';
    final chips = <Widget>[
      for (final key in listingQuickFilterKeys(slug))
        _chip(context, key, language, arabic),
      if (listingQuickFiltersShowCondition(slug))
        _select(
          fieldKey: 'condition',
          label: arabic ? 'الحالة' : 'Condition',
          value: value.condition,
          choices: [
            (null, arabic ? 'الكل' : 'Any'),
            ('new', arabic ? 'جديد' : 'New'),
            ('used', arabic ? 'مستعمل' : 'Used'),
            ('scrap', arabic ? 'سكراب' : 'Scrap'),
          ],
          onChanged: (next) => onChanged(
            _copy(condition: next, clearCondition: next == null),
          ),
        ),
      if (listingQuickFiltersShowPrice(slug))
        _select(
          fieldKey: 'min-price',
          label: arabic ? 'السعر' : 'Price',
          value: value.minPrice?.toString(),
          choices: [
            (null, arabic ? 'الكل' : 'Any'),
            for (final amount in listingQuickPriceMinimums(slug))
              ('$amount', _amountLabel(amount, arabic)),
          ],
          onChanged: (next) {
            final parsed = num.tryParse(next ?? '');
            onChanged(_copy(minPrice: parsed, clearPrice: parsed == null));
          },
        ),
      if (isJobListingSlug(slug) && onJobChanged != null)
        _select(
          fieldKey: 'salary-min',
          label: arabic ? 'الراتب' : 'Salary',
          value: job.salaryMin?.toString(),
          choices: [
            (null, arabic ? 'الكل' : 'Any'),
            for (final amount in const [100, 200, 300, 500, 800, 1000])
              ('$amount', _amountLabel(amount, arabic)),
          ],
          onChanged: (next) {
            onJobChanged!(
              JobSearchCriteria(
                classification: job.classification,
                employmentType: job.employmentType,
                workMode: job.workMode,
                qualification: job.qualification,
                experience: job.experience,
                experienceMin: job.experienceMin,
                availability: job.availability,
                skill: job.skill,
                applicationStatus: job.applicationStatus,
                salaryMin: num.tryParse(next ?? ''),
                salaryMax: job.salaryMax,
                vacancy: slug == jobVacancySlug,
              ),
            );
          },
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    final active = _active;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return SizedBox(
      key: const Key('category-quick-filters'),
      height: 24 + (22 * scale),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          ...chips,
          if (active)
            TextButton(
              key: const Key('category-quick-clear'),
              onPressed: _clear,
              child: Text(arabic ? 'مسح التصفية' : 'Clear filters'),
            ),
        ],
      ),
    );
  }

  bool get _active {
    if (value.condition != null && value.condition!.isNotEmpty) return true;
    if (listingQuickFiltersShowPrice(slug) && value.minPrice != null) {
      return true;
    }
    if (isJobListingSlug(slug) && job.salaryMin != null) return true;
    for (final key in listingQuickFilterKeys(slug)) {
      if (value.equals[key] != null || value.minimums[key] != null) return true;
    }
    return false;
  }

  Widget _chip(
    BuildContext context,
    String key,
    String language,
    bool arabic,
  ) {
    final field = _field(key);
    final label = field?.labelFor(language) ??
        (key == 'furnished'
            ? (arabic ? 'مفروش' : 'Furnished')
            : key);
    final minimums = listingQuickMinimumChoices(key);
    if (minimums.isNotEmpty) {
      final current = value.minimums[key];
      return _select(
        fieldKey: key,
        label: label,
        value: current?.toString(),
        choices: [
          (null, arabic ? 'الكل' : 'Any'),
          for (final amount in minimums)
            ('$amount', arabic ? '$amount+' : '$amount+'),
        ],
        onChanged: (next) {
          final parsed = num.tryParse(next ?? '');
          final minimums = {...value.minimums};
          if (parsed == null) {
            minimums.remove(key);
          } else {
            minimums[key] = parsed;
          }
          onChanged(_copy(minimums: minimums));
        },
      );
    }
    if (key == 'furnished') {
      return _select(
        fieldKey: key,
        label: label,
        value: value.equals[key],
        choices: [
          (null, arabic ? 'الكل' : 'Any'),
          ('true', arabic ? 'مفروش' : 'Furnished'),
          ('false', arabic ? 'غير مفروش' : 'Unfurnished'),
        ],
        onChanged: (next) => _selectEquals(key, next),
      );
    }
    final options = field?.type == ListingAttributeType.select
        ? field!.options
        : [
            for (final choice in attributeChoices(
              categorySlug: slug,
              key: key,
              make: _parent(key),
            ))
              ListingAttributeOption(
                value: choice.value,
                labelEn: choice.labelEn,
                labelAr: choice.labelAr,
              ),
          ];
    return _select(
      fieldKey: key,
      label: label,
      value: value.equals[key],
      choices: [
        (null, arabic ? 'الكل' : 'Any'),
        for (final option in options)
          (option.value, option.labelFor(language)),
      ],
      onChanged: (next) => _selectEquals(key, next),
    );
  }

  ListingAttribute? _field(String key) {
    final catalog = categoryAttributeCatalog(slug) ?? const <ListingAttribute>[];
    for (final field in catalog) {
      if (field.key == key) return field;
    }
    return null;
  }

  String? _parent(String key) {
    if (key == 'model') {
      return value.equals['manufacturer'] ??
          value.equals['brand'] ??
          value.equals['make'];
    }
    if (key == 'breed') return value.equals['species'];
    return null;
  }

  void _selectEquals(String key, String? next) {
    final equals = {...value.equals};
    if (next == null || next.isEmpty) {
      equals.remove(key);
    } else {
      equals[key] = next;
    }
    if (key == 'manufacturer' || key == 'brand' || key == 'make') {
      final current = equals['model'];
      final models = attributeChoices(
        categorySlug: slug,
        key: 'model',
        make: next,
      );
      if (current != null && !models.any((choice) => choice.value == current)) {
        equals.remove('model');
      }
    }
    if (key == 'species') {
      final current = equals['breed'];
      final breeds = attributeChoices(
        categorySlug: slug,
        key: 'breed',
        make: next,
      );
      if (current != null && !breeds.any((choice) => choice.value == current)) {
        equals.remove('breed');
      }
    }
    onChanged(_copy(equals: equals));
  }

  BrowseCriteria _copy({
    String? condition,
    bool clearCondition = false,
    num? minPrice,
    bool clearPrice = false,
    Map<String, String>? equals,
    Map<String, num>? minimums,
  }) {
    return BrowseCriteria(
      minPrice: clearPrice ? null : minPrice ?? value.minPrice,
      maxPrice: value.maxPrice,
      condition: clearCondition ? null : condition ?? value.condition,
      equals: equals ?? value.equals,
      minimums: minimums ?? value.minimums,
    );
  }

  void _clear() {
    final equals = {...value.equals};
    final minimums = {...value.minimums};
    for (final key in listingQuickFilterKeys(slug)) {
      equals.remove(key);
      minimums.remove(key);
    }
    onChanged(
      BrowseCriteria(
        minPrice: listingQuickFiltersShowPrice(slug) ? null : value.minPrice,
        maxPrice: value.maxPrice,
        condition: listingQuickFiltersShowCondition(slug) ? null : value.condition,
        equals: equals,
        minimums: minimums,
      ),
    );
    if (isJobListingSlug(slug) && onJobChanged != null) {
      onJobChanged!(
        JobSearchCriteria(
          classification: job.classification,
          employmentType: job.employmentType,
          workMode: job.workMode,
          qualification: job.qualification,
          experience: job.experience,
          experienceMin: job.experienceMin,
          availability: job.availability,
          skill: job.skill,
          applicationStatus: job.applicationStatus,
          salaryMax: job.salaryMax,
          vacancy: slug == jobVacancySlug,
        ),
      );
    }
  }

  Widget _select({
    required String fieldKey,
    required String label,
    required String? value,
    required List<(String?, String)> choices,
    required ValueChanged<String?> onChanged,
  }) {
    return _QuickChoice(
      fieldKey: fieldKey,
      label: label,
      value: value,
      choices: choices,
      onChanged: onChanged,
    );
  }

  String _amountLabel(num amount, bool arabic) {
    final text = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toString();
    return arabic ? '$text+' : '$text+';
  }
}

class _QuickChoice extends StatefulWidget {
  const _QuickChoice({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String fieldKey;
  final String label;
  final String? value;
  final List<(String?, String)> choices;
  final ValueChanged<String?> onChanged;

  @override
  State<_QuickChoice> createState() => _QuickChoiceState();
}

class _QuickChoiceState extends State<_QuickChoice> {
  final _buttonKey = GlobalKey();
  OverlayEntry? _menu;

  @override
  void dispose() {
    _menu?.remove();
    super.dispose();
  }

  void _close() {
    _menu?.remove();
    _menu = null;
  }

  void _open() {
    final button = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    if (button == null || !button.hasSize || overlay == null || !overlay.hasSize) {
      return;
    }
    final origin = button.localToGlobal(Offset.zero, ancestor: overlay);
    final screen = overlay.size;
    final padding = MediaQuery.paddingOf(context);
    final menuWidth = math.min(
      260.0,
      math.max(140.0, screen.width - padding.horizontal - 16),
    );
    final minLeft = padding.left + 8;
    final maxLeft = math.max(minLeft, screen.width - padding.right - menuWidth - 8);
    var left = Directionality.of(context) == TextDirection.rtl
        ? origin.dx + button.size.width - menuWidth
        : origin.dx;
    left = left.clamp(minLeft, maxLeft);
    final below = origin.dy + button.size.height + 4;
    final spaceBelow = screen.height - padding.bottom - below;
    final spaceAbove = origin.dy - padding.top - 8;
    final openAbove = spaceBelow < 160 && spaceAbove > spaceBelow;
    final maxHeight = math.min(
      320.0,
      math.max(96.0, openAbove ? spaceAbove : spaceBelow),
    );
    final top = openAbove
        ? math.max(padding.top + 8, origin.dy - 4 - maxHeight)
        : below;
    _menu = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: _close,
                behavior: HitTestBehavior.translucent,
              ),
            ),
            Positioned(
              left: left,
              top: top,
              width: menuWidth,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Material(
                  key: const Key('category-quick-menu'),
                  elevation: 6,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: [
                      for (final choice in widget.choices)
                        InkWell(
                          key: Key(
                            'category-quick-option-${widget.fieldKey}-${choice.$1 ?? 'any'}',
                          ),
                          onTap: () {
                            _close();
                            widget.onChanged(choice.$1);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Text(
                              choice.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    Overlay.of(context).insert(_menu!);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.choices.cast<(String?, String)?>().firstWhere(
      (choice) => choice?.$1 != null && choice?.$1 == widget.value,
      orElse: () => null,
    );
    final scheme = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxChip = selected == null
        ? double.infinity
        : math.min(132.0, math.max(88.0, screenWidth * 0.30));
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected == null ? scheme.surface : AppColors.controlActive,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected == null
                ? scheme.outlineVariant
                : AppColors.controlActive,
          ),
        ),
        child: ConstrainedBox(
          key: _buttonKey,
          constraints: BoxConstraints(maxWidth: maxChip),
          child: InkWell(
            key: Key('category-quick-${widget.fieldKey}'),
            borderRadius: BorderRadius.circular(22),
            onTap: () {
              if (_menu != null) {
                _close();
              } else {
                _open();
              }
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, end: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      selected?.$2 ?? widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected == null
                            ? null
                            : AppColors.controlThumb,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: selected == null ? null : AppColors.controlThumb,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
