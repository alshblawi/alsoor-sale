import 'listing_failure.dart';
import 'listing_input.dart';

/// Columns the client must never send. The database owns them.
const Set<String> listingIdentityColumns = {
  'id',
  'listing_number',
  'created_at',
  'view_count',
};

/// Blank text is stored as no number. Any other text must be GCC E.164.
String? listingPhoneOrReject(String contactPhone) {
  final phone = contactPhone.trim();
  if (phone.isEmpty) return null;
  if (!GccPhone.isE164(phone)) {
    throw const ListingFailure(ListingFailureKind.contactRequired);
  }
  return phone;
}

bool listingPayloadKeepsIdentity(Map<String, Object?> payload) {
  for (final key in payload.keys) {
    if (listingIdentityColumns.contains(key)) return false;
  }
  return true;
}

/// Draft insert. The public listing number and `created_at` stay on the server.
Map<String, dynamic> listingInsertRow({
  required String categoryId,
  required String? countryId,
  required Object? cityId,
  required String title,
  required String description,
  required Object? priceKwd,
  required Map<String, dynamic> attributes,
  double? latitude,
  double? longitude,
  required String contactPhone,
  String? condition,
  bool onBid = false,
  num? offerKwd,
  String? districtId,
}) {
  final phone = listingPhoneOrReject(contactPhone) ?? '';
  return {
    'category_id': categoryId,
    'country_id': countryId,
    'city_id': cityId,
    if (districtId != null && districtId.isNotEmpty) 'district_id': districtId,
    'title': title,
    'description': description,
    'price_kwd': onBid ? null : priceKwd,
    'pricing_mode': onBid ? 'bid' : 'fixed',
    'offer_kwd': onBid ? offerKwd : null,
    'attributes': attributes,
    if (latitude != null && longitude != null) ...{
      'latitude': latitude,
      'longitude': longitude,
    },
    'contact_phone': phone.isEmpty ? null : phone,
    'contact_phone_published': phone.isNotEmpty,
    'condition': ?condition,
  };
}

/// Edit payload. Category may change on a draft. The number and publication
/// time are not part of the write.
Map<String, dynamic> listingUpdateRow({
  required String title,
  required String description,
  required Object? priceKwd,
  required Object? cityId,
  required String contactPhone,
  required Object? latitude,
  required Object? longitude,
  String? categoryId,
  String? countryId,
  Map<String, dynamic>? attributes,
  String? condition,
  bool onBid = false,
  num? offerKwd,
}) {
  final phone = listingPhoneOrReject(contactPhone) ?? '';
  return {
    'title': title,
    'description': description,
    'price_kwd': onBid ? null : priceKwd,
    'pricing_mode': onBid ? 'bid' : 'fixed',
    'offer_kwd': onBid ? offerKwd : null,
    'city_id': cityId,
    'contact_phone': phone.isEmpty ? null : phone,
    'contact_phone_published': phone.isNotEmpty,
    'latitude': latitude,
    'longitude': longitude,
    'category_id': ?categoryId,
    'country_id': countryId,
    'attributes': ?attributes,
    'condition': ?condition,
  };
}
