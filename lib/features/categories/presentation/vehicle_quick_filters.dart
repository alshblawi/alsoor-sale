import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/catalog_fields.dart';

/// Brand, model, and year chips shown above the existing sort and filter row.
class VehicleQuickFilters extends StatelessWidget {
  const VehicleQuickFilters({
    super.key,
    required this.slug,
    required this.value,
    required this.onChanged,
  });

  final String slug;
  final BrowseCriteria value;
  final ValueChanged<BrowseCriteria> onChanged;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final brand = value.equals['make'];
    final model = value.equals['model'];
    final year = int.tryParse(value.equals['year'] ?? '');
    final brands = attributeChoices(categorySlug: slug, key: 'make');
    final models = attributeChoices(
      categorySlug: slug,
      key: 'model',
      make: brand,
    );
    final active = brand != null || model != null || year != null;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final height = 30 + (10 * scale);
    return SafeArea(
      top: false,
      bottom: false,
      child: SizedBox(
      height: height,
      child: ListView(
        key: const Key('vehicle-quick-filters'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          _QuickSelect(
            fieldKey: 'make',
            label: arabic ? 'الماركة' : 'Brand',
            value: brand,
            choices: [
              for (final choice in brands)
                (choice.value, choice.labelFor(arabic ? 'ar' : 'en')),
            ],
            onChanged: (next) => _selectBrand(next),
          ),
          _QuickSelect(
            fieldKey: 'model',
            label: arabic ? 'الطراز' : 'Model',
            value: model,
            choices: [
              for (final choice in models)
                (choice.value, choice.labelFor(arabic ? 'ar' : 'en')),
            ],
            onChanged: (next) => _set(model: next, clearModel: next == null),
          ),
          _QuickSelect(
            fieldKey: 'year',
            label: arabic ? 'الموديل' : 'Model Year',
            value: year?.toString(),
            choices: [
              for (final item in vehicleQuickYears())
                ('$item', '$item'),
            ],
            onChanged: (next) => _set(year: next, clearYear: next == null),
          ),
          if (active)
            TextButton(
              key: const Key('vehicle-quick-clear'),
              onPressed: () => onChanged(withoutVehicleQuickFilters(value)),
              child: Text(arabic ? 'مسح التصفية' : 'Clear filters'),
            ),
        ],
      ),
      ),
    );
  }

  void _selectBrand(String? next) {
    final equals = {...value.equals};
    if (next == null || next.isEmpty) {
      equals.remove('make');
    } else {
      equals['make'] = next;
    }
    final current = equals['model'];
    final models = attributeChoices(
      categorySlug: slug,
      key: 'model',
      make: next,
    );
    if (current != null && !models.any((choice) => choice.value == current)) {
      equals.remove('model');
    }
    onChanged(_copy(equals));
  }

  void _set({
    String? model,
    String? year,
    bool clearModel = false,
    bool clearYear = false,
  }) {
    final equals = {...value.equals};
    if (clearModel) {
      equals.remove('model');
    } else if (model != null) {
      equals['model'] = model;
    }
    if (clearYear) {
      equals.remove('year');
    } else if (year != null) {
      equals['year'] = year;
    }
    onChanged(_copy(equals));
  }

  BrowseCriteria _copy(Map<String, String> equals) {
    return BrowseCriteria(
      minPrice: value.minPrice,
      maxPrice: value.maxPrice,
      condition: value.condition,
      equals: equals,
      minimums: value.minimums,
    );
  }
}

class _QuickSelect extends StatefulWidget {
  const _QuickSelect({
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
  State<_QuickSelect> createState() => _QuickSelectState();
}

class _QuickSelectState extends State<_QuickSelect> {
  final _buttonKey = GlobalKey();
  OverlayEntry? _menu;

  @override
  void dispose() {
    _menu?.remove();
    _menu = null;
    super.dispose();
  }

  void _close() {
    _menu?.remove();
    _menu = null;
  }

  void _toggle() {
    if (_menu != null) {
      _close();
      return;
    }
    _open();
  }

  double _menuWidth(BuildContext context, Size screen, EdgeInsets padding) {
    final style = DefaultTextStyle.of(context).style;
    final direction = Directionality.of(context);
    var widest = 0.0;
    for (final choice in widget.choices) {
      final painter = TextPainter(
        text: TextSpan(text: choice.$2, style: style),
        textDirection: direction,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
    }
    final fitted = widest + 28;
    final limit = math.max(72.0, screen.width - padding.horizontal - 16);
    return fitted.clamp(72.0, limit);
  }

  void _open() {
    final button = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    if (button == null || !button.hasSize || overlay == null || !overlay.hasSize) {
      return;
    }
    final origin = button.localToGlobal(Offset.zero, ancestor: overlay);
    final screen = overlay.size;
    final padding = MediaQuery.paddingOf(context);
    final menuWidth = _menuWidth(context, screen, padding);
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
    final maxHeight = math.min(320.0, math.max(96.0, openAbove ? spaceAbove : spaceBelow));
    final top = openAbove ? math.max(padding.top + 8, origin.dy - 4 - maxHeight) : below;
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
                  key: const Key('vehicle-quick-menu'),
                  elevation: 6,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    children: [
                      for (final choice in widget.choices)
                        InkWell(
                          key: Key('vehicle-quick-option-${widget.fieldKey}-${choice.$1 ?? 'any'}'),
                          onTap: () {
                            _close();
                            final selected = choice.$1 != null && choice.$1 == widget.value;
                            widget.onChanged(selected ? null : choice.$1);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
    final closed = selected?.$2 ?? widget.label;
    final palette = Theme.of(context).extension<AppPalette>();
    final scheme = Theme.of(context).colorScheme;
    final ink = selected == null
        ? (palette?.textPrimary ?? scheme.onSurface)
        : AppColors.controlThumb;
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
            key: Key('vehicle-quick-${widget.fieldKey}'),
            borderRadius: BorderRadius.circular(22),
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, end: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      closed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink),
                    ),
                  ),
                  if (selected != null)
                    GestureDetector(
                      key: Key('vehicle-quick-clear-${widget.fieldKey}'),
                      onTap: () => widget.onChanged(null),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Icon(Icons.close_rounded, size: 16, color: ink),
                      ),
                    ),
                  Icon(Icons.arrow_drop_down, size: 20, color: ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
