import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../../location/application/browse_country.dart';
import '../domain/listing_input.dart';
import '../domain/listing_models.dart';

/// Dropdown of manufacturing years. The stored attribute key stays `year`.
class ManufacturingYearField extends StatelessWidget {
  const ManufacturingYearField({
    super.key,
    required this.attribute,
    required this.controller,
    required this.decoration,
    this.enabled = true,
  });

  final ListingAttribute attribute;
  final TextEditingController controller;
  final InputDecoration decoration;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = int.tryParse(controller.text.trim());
    final years = manufacturingYears(
      min: attribute.min,
      max: attribute.max,
      selected: selected,
    );
    final current = selected == null ? null : '$selected';
    final value = years.any((year) => '$year' == current) ? current : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('year-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: decoration,
      items: [
        for (final year in years)
          DropdownMenuItem(value: '$year', child: Text('$year')),
      ],
      onChanged: enabled
          ? (next) {
              controller.text = next ?? '';
            }
          : null,
      validator: (raw) {
        if ((raw ?? '').trim().isEmpty) return null;
        final issue = ListingInput.attributeIssue(attribute, raw ?? '');
        return issue == null ? null : l10n.listingFieldMessage(issue);
      },
    );
  }
}
