import 'vehicle_listing.dart';

/// Vehicle attributes that stay stored but are not shown by the generic form.
///
/// `model` is a required free-text field. Fuel type remains hidden so older
/// listings keep a stored value without asking the seller to pick one.
/// The old assembly `origin` stays hidden. Brand country is a separate car
/// field, so its stored key is not rendered again as a generic dropdown.
const Set<String> hiddenVehicleAttributeKeys = {
  'fuel_type',
  'mileage_value',
  'origin',
  'manufacturer_origin',
};

bool isHiddenVehicleAttribute(String key) =>
    hiddenVehicleAttributeKeys.contains(key);

/// Vehicle details with a predefined list are not free-text fields.
bool isFreeTextVehicleAttribute(String key) => false;

/// Car-model copy is only for a vehicle category. Phones keep "Model".
bool showsVehicleModelLabel(String? slug, String key) {
  if (key != 'model') return false;
  final value = slug?.trim() ?? '';
  if (value.isEmpty) return false;
  return isVehicleListingSlug(value);
}
