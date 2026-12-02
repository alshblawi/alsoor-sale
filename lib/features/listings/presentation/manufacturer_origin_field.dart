import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../shared/widgets/app_field.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../domain/vehicle_brand_origin.dart';
import '../domain/vehicle_listing.dart';

/// Brand-country choice for a car listing.
///
/// A recognized brand is preselected and can be corrected to another country
/// the catalog documents. An unknown brand stays empty.
class ManufacturerOriginField extends StatelessWidget {
  const ManufacturerOriginField({
    super.key,
    required this.value,
    required this.brand,
    required this.onChanged,
  });

  final String? value;
  final String brand;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final known = vehicleBrandOrigins(brand).isNotEmpty;
    final suggestion = suggestedManufacturerOrigin(brand);
    final current =
        manufacturerCountries.any((country) => country.code == value)
        ? value
        : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('manufacturer-origin-$current-$known'),
      initialValue: current,
      isExpanded: true,
      menuMaxHeight: 320,
      decoration: appFieldDecoration(
        context,
        helperText: !known
            ? l10n.vehicleOriginUnknown
            : current != null && current == suggestion
            ? l10n.vehicleOriginDetected
            : null,
      ),
      items: [
        for (final country in manufacturerCountries)
          DropdownMenuItem(
            key: Key('manufacturer-origin-${country.code}'),
            value: country.code,
            child: Text('${country.flag}  ${country.labelFor(language)}'),
          ),
      ],
      validator: (_) {
        final issue = manufacturerOriginIssue(brand: brand, origin: value);
        return issue == null ? null : l10n.listingFieldMessage(issue);
      },
      onChanged: known
          ? (selected) {
              if (selected != null) onChanged(selected);
            }
          : null,
    );
  }
}
